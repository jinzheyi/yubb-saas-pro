import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_conversation_settings.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_create_result.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_file_item.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_history_item.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_invite_info.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_invite_verification_result.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_join_request_item.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_join_result.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_member.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_settings_snapshot.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/repositories/group_settings_repository.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/infrastructure/datasources/group_settings_remote_data_source.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/infrastructure/mappers/group_settings_dto_mapper.dart';

class GroupSettingsRepositoryImpl implements GroupSettingsRepository {
  GroupSettingsRepositoryImpl(this._remoteDataSource);

  final GroupSettingsRemoteDataSource _remoteDataSource;

  /// 优化：群成员列表与群设置缓存，避免重复请求
  /// Key: groupId, Value: 缓存数据
  final Map<String, _MemberCache> _memberCache = {};
  final Map<String, _SettingsCache> _settingsCache = {};
  final Map<String, String> _chatIdCache = {};
  static const Duration _cacheTtl = Duration(seconds: 30);

  /// 优化：并发请求去重，同一时刻相同 groupId 只有一个请求在飞
  final Map<String, Future<List<GroupMember>>> _pendingMemberRequests = {};
  final Map<String, Future<GroupSettingsSnapshot>> _pendingSettingsRequests = {};

  @override
  Future<GroupInviteInfo> getGroupInviteInfo(String groupId) async {
    final dto = await _remoteDataSource.getGroupInviteCode(groupId);
    return GroupSettingsDtoMapper.toInviteInfo(dto);
  }

  @override
  Future<GroupInviteVerificationResult> verifyInviteCode(String code) {
    return _remoteDataSource.verifyInviteCode(code);
  }

  @override
  Future<GroupJoinResult> joinGroupByInvite(String code) {
    return _remoteDataSource.joinGroupByInvite(code);
  }

  @override
  Future<void> deleteGroupFile(String id) {
    return _remoteDataSource.deleteGroupFile(id);
  }

  @override
  Future<GroupConversationSettings> getGroupConversationSettings(
    String groupId,
  ) async {
    final dto = await _remoteDataSource.ensureGroupConversation(groupId);
    return GroupConversationSettings(
      chatId: dto.chatId,
      pinned: dto.isPinned,
      noDisturb: dto.isMuted,
    );
  }

  @override
  Future<GroupCreateResult> createGroup({
    required String name,
    required int groupType,
    required List<String> memberIds,
    String introduction = '',
  }) {
    return _remoteDataSource.createGroup(
      name: name,
      groupType: groupType,
      memberIds: memberIds,
      introduction: introduction,
    );
  }

  void invalidateGroupCache(String groupId) {
    _memberCache.remove(groupId);
    _settingsCache.remove(groupId);
  }

  @override
  Future<void> addGroupMembers({
    required String groupId,
    required List<String> memberIds,
  }) async {
    await _remoteDataSource.addGroupMembers(
      groupId: groupId,
      memberIds: memberIds,
    );
    invalidateGroupCache(groupId);
  }

  @override
  Future<List<GroupJoinRequestItem>> getGroupJoinRequests({
    required String groupId,
    int? status,
  }) async {
    final items = await _remoteDataSource.getGroupJoinRequests(
      groupId: groupId,
      status: status,
    );
    return items.map(GroupSettingsDtoMapper.toJoinRequestItem).toList();
  }

  @override
  Future<String> ensureGroupChatId(String groupId) async {
    final cached = _chatIdCache[groupId];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    final dto = await _remoteDataSource.ensureGroupConversation(groupId);
    if (dto.chatId.isNotEmpty) {
      _chatIdCache[groupId] = dto.chatId;
    }
    return dto.chatId;
  }

  @override
  Future<List<GroupFileItem>> getGroupFiles({
    required String groupId,
    String keyword = '',
    int pageNo = 1,
    int pageSize = 50,
  }) async {
    final items = await _remoteDataSource.getGroupFiles(
      groupId: groupId,
      keyword: keyword,
      pageNo: pageNo,
      pageSize: pageSize,
    );
    return items.map(GroupSettingsDtoMapper.toFileItem).toList();
  }

  @override
  Future<void> uploadGroupFile({
    required String groupId,
    required String filePath,
    required String fileName,
  }) {
    return _remoteDataSource.uploadGroupFile(
      groupId: groupId,
      filePath: filePath,
      fileName: fileName,
    );
  }

  @override
  Future<List<GroupMember>> getGroupMembers(String groupId) async {
    // 优化：检查缓存是否有效
    final cache = _memberCache[groupId];
    if (cache != null &&
        cache.members.isNotEmpty &&
        DateTime.now().difference(cache.cachedAt) < _cacheTtl) {
      return cache.members;
    }

    // 优化：如果已有并发请求在飞，直接复用该 Future
    final pending = _pendingMemberRequests[groupId];
    if (pending != null) {
      return pending;
    }

    // 创建新请求并放入 pending 池
    final future = _fetchAndCacheMembers(groupId);
    _pendingMemberRequests[groupId] = future;
    try {
      return await future;
    } finally {
      // 请求完成（无论成功/失败）后移除 pending
      _pendingMemberRequests.remove(groupId);
    }
  }

  Future<List<GroupMember>> _fetchAndCacheMembers(String groupId) async {
    final items = await _remoteDataSource.getGroupMembers(groupId);
    final members = items.map(GroupSettingsDtoMapper.toMember).toList();
    _memberCache[groupId] = _MemberCache(members: members);
    return members;
  }

  /// 优化：清除指定群的成员缓存（当成员发生变更时调用）
  void invalidateMemberCache(String groupId) {
    _memberCache.remove(groupId);
  }

  @override
  Future<List<GroupHistoryItem>> searchGroupHistory({
    required String chatId,
    required String keyword,
    String? category,
    int pageNo = 1,
    int pageSize = 50,
  }) async {
    final items = await _remoteDataSource.searchGroupHistory(
      chatId: chatId,
      keyword: keyword,
      category: category,
      pageNo: pageNo,
      pageSize: pageSize,
    );
    return items.map(GroupSettingsDtoMapper.toHistoryItem).toList();
  }

  @override
  Future<GroupSettingsSnapshot> getGroupSettings(String groupId) async {
    final cached = _settingsCache[groupId];
    if (cached != null &&
        DateTime.now().difference(cached.cachedAt) < _cacheTtl) {
      return cached.snapshot;
    }
    final pending = _pendingSettingsRequests[groupId];
    if (pending != null) {
      return pending;
    }
    final future = _fetchGroupSettings(groupId);
    _pendingSettingsRequests[groupId] = future;
    try {
      return await future;
    } finally {
      _pendingSettingsRequests.remove(groupId);
    }
  }

  Future<GroupSettingsSnapshot> _fetchGroupSettings(String groupId) async {
    final group = await _remoteDataSource.getGroup(groupId);
    final snapshot = GroupSettingsDtoMapper.toSnapshot(group, 0);
    _settingsCache[groupId] = _SettingsCache(snapshot: snapshot);
    return snapshot;
  }

  @override
  Future<int> getPendingJoinRequestCount(String groupId) {
    return _remoteDataSource.getPendingJoinRequestCount(groupId);
  }

  @override
  Future<void> updateGroupName({
    required String groupId,
    required String groupName,
  }) async {
    await _remoteDataSource.updateGroupName(
      groupId: groupId,
      groupName: groupName,
    );
    _settingsCache.remove(groupId);
  }

  @override
  Future<void> updateGroupManageOptions({
    required String groupId,
    bool? allowMemberInvite,
    bool? needApproval,
  }) async {
    await _remoteDataSource.updateGroupManageOptions(
      groupId: groupId,
      allowMemberInvite: allowMemberInvite,
      needApproval: needApproval,
    );
    _settingsCache.remove(groupId);
  }

  @override
  Future<void> updateGroupNotice({
    required String groupId,
    required String notice,
    bool? notifyMembers,
    bool? pinNotice,
  }) async {
    await _remoteDataSource.updateGroupNotice(
      groupId: groupId,
      notice: notice,
      notifyMembers: notifyMembers,
      pinNotice: pinNotice,
    );
    _settingsCache.remove(groupId);
  }

  @override
  Future<void> updateMuteAll({required String groupId, required bool muted}) async {
    await _remoteDataSource.updateMuteAll(groupId: groupId, muted: muted);
    _settingsCache.remove(groupId);
  }

  @override
  Future<void> updateNoDisturb({
    required String chatId,
    required bool noDisturb,
  }) {
    return _remoteDataSource.updateConversationSettings(
      chatId: chatId,
      noDisturb: noDisturb,
    );
  }

  @override
  Future<void> updatePinned({required String chatId, required bool pinned}) {
    return _remoteDataSource.updateConversationSettings(
      chatId: chatId,
      isPinned: pinned,
    );
  }

  @override
  Future<void> updateMyNickname({
    required String groupId,
    required String nickname,
  }) async {
    await _remoteDataSource.updateMyNickname(
      groupId: groupId,
      nickname: nickname,
    );
    _memberCache.remove(groupId);
  }

  @override
  Future<void> transferGroupOwner({
    required String groupId,
    required String newOwnerId,
  }) async {
    await _remoteDataSource.transferGroupOwner(
      groupId: groupId,
      newOwnerId: newOwnerId,
    );
    invalidateGroupCache(groupId);
  }

  @override
  Future<void> dissolveGroup({required String groupId}) async {
    await _remoteDataSource.dissolveGroup(groupId: groupId);
    invalidateGroupCache(groupId);
    _chatIdCache.remove(groupId);
  }

  @override
  Future<void> quitGroup({required String groupId}) async {
    await _remoteDataSource.quitGroup(groupId: groupId);
    invalidateGroupCache(groupId);
    _chatIdCache.remove(groupId);
  }

  @override
  Future<void> approveGroupJoinRequest({required String requestId}) async {
    await _remoteDataSource.approveGroupJoinRequest(requestId: requestId);
    _memberCache.clear();
    _settingsCache.clear();
  }

  @override
  Future<void> rejectGroupJoinRequest({
    required String requestId,
    String rejectReason = '',
  }) {
    return _remoteDataSource.rejectGroupJoinRequest(
      requestId: requestId,
      rejectReason: rejectReason,
    );
  }

  @override
  Future<void> removeGroupMember({
    required String groupId,
    required String memberUserId,
  }) async {
    await _remoteDataSource.removeGroupMember(
      groupId: groupId,
      memberUserId: memberUserId,
    );
    invalidateGroupCache(groupId);
  }

  @override
  Future<void> setGroupMemberRole({
    required String groupId,
    required String memberUserId,
    required int role,
  }) async {
    await _remoteDataSource.setGroupMemberRole(
      groupId: groupId,
      memberUserId: memberUserId,
      role: role,
    );
    _memberCache.remove(groupId);
  }

  @override
  Future<void> setGroupMemberMuted({
    required String groupId,
    required String memberUserId,
    required bool muted,
  }) async {
    await _remoteDataSource.setGroupMemberMuted(
      groupId: groupId,
      memberUserId: memberUserId,
      muted: muted,
    );
    _memberCache.remove(groupId);
  }

  @override
  Future<void> clearChatHistory({required String chatId}) {
    return _remoteDataSource.clearChatHistory(chatId: chatId);
  }
}

class _MemberCache {
  _MemberCache({required this.members});
  final List<GroupMember> members;
  final DateTime cachedAt = DateTime.now();
}

class _SettingsCache {
  _SettingsCache({required this.snapshot});
  final GroupSettingsSnapshot snapshot;
  final DateTime cachedAt = DateTime.now();
}
