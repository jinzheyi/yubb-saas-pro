import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error_mapper.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/application/usecases/sync_conversations_incrementally_use_case.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/domain/entities/conversation.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/domain/repositories/conversation_repository.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/infrastructure/dtos/conversation_dto.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/infrastructure/mappers/conversation_dto_mapper.dart';
import 'package:shengyu_ui_admin_im/shared/enums/conversation_type.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_status.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_type.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/application/coordinators/conversation_sync_coordinator.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/states/conversation_list_state.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/active_conversation_service.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/providers/conversation_realtime_binding.dart'
    show markLocalConversationUpdate;
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_member.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/repositories/group_settings_repository.dart';
import 'package:shengyu_ui_admin_im/infrastructure/cache/unified_cache_manager.dart';
import 'package:shengyu_ui_admin_im/infrastructure/cache/cursor_version_store.dart';

class ConversationListController extends StateNotifier<ConversationListState> {
  ConversationListController(
    this._conversationSyncCoordinator,
    this._syncConversationsIncrementallyUseCase,
    this._conversationRepository,
    this.activeConversationService,
    this._unifiedCacheManager,
    this._cursorVersionStore,
    this._groupSettingsRepository,
    this._currentUserId,
  ) : super(const ConversationListState());

  final ConversationSyncCoordinator _conversationSyncCoordinator;
  final SyncConversationsIncrementallyUseCase
  _syncConversationsIncrementallyUseCase;
  final ConversationRepository _conversationRepository;
  final ActiveConversationService activeConversationService;
  final UnifiedCacheManager _unifiedCacheManager;
  final CursorVersionStore _cursorVersionStore;
  final GroupSettingsRepository _groupSettingsRepository;
  final String _currentUserId;
  Future<AppError?>? _syncInFlight;
  Timer? _persistDebounceTimer;

  /// 防抖合并落盘会话列表，避免高频收发或同步时重复全量序列化与磁盘 I/O
  void _schedulePersistCache() {
    _persistDebounceTimer?.cancel();
    _persistDebounceTimer = Timer(const Duration(milliseconds: 500), () {
      _persistDebounceTimer = null;
      unawaited(
        _unifiedCacheManager.setConversationList(
          _currentUserId,
          state.conversations,
          state.cursorVersion,
        ),
      );
    });
  }

  @override
  void dispose() {
    if (_persistDebounceTimer?.isActive ?? false) {
      _persistDebounceTimer?.cancel();
      _persistDebounceTimer = null;
      unawaited(
        _unifiedCacheManager.setConversationList(
          _currentUserId,
          state.conversations,
          state.cursorVersion,
        ),
      );
    }
    super.dispose();
  }

  /// 同步恢复进程内缓存，供页面在首帧前调用。
  ///
  /// L1 命中时不等待任何 I/O，避免用户在登录、切换 tab 或返回会话页时
  /// 看到一帧无意义的骨架屏。L2 恢复仍由 [warmStart] 处理。
  bool hydrateFromMemory() {
    if (state.conversations.isNotEmpty) {
      return true;
    }
    final cached = _unifiedCacheManager.peekConversationList(_currentUserId);
    if (cached == null || cached.data.isEmpty) {
      return false;
    }
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: cached.data,
      cursorVersion: cached.cursorVersion,
      error: null,
    );
    return true;
  }

  /// 在路由进入会话页前恢复本地会话快照。
  ///
  /// 这条路径只读取本地缓存，不依赖网络；成功时会先将页面置为 ready，
  /// 随后再后台增量同步，避免每次登录都从骨架屏开始。
  Future<bool> warmStart() async {
    if (state.conversations.isNotEmpty) {
      return true;
    }

    final cached = await _unifiedCacheManager.getConversationList(
      _currentUserId,
    );
    if (!mounted || cached == null || cached.data.isEmpty) {
      return false;
    }

    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: cached.data,
      cursorVersion: cached.cursorVersion,
      error: null,
    );
    debugPrint(
      '[ConversationList] Warm start restored ${cached.data.length} conversations',
    );
    _hydrateMissingGroupAvatarPreviews();
    _backgroundIncrementalSync();
    // 将最近会话也放入 L1，使紧接着进入聊天页时可以首帧显示消息。
    await _warmRecentMessageCaches(cached.data);
    return true;
  }

  Future<void> _warmRecentMessageCaches(
    List<Conversation> conversations,
  ) async {
    try {
      await Future.wait<void>(
        conversations
            .take(5)
            .map(
              (conversation) => _unifiedCacheManager
                  .getMessages(_currentUserId, conversation.chatId)
                  .then<void>((_) {}),
            ),
      );
    } catch (error) {
      // 消息预热失败不影响会话列表恢复；进入聊天页仍会按缓存/网络路径处理。
      debugPrint('[ConversationList] Recent message warm-up failed: $error');
    }
  }

  /// 为旧版磁盘缓存补齐组合群头像资料。
  ///
  /// 增量同步只返回发生变化的会话，不能保证补发成员头像字段；因此对缓存
  /// 中缺失资料的群会话单独查询成员列表，并将结果写回 L1/L2。请求失败
  /// 不影响会话列表可用性，下次冷启动会再次尝试。
  void _hydrateMissingGroupAvatarPreviews() {
    final candidates = state.conversations
        .where(
          (conversation) =>
              conversation.conversationType == ConversationType.group &&
              (conversation.targetId ?? conversation.chatId).isNotEmpty &&
              conversation.targetAvatar?.isNotEmpty != true &&
              conversation.groupMemberItems.isEmpty,
        )
        .take(6)
        .toList(growable: false);
    if (candidates.isEmpty) return;

    unawaited(_fetchAndCacheGroupAvatarPreviews(candidates));
  }

  Future<void> _fetchAndCacheGroupAvatarPreviews(
    List<Conversation> candidates,
  ) async {
    const maxConcurrentRequests = 3;
    final previews = <MapEntry<String, List<GroupMemberItem>>?>[];
    for (
      var start = 0;
      start < candidates.length;
      start += maxConcurrentRequests
    ) {
      final end = math.min(start + maxConcurrentRequests, candidates.length);
      previews.addAll(
        await Future.wait(
          candidates.sublist(start, end).map(_loadGroupAvatarPreview),
        ),
      );
      if (!mounted) return;
    }
    if (!mounted) return;

    final membersByChatId = <String, List<GroupMemberItem>>{
      for (final preview in previews)
        if (preview != null && preview.value.isNotEmpty)
          preview.key: preview.value,
    };
    if (membersByChatId.isEmpty) return;

    var changed = false;
    final conversations = state.conversations
        .map((conversation) {
          final members = membersByChatId[conversation.chatId];
          if (members == null || conversation.groupMemberItems.isNotEmpty) {
            return conversation;
          }
          changed = true;
          return conversation.copyWith(
            groupMemberItems: members,
            groupMemberAvatars: members
                .map((member) => member.avatar ?? '')
                .where((avatar) => avatar.isNotEmpty)
                .toList(growable: false),
          );
        })
        .toList(growable: false);
    if (!changed) return;

    state = state.copyWith(conversations: conversations);
    await _unifiedCacheManager.setConversationList(
      _currentUserId,
      conversations,
      state.cursorVersion,
    );
  }

  Future<MapEntry<String, List<GroupMemberItem>>?> _loadGroupAvatarPreview(
    Conversation conversation,
  ) async {
    final groupId = conversation.targetId ?? conversation.chatId;
    try {
      final members = await _groupSettingsRepository.getGroupMembers(groupId);
      final memberItems = _toGroupMemberItems(members);
      if (memberItems.isNotEmpty) {
        return MapEntry(conversation.chatId, memberItems);
      }

      // 历史测试群、已解散群等场景可能没有可查询的成员列表。此时从
      // 当前群的本地消息中提取去重后的发送者，仍可稳定显示组合头像。
      final cachedMessages = await _unifiedCacheManager.getMessages(
        _currentUserId,
        conversation.chatId,
      );
      return MapEntry(
        conversation.chatId,
        _toGroupMemberItemsFromMessages(cachedMessages?.data ?? const []),
      );
    } catch (error) {
      debugPrint(
        '[ConversationList] Group avatar refresh failed for $groupId: $error',
      );
      return null;
    }
  }

  List<GroupMemberItem> _toGroupMemberItems(List<GroupMember> members) {
    return members
        .take(4)
        .map(
          (member) => GroupMemberItem(
            userId: member.userId,
            name: member.nickname.trim().isNotEmpty
                ? member.nickname
                : member.userName,
            avatar: member.avatarUrl,
          ),
        )
        .toList(growable: false);
  }

  List<GroupMemberItem> _toGroupMemberItemsFromMessages(
    List<Message> messages,
  ) {
    final membersById = <String, GroupMemberItem>{};
    for (final message in messages.reversed) {
      if (message.senderId.isEmpty ||
          membersById.containsKey(message.senderId)) {
        continue;
      }
      membersById[message.senderId] = GroupMemberItem(
        userId: message.senderId,
        name: message.senderName,
        avatar: message.senderAvatar,
      );
      if (membersById.length == 4) break;
    }
    return membersById.values.toList(growable: false);
  }

  Future<AppError?> load() async {
    // Skip API call if data already exists - prevents data loss on tab switch
    // When switching tabs, the page is recreated but the controller persists.
    // We should NOT call the API again if data already exists, as the
    // incremental sync may return only changed conversations, not all.
    if (state.conversations.isNotEmpty) {
      return null;
    }
    // Also skip if already loading to prevent duplicate API calls
    if (state.status == ConversationListStatus.loading) {
      return null;
    }

    // ========== 【新增】缓存优先策略 ==========
    // 1. 尝试从缓存加载（L1 → L2）
    final cached = await _unifiedCacheManager.getConversationList(
      _currentUserId,
    );
    if (cached != null && cached.data.isNotEmpty) {
      // 恢复游标版本
      final cursorVersion = await _cursorVersionStore.getConversationListCursor(
        _currentUserId,
      );

      state = state.copyWith(
        status: ConversationListStatus.ready, // 直接设为 ready，跳过骨架屏
        conversations: cached.data,
        cursorVersion: cursorVersion,
      );

      debugPrint(
        '[ConversationList] Cache hit, loading from cache (${cached.data.length} conversations)',
      );

      _hydrateMissingGroupAvatarPreviews();
      // 后台增量同步（不阻塞 UI）
      _backgroundIncrementalSync();
      return null;
    }
    // ========== 【新增结束】 ==========

    state = state.copyWith(status: ConversationListStatus.loading, error: null);

    try {
      final localEpoch = await _cursorVersionStore.getDataEpoch(_currentUserId);
      final result = await _conversationSyncCoordinator.bootstrap(
        cursorVersion: state.cursorVersion,
        clientDataEpoch: localEpoch,
      );
      if (!mounted) return null;

      // 【清库/换库/纪元变更自愈】服务端返回 needFullReset 或 dataEpoch 发生变化时，
      // 立即清空本地全部 IM 缓存并从 0 全量重建，彻底消除清库后残留旧数据
      final epochChanged =
          result.dataEpoch.isNotEmpty &&
          localEpoch.isNotEmpty &&
          result.dataEpoch != localEpoch;
      if (result.needFullReset || epochChanged) {
        await resetLocalCacheAndFullReload(
          newDataEpoch: result.dataEpoch,
          reason: result.resetReason.isNotEmpty
              ? result.resetReason
              : 'EPOCH_MISMATCH',
        );
        return null;
      }

      // 首次 bootstrap(cursor=0) 服务端返回空列表时，直接落空列表而非保留僵尸状态
      final nextConversations =
          (state.cursorVersion == '0' || state.cursorVersion.isEmpty)
              ? _replaceSyncedConversations(result.items)
              : (result.items.isEmpty
                  ? state.conversations
                  : _replaceSyncedConversations(result.items));
      state = state.copyWith(
        status: ConversationListStatus.ready,
        conversations: nextConversations,
        cursorVersion: result.cursorVersion,
      );

      // ========== 【新增】写入缓存（异步，不阻塞 UI）==========
      unawaited(
        _unifiedCacheManager.setConversationList(
          _currentUserId,
          nextConversations,
          result.cursorVersion,
        ),
      );
      unawaited(
        _cursorVersionStore.setConversationListCursor(
          _currentUserId,
          result.cursorVersion,
        ),
      );
      if (result.dataEpoch.isNotEmpty) {
        unawaited(
          _cursorVersionStore.setDataEpoch(_currentUserId, result.dataEpoch),
        );
      }
      // ========== 【新增结束】 ==========

      return null;
    } catch (error, stackTrace) {
      if (!mounted) return null;

      // ========== 【新增】网络失败时降级到过期缓存 ==========
      if (cached != null && cached.data.isNotEmpty) {
        debugPrint('[ConversationList] Network failed, using stale cache');
        state = state.copyWith(
          status: ConversationListStatus.ready,
          conversations: cached.data,
          cursorVersion: cached.cursorVersion,
        );
        return null;
      }
      // ========== 【新增结束】 ==========

      final appError = AppErrorMapper.map(error, stackTrace);
      state = state.copyWith(
        status: ConversationListStatus.failed,
        error: appError,
      );
      return appError;
    }
  }

  /// 【Phase 4】后台增量同步（复用 syncIncrementally 的 _syncInFlight 去重锁，避免重复并发同步）
  Future<void> _backgroundIncrementalSync() async {
    try {
      await syncIncrementally();
    } catch (e) {
      debugPrint('[ConversationList] Background sync failed: $e');
    }
  }

  Future<AppError?> syncIncrementally() {
    final inFlight = _syncInFlight;
    if (inFlight != null) return inFlight;

    final future = _syncIncrementallyInternal();
    _syncInFlight = future;
    future.whenComplete(() {
      if (identical(_syncInFlight, future)) {
        _syncInFlight = null;
      }
    });
    return future;
  }

  Future<AppError?> _syncIncrementallyInternal() async {
    try {
      final localEpoch = await _cursorVersionStore.getDataEpoch(_currentUserId);
      final result = await _syncConversationsIncrementallyUseCase(
        cursorVersion: state.cursorVersion,
        clientDataEpoch: localEpoch,
      );
      if (!mounted) return null;

      // 【清库/换库/游标回退自愈】检测到服务端要求全量重置或 dataEpoch 变化时，
      // 立即原子清空本地 SQLite/内存/预览缓存并重新从 0 全量拉取
      final epochChanged =
          result.dataEpoch.isNotEmpty &&
          localEpoch.isNotEmpty &&
          result.dataEpoch != localEpoch;
      if (result.needFullReset || epochChanged) {
        await resetLocalCacheAndFullReload(
          newDataEpoch: result.dataEpoch,
          reason: result.resetReason.isNotEmpty
              ? result.resetReason
              : 'EPOCH_MISMATCH',
        );
        return null;
      }

      // Only update conversations if server returns new data
      // When cursorVersion is up-to-date, server returns empty items
      // We should preserve existing conversations instead of clearing them
      final nextConversations = result.items.isEmpty
          ? state.conversations
          : _mergeSyncedConversations(
              current: state.conversations,
              incoming: result.items,
            );
      state = state.copyWith(
        status: ConversationListStatus.ready,
        conversations: nextConversations,
        cursorVersion: result.cursorVersion,
      );

      // ========== 【新增】写入缓存 ==========
      if (result.items.isNotEmpty) {
        unawaited(
          _unifiedCacheManager.setConversationList(
            _currentUserId,
            nextConversations,
            result.cursorVersion,
          ),
        );
        unawaited(
          _cursorVersionStore.setConversationListCursor(
            _currentUserId,
            result.cursorVersion,
          ),
        );
      }
      if (result.dataEpoch.isNotEmpty) {
        unawaited(
          _cursorVersionStore.setDataEpoch(_currentUserId, result.dataEpoch),
        );
      }
      // ========== 【新增结束】 ==========

      return null;
    } catch (error, stackTrace) {
      if (!mounted) return null;
      final appError = AppErrorMapper.map(error, stackTrace);
      state = state.copyWith(
        status: ConversationListStatus.failed,
        error: appError,
      );
      return appError;
    }
  }

  /// 全量清空本地 IM 缓存并从服务端重新引导同步
  /// 触发场景：
  /// 1. 服务端 `/conversation/sync` 返回 `needFullReset=true`（清库、游标回退、独立库重建）
  /// 2. 服务端下发 WebSocket `SYNC_RESET_REQUIRED` 实时强清指令（独立库初始化、数据源切换、企业切换）
  Future<void> resetLocalCacheAndFullReload({
    String newDataEpoch = '',
    String reason = '',
  }) async {
    debugPrint(
      '[ConversationList] Executing full local cache reset (reason=$reason, newDataEpoch=$newDataEpoch)',
    );
    await _unifiedCacheManager.clearAllForUser(_currentUserId);
    if (newDataEpoch.trim().isNotEmpty) {
      await _cursorVersionStore.setDataEpoch(_currentUserId, newDataEpoch);
    }
    if (!mounted) return;

    state = state.copyWith(
      status: ConversationListStatus.loading,
      conversations: const [],
      cursorVersion: '0',
      error: null,
    );

    try {
      final result = await _conversationSyncCoordinator.bootstrap(
        cursorVersion: '0',
      );
      if (!mounted) return;
      final freshConversations = _replaceSyncedConversations(result.items);
      state = state.copyWith(
        status: ConversationListStatus.ready,
        conversations: freshConversations,
        cursorVersion: result.cursorVersion,
      );
      unawaited(
        _unifiedCacheManager.setConversationList(
          _currentUserId,
          freshConversations,
          result.cursorVersion,
        ),
      );
      unawaited(
        _cursorVersionStore.setConversationListCursor(
          _currentUserId,
          result.cursorVersion,
        ),
      );
      final epochToSave = result.dataEpoch.isNotEmpty
          ? result.dataEpoch
          : newDataEpoch;
      if (epochToSave.isNotEmpty) {
        unawaited(
          _cursorVersionStore.setDataEpoch(_currentUserId, epochToSave),
        );
      }
      debugPrint(
        '[ConversationList] Full reset reload completed: ${freshConversations.length} conversations, cursor=${result.cursorVersion}, epoch=$epochToSave',
      );
    } catch (error, stackTrace) {
      if (!mounted) return;
      final appError = AppErrorMapper.map(error, stackTrace);
      state = state.copyWith(
        status: ConversationListStatus.failed,
        error: appError,
      );
    }
  }

  void upsertLocalMessage({
    required String chatId,
    required String title,
    required ConversationType conversationType,
    String? targetId,
    required String messageId,
    String? messageSequence,
    required String preview,
    required MessageType messageType,
    String? senderName,
    bool isSelf = false,
    String? customType,
    String? fileName,
    String? systemEventKey,
    Map<String, String>? systemEventParams,
    required MessageStatus messageStatus,
    required DateTime updatedAt,
    bool resetUnread = false,
    bool incrementUnread = false,
  }) {
    // 记录本地更新时间，避免 WebSocket 推送触发多余 sync
    markLocalConversationUpdate(chatId, isSelf: isSelf);

    final items = [...state.conversations];
    final index = _findConversationIndex(
      items,
      chatId: chatId,
      targetId: targetId,
      conversationType: conversationType,
    );
    final unreadCount = index >= 0
        ? (resetUnread
              ? 0
              : incrementUnread
              ? items[index].unreadCount + 1
              : items[index].unreadCount)
        : (resetUnread
              ? 0
              : incrementUnread
              ? 1
              : 0);

    final next = index >= 0
        ? items[index].copyWith(
            title: title.isEmpty ? items[index].title : title,
            conversationType: conversationType,
            targetId: targetId ?? items[index].targetId,
            lastMessageId: messageId,
            lastMessageSequence: messageSequence?.trim().isNotEmpty == true
                ? messageSequence!.trim()
                : items[index].lastMessageSequence,
            lastMessagePreview: preview,
            lastMessageType: messageType,
            lastMessageSenderName:
                senderName ?? items[index].lastMessageSenderName,
            lastMessageIsSelf: isSelf,
            lastMessageCustomType:
                customType ?? items[index].lastMessageCustomType,
            lastMessageFileName: fileName ?? items[index].lastMessageFileName,
            lastMessageSystemEventKey:
                systemEventKey ?? items[index].lastMessageSystemEventKey,
            lastMessageSystemEventParams:
                systemEventParams ?? items[index].lastMessageSystemEventParams,
            lastMessageStatus: messageStatus,
            updatedAt: updatedAt,
            unreadCount: unreadCount,
          )
        : Conversation(
            chatId: chatId,
            title: title.isEmpty ? chatId : title,
            conversationType: conversationType,
            conversationVersion: null,
            targetId: targetId,
            targetAvatar: null,
            avatarText: null,
            avatarBg: null,
            lastMessageId: messageId,
            lastMessageSequence: messageSequence?.trim().isNotEmpty == true
                ? messageSequence!.trim()
                : null,
            lastReadSequence: null,
            lastMessagePreview: preview,
            lastMessageType: messageType,
            lastMessageSenderName: senderName,
            lastMessageIsSelf: isSelf,
            lastMessageCustomType: customType,
            lastMessageFileName: fileName,
            lastMessageSystemEventKey: systemEventKey,
            lastMessageSystemEventParams: systemEventParams,
            lastMessageStatus: messageStatus,
            lastMessageHasAtMe: false,
            groupMemberCount: 0,
            groupMemberAvatars: const [],
            groupMemberItems: const [],
            updatedAt: updatedAt,
            unreadCount: unreadCount,
            isPinned: false,
            isMuted: false,
            online: false,
            onlineDeviceTypes: const <int>[],
            lastActiveTime: null,
          );

    if (index >= 0) {
      // 已存在会话：增量更新，避免全量排序+去重
      final previous = items[index];
      items[index] = next;
      final needsResort =
          previous.isPinned != next.isPinned ||
          !previous.updatedAt.isAtSameMomentAs(next.updatedAt);

      if (needsResort) {
        // 置顶状态或时间变更，使用插入排序代替全量排序
        items.removeAt(index);
        final newIndex = _findInsertionIndex(items, next);
        items.insert(newIndex, next);
        state = state.copyWith(
          status: ConversationListStatus.ready,
          conversations: items,
        );
      } else {
        // 仅更新消息预览，不触发重排
        state = state.copyWith(
          status: ConversationListStatus.ready,
          conversations: items,
        );
      }
    } else {
      // 新会话：需要排序去重
      items.add(next);
      state = state.copyWith(
        status: ConversationListStatus.ready,
        conversations: _sortConversations(_dedupeConversations(items)),
      );
    }

    // ========== 【新增】缓存写穿 ==========
    _schedulePersistCache();
    // ========== 【新增结束】 ==========
  }

  void upsertFromSnapshot({
    required Map<String, dynamic> snapshot,
    required String lastMessage,
    required DateTime updatedAt,
    String? messageSequence,
    bool incrementUnread = false,
    String? currentUserId,
  }) {
    final incoming = ConversationDtoMapper.toEntity(
      ConversationDto.fromJson(snapshot, currentUserId: currentUserId),
    );
    if (incoming.chatId.trim().isEmpty || incoming.chatId.trim() == '0') {
      return;
    }
    final items = [...state.conversations];
    final index = items.indexWhere((item) => item.chatId == incoming.chatId);
    final preview = incoming.lastMessagePreview.trim().isNotEmpty
        ? incoming.lastMessagePreview
        : lastMessage;
    final incomingSequence = messageSequence?.trim().isNotEmpty == true
        ? messageSequence!.trim()
        : incoming.lastMessageSequence;
    final appliedIncoming = incoming.copyWith(
      lastMessagePreview: preview,
      updatedAt: updatedAt,
      lastMessageSequence: incomingSequence,
    );
    if (index < 0) {
      final unreadCount = incrementUnread
          ? math.max(appliedIncoming.unreadCount, 1)
          : appliedIncoming.unreadCount;
      items.add(appliedIncoming.copyWith(unreadCount: unreadCount));
      state = state.copyWith(
        status: ConversationListStatus.ready,
        conversations: _sortConversations(_dedupeConversations(items)),
      );
      // 【缓存写穿】
      unawaited(
        _unifiedCacheManager.setConversationList(
          _currentUserId,
          state.conversations,
          state.cursorVersion,
        ),
      );
      return;
    }
    final existing = items[index];
    if (!_shouldApplySnapshot(existing, appliedIncoming)) {
      return;
    }
    items[index] = existing.copyWith(
      title: appliedIncoming.title.isEmpty
          ? existing.title
          : appliedIncoming.title,
      conversationType: appliedIncoming.conversationType,
      conversationVersion:
          appliedIncoming.conversationVersion ?? existing.conversationVersion,
      targetId: appliedIncoming.targetId ?? existing.targetId,
      targetAvatar: appliedIncoming.targetAvatar ?? existing.targetAvatar,
      avatarText: appliedIncoming.avatarText ?? existing.avatarText,
      avatarBg: appliedIncoming.avatarBg ?? existing.avatarBg,
      lastMessageId: appliedIncoming.lastMessageId ?? existing.lastMessageId,
      lastMessageSequence:
          appliedIncoming.lastMessageSequence ?? existing.lastMessageSequence,
      lastReadSequence: _maxSeq(
        appliedIncoming.lastReadSequence,
        existing.lastReadSequence,
      ),
      lastMessagePreview: _preferConversationPreview(
        existing,
        appliedIncoming,
        preview,
      ),
      lastMessageType: appliedIncoming.lastMessageType,
      lastMessageSenderName:
          appliedIncoming.lastMessageSenderName ??
          existing.lastMessageSenderName,
      lastMessageIsSelf: appliedIncoming.lastMessageIsSelf,
      lastMessageCustomType:
          appliedIncoming.lastMessageCustomType ??
          existing.lastMessageCustomType,
      lastMessageFileName:
          appliedIncoming.lastMessageFileName ?? existing.lastMessageFileName,
      lastMessageSystemEventKey:
          appliedIncoming.lastMessageSystemEventKey ??
          existing.lastMessageSystemEventKey,
      lastMessageStatus: appliedIncoming.lastMessageStatus,
      lastMessageHasAtMe: appliedIncoming.lastMessageHasAtMe,
      groupMemberCount: appliedIncoming.groupMemberCount,
      updatedAt: updatedAt,
      unreadCount: incrementUnread
          ? math.max(appliedIncoming.unreadCount, existing.unreadCount + 1)
          : appliedIncoming.unreadCount,
      isPinned: appliedIncoming.isPinned,
      isMuted: appliedIncoming.isMuted,
      online: appliedIncoming.online,
      onlineDeviceTypes: appliedIncoming.onlineDeviceTypes,
      lastActiveTime: appliedIncoming.lastActiveTime ?? existing.lastActiveTime,
    );
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: _sortConversations(_dedupeConversations(items)),
    );

    // ========== 【新增】缓存写穿 ==========
    _schedulePersistCache();
    // ========== 【新增结束】 ==========
  }

  void patchLastMessageStatus({
    required String chatId,
    required String? messageId,
    required MessageStatus status,
  }) {
    final items = [...state.conversations];
    final index = items.indexWhere((item) => item.chatId == chatId);
    if (index < 0) {
      return;
    }
    final conversation = items[index];
    if (messageId != null &&
        messageId.isNotEmpty &&
        conversation.lastMessageId != null &&
        conversation.lastMessageId != messageId) {
      return;
    }
    if (conversation.lastMessageStatus == MessageStatus.recalled &&
        status != MessageStatus.recalled) {
      return;
    }
    items[index] = conversation.copyWith(lastMessageStatus: status);
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: items,
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  void markConversationRead(String chatId) {
    final items = [...state.conversations];
    final index = items.indexWhere((item) => item.chatId == chatId);
    if (index < 0) {
      return;
    }
    items[index] = items[index].copyWith(unreadCount: 0);
    final lastSequence = items[index].lastMessageSequence?.trim() ?? '';
    if (lastSequence.isNotEmpty) {
      items[index] = items[index].copyWith(lastReadSequence: lastSequence);
    }
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: items,
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  Future<void> markConversationReadRemotely(String chatId) async {
    final conversation = state.conversations
        .where((item) => item.chatId == chatId)
        .firstOrNull;
    if (conversation == null) {
      return;
    }
    final readSequence =
        conversation.lastMessageSequence ??
        conversation.lastReadSequence ??
        '0';
    await _conversationRepository.markConversationRead(
      chatId: chatId,
      readSequence: readSequence,
    );
    markConversationRead(chatId);
  }

  void markConversationUnreadLocally(String chatId) {
    final items = [...state.conversations];
    final index = items.indexWhere((item) => item.chatId == chatId);
    if (index < 0) {
      return;
    }
    items[index] = items[index].copyWith(
      unreadCount: math.max(items[index].unreadCount, 1),
    );
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: items,
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  /// 激活对话（进入对话页时调用）
  void activateChat(String chatId) {
    final items = state.conversations;
    final index = items.indexWhere((item) => item.chatId == chatId);
    final unreadCount = index >= 0 ? items[index].unreadCount : 0;
    activeConversationService.activateChat(chatId, unreadCount: unreadCount);
  }

  /// 注销对话（离开对话页时调用）
  void deactivateChat(String chatId) {
    if (activeConversationService.isActive(chatId)) {
      activeConversationService.deactivateChat();
    }
  }

  void patchPresence({
    required String chatId,
    required bool online,
    required List<int> onlineDeviceTypes,
    int? lastActiveTime,
  }) {
    final items = [...state.conversations];
    final index = items.indexWhere((item) => item.chatId == chatId);
    if (index < 0) {
      return;
    }
    items[index] = items[index].copyWith(
      online: online,
      onlineDeviceTypes: onlineDeviceTypes,
      lastActiveTime: lastActiveTime,
    );
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: items,
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  Future<void> deleteConversation(String chatId) async {
    await _conversationRepository.deleteConversation(chatId: chatId);
    final items = [...state.conversations]
      ..removeWhere((item) => item.chatId == chatId);
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: items,
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  void clearConversationPreview({required String chatId, DateTime? updatedAt}) {
    final items = [...state.conversations];
    final index = items.indexWhere((item) => item.chatId == chatId);
    if (index < 0) {
      return;
    }
    items[index] = items[index].copyWith(
      lastMessageId: null,
      lastMessagePreview: '',
      unreadCount: 0,
      updatedAt: updatedAt ?? items[index].updatedAt,
    );
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: _sortConversations(items),
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  void patchConversationSettings({
    required String chatId,
    bool? isPinned,
    bool? isMuted,
  }) {
    final items = [...state.conversations];
    final index = items.indexWhere((item) => item.chatId == chatId);
    if (index < 0) {
      return;
    }
    items[index] = items[index].copyWith(
      isPinned: isPinned ?? items[index].isPinned,
      isMuted: isMuted ?? items[index].isMuted,
    );
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: _sortConversations(items),
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  void patchConversationTitle({
    required String chatId,
    required String title,
    String? targetId,
    ConversationType? conversationType,
  }) {
    if (title.isEmpty) {
      return;
    }
    final items = [...state.conversations];
    final index = _findConversationIndex(
      items,
      chatId: chatId,
      targetId: targetId,
      conversationType: conversationType,
    );
    if (index < 0) {
      return;
    }
    if (items[index].title == title) {
      return;
    }
    items[index] = items[index].copyWith(title: title);
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: _sortConversations(items),
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  /// 更新会话目标头像（用于对方头像变更时同步到会话列表）
  void patchConversationAvatar({
    required String targetId,
    required String avatarUrl,
    ConversationType? conversationType,
  }) {
    if (targetId.isEmpty || targetId == '0') {
      return;
    }
    final normalizedAvatar = avatarUrl.trim();
    if (normalizedAvatar.isEmpty) {
      return;
    }
    final items = [...state.conversations];
    final index = _findConversationIndex(
      items,
      chatId: '',
      targetId: targetId,
      conversationType: conversationType,
    );
    if (index < 0) {
      return;
    }
    if (items[index].targetAvatar?.trim() == normalizedAvatar) {
      return;
    }
    items[index] = items[index].copyWith(targetAvatar: normalizedAvatar);
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: _sortConversations(items),
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  void applyBadgeSnapshot(
    Map<String, int> conversationBadges, {
    bool incremental = false,
  }) {
    if (state.conversations.isEmpty) {
      return;
    }
    if (incremental && conversationBadges.isEmpty) {
      return;
    }
    var changed = false;
    final items = [...state.conversations];
    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      if (incremental && !conversationBadges.containsKey(item.chatId)) {
        continue;
      }
      final serverUnread = conversationBadges[item.chatId] ?? 0;
      if (serverUnread > 0) {
        // 对正在查看的对话，强制清零角标
        final isActive = activeConversationService.isActive(item.chatId);
        final expectedUnread = isActive ? 0 : serverUnread;
        if (item.unreadCount != expectedUnread) {
          items[index] = item.copyWith(unreadCount: expectedUnread);
          changed = true;
        }
        continue;
      }
      final lastSequence = item.lastMessageSequence?.trim() ?? '';
      final nextReadSequence = lastSequence.isNotEmpty
          ? lastSequence
          : item.lastReadSequence;
      if (item.unreadCount != 0 || nextReadSequence != item.lastReadSequence) {
        items[index] = item.copyWith(
          unreadCount: 0,
          lastReadSequence: nextReadSequence,
        );
        changed = true;
      }
    }
    if (!changed) {
      return;
    }
    state = state.copyWith(
      status: ConversationListStatus.ready,
      conversations: items,
    );
    // 【缓存写穿】
    _schedulePersistCache();
  }

  List<Conversation> _sortConversations(List<Conversation> items) {
    items.sort((left, right) {
      if (left.isPinned != right.isPinned) {
        return left.isPinned ? -1 : 1;
      }
      return right.updatedAt.compareTo(left.updatedAt);
    });
    return items;
  }

  /// 查找插入位置（假设列表已按置顶+时间排序）
  int _findInsertionIndex(List<Conversation> items, Conversation item) {
    for (var i = 0; i < items.length; i++) {
      final existing = items[i];
      if (item.isPinned != existing.isPinned) {
        if (item.isPinned && !existing.isPinned) {
          return i; // 置顶项插入到非置顶项之前
        }
        continue;
      }
      // 同为置顶或非置顶，按时间降序
      if (item.updatedAt.isAfter(existing.updatedAt)) {
        return i;
      }
    }
    return items.length; // 插到末尾
  }

  List<Conversation> _replaceSyncedConversations(List<Conversation> incoming) {
    final items = incoming
        .where((item) => !item.deletedByUser)
        .toList(growable: true);
    return _sortConversations(_dedupeConversations(items));
  }

  List<Conversation> _mergeSyncedConversations({
    required List<Conversation> current,
    required List<Conversation> incoming,
  }) {
    if (incoming.isEmpty) {
      return current;
    }
    final items = [...current];
    for (final conversation in incoming) {
      final index = items.indexWhere(
        (item) => item.chatId == conversation.chatId,
      );
      if (conversation.deletedByUser) {
        if (index >= 0) {
          items.removeAt(index);
        }
        continue;
      }
      if (index < 0) {
        items.add(conversation);
        continue;
      }
      final existing = items[index];
      if (!_shouldApplySnapshot(existing, conversation)) {
        continue;
      }
      items[index] = existing.copyWith(
        title: conversation.title.isEmpty ? existing.title : conversation.title,
        conversationType: conversation.conversationType,
        conversationVersion:
            conversation.conversationVersion ?? existing.conversationVersion,
        targetId: conversation.targetId ?? existing.targetId,
        targetAvatar: conversation.targetAvatar ?? existing.targetAvatar,
        avatarText: conversation.avatarText ?? existing.avatarText,
        avatarBg: conversation.avatarBg ?? existing.avatarBg,
        lastMessageId: conversation.lastMessageId ?? existing.lastMessageId,
        lastMessageSequence:
            conversation.lastMessageSequence ?? existing.lastMessageSequence,
        lastReadSequence: _maxSeq(
          conversation.lastReadSequence,
          existing.lastReadSequence,
        ),
        lastMessagePreview: _preferConversationPreview(
          existing,
          conversation,
          conversation.lastMessagePreview,
        ),
        lastMessageType: conversation.lastMessageType,
        lastMessageSenderName:
            conversation.lastMessageSenderName ??
            existing.lastMessageSenderName,
        lastMessageIsSelf: conversation.lastMessageIsSelf,
        lastMessageCustomType:
            conversation.lastMessageCustomType ??
            existing.lastMessageCustomType,
        lastMessageFileName:
            conversation.lastMessageFileName ?? existing.lastMessageFileName,
        lastMessageSystemEventKey:
            conversation.lastMessageSystemEventKey ??
            existing.lastMessageSystemEventKey,
        lastMessageStatus: conversation.lastMessageStatus,
        lastMessageHasAtMe: conversation.lastMessageHasAtMe,
        groupMemberCount: conversation.groupMemberCount,
        groupMemberAvatars: conversation.groupMemberAvatars.isNotEmpty
            ? conversation.groupMemberAvatars
            : existing.groupMemberAvatars,
        groupMemberItems: conversation.groupMemberItems.isNotEmpty
            ? conversation.groupMemberItems
            : existing.groupMemberItems,
        updatedAt: conversation.updatedAt,
        unreadCount: conversation.unreadCount,
        isPinned: conversation.isPinned,
        isMuted: conversation.isMuted,
        deletedByUser: false,
        online: conversation.online,
        onlineDeviceTypes: conversation.onlineDeviceTypes,
        lastActiveTime: conversation.lastActiveTime ?? existing.lastActiveTime,
      );
    }
    return _sortConversations(_dedupeConversations(items));
  }

  int _findConversationIndex(
    List<Conversation> items, {
    required String chatId,
    String? targetId,
    ConversationType? conversationType,
  }) {
    final normalizedChatId = chatId.trim();
    if (normalizedChatId.isNotEmpty) {
      final byChatId = items.indexWhere(
        (item) => item.chatId == normalizedChatId,
      );
      if (byChatId >= 0) {
        return byChatId;
      }
    }
    final normalizedTargetId = targetId?.trim() ?? '';
    if (normalizedTargetId.isNotEmpty && conversationType != null) {
      return items.indexWhere(
        (item) =>
            (item.targetId?.trim() ?? '') == normalizedTargetId &&
            item.conversationType == conversationType,
      );
    }
    return -1;
  }

  List<Conversation> _dedupeConversations(List<Conversation> items) {
    if (items.length < 2) {
      return items;
    }
    final ordered = [...items];
    final byIdentity = <String, Conversation>{};
    for (final item in ordered) {
      final key = _conversationIdentityKey(item);
      final existing = byIdentity[key];
      if (existing == null) {
        byIdentity[key] = item;
        continue;
      }
      byIdentity[key] = _mergeDuplicateConversation(existing, item);
    }
    return byIdentity.values.toList(growable: true);
  }

  String _conversationIdentityKey(Conversation item) {
    final targetId = item.targetId?.trim() ?? '';
    if (targetId.isNotEmpty && targetId != '0') {
      return '${item.conversationType.name}:$targetId';
    }
    return 'chat:${item.chatId.trim()}';
  }

  Conversation _mergeDuplicateConversation(
    Conversation left,
    Conversation right,
  ) {
    final preferred = right.updatedAt.isAfter(left.updatedAt) ? right : left;
    final fallback = identical(preferred, right) ? left : right;
    final mergedPreview = _preferConversationPreview(
      preferred,
      fallback,
      preferred.lastMessagePreview,
    );
    return preferred.copyWith(
      chatId: preferred.chatId.trim().isNotEmpty
          ? preferred.chatId
          : fallback.chatId,
      title: preferred.title.trim().isNotEmpty
          ? preferred.title
          : fallback.title,
      conversationVersion:
          preferred.conversationVersion?.trim().isNotEmpty == true
          ? preferred.conversationVersion
          : fallback.conversationVersion,
      targetId: preferred.targetId?.trim().isNotEmpty == true
          ? preferred.targetId
          : fallback.targetId,
      targetAvatar: preferred.targetAvatar?.trim().isNotEmpty == true
          ? preferred.targetAvatar
          : fallback.targetAvatar,
      avatarText: preferred.avatarText?.trim().isNotEmpty == true
          ? preferred.avatarText
          : fallback.avatarText,
      avatarBg: preferred.avatarBg?.trim().isNotEmpty == true
          ? preferred.avatarBg
          : fallback.avatarBg,
      lastMessageId: preferred.lastMessageId ?? fallback.lastMessageId,
      lastMessageSequence: _maxSeq(
        preferred.lastMessageSequence,
        fallback.lastMessageSequence,
      ),
      lastReadSequence: _maxSeq(
        preferred.lastReadSequence,
        fallback.lastReadSequence,
      ),
      lastMessagePreview: mergedPreview,
      lastMessageType: preferred.lastMessageType,
      lastMessageSenderName:
          preferred.lastMessageSenderName ?? fallback.lastMessageSenderName,
      lastMessageIsSelf: preferred.lastMessageIsSelf,
      lastMessageCustomType:
          preferred.lastMessageCustomType ?? fallback.lastMessageCustomType,
      lastMessageFileName:
          preferred.lastMessageFileName ?? fallback.lastMessageFileName,
      lastMessageSystemEventKey:
          preferred.lastMessageSystemEventKey ??
          fallback.lastMessageSystemEventKey,
      lastMessageStatus: preferred.lastMessageStatus,
      lastMessageHasAtMe:
          preferred.lastMessageHasAtMe || fallback.lastMessageHasAtMe,
      groupMemberCount: math.max(
        preferred.groupMemberCount,
        fallback.groupMemberCount,
      ),
      updatedAt: preferred.updatedAt.isAfter(fallback.updatedAt)
          ? preferred.updatedAt
          : fallback.updatedAt,
      unreadCount: math.max(preferred.unreadCount, fallback.unreadCount),
      isPinned: preferred.isPinned || fallback.isPinned,
      isMuted: preferred.isMuted || fallback.isMuted,
      online: preferred.online || fallback.online,
      onlineDeviceTypes: preferred.onlineDeviceTypes.isNotEmpty
          ? preferred.onlineDeviceTypes
          : fallback.onlineDeviceTypes,
      lastActiveTime:
          math.max(
                preferred.lastActiveTime ?? 0,
                fallback.lastActiveTime ?? 0,
              ) >
              0
          ? math.max(
              preferred.lastActiveTime ?? 0,
              fallback.lastActiveTime ?? 0,
            )
          : null,
    );
  }

  String _preferConversationPreview(
    Conversation existing,
    Conversation incoming,
    String candidate,
  ) {
    if (candidate.trim().isEmpty) {
      return existing.lastMessagePreview;
    }
    final sameMessage =
        (existing.lastMessageId?.trim().isNotEmpty == true &&
            existing.lastMessageId == incoming.lastMessageId) ||
        ((existing.lastMessageSequence?.trim().isNotEmpty ?? false) &&
            existing.lastMessageSequence == incoming.lastMessageSequence);
    if (!sameMessage || incoming.conversationType != ConversationType.group) {
      return candidate;
    }
    final existingPreview = existing.lastMessagePreview.trim();
    final incomingPreview = candidate.trim();
    if (_looksAttributedGroupPreview(existingPreview) &&
        !_looksAttributedGroupPreview(incomingPreview)) {
      return existingPreview;
    }
    return candidate;
  }

  bool _looksAttributedGroupPreview(String preview) {
    if (preview.isEmpty) {
      return false;
    }
    return preview.contains(': ') || preview.contains('：');
  }

  bool _shouldApplySnapshot(Conversation existing, Conversation incoming) {
    final incomingVersion = incoming.conversationVersion?.trim() ?? '';
    final currentVersion = existing.conversationVersion?.trim() ?? '';
    if (incomingVersion.isEmpty || currentVersion.isEmpty) {
      return true;
    }
    return _compareCursor(incomingVersion, currentVersion) > 0;
  }

  String? _maxSeq(String? left, String? right) {
    final a = left?.trim() ?? '';
    final b = right?.trim() ?? '';
    if (a.isEmpty) {
      return b.isEmpty ? null : b;
    }
    if (b.isEmpty) {
      return a;
    }
    return _compareCursor(a, b) >= 0 ? a : b;
  }

  int _compareCursor(String left, String right) {
    final leftInt = BigInt.tryParse(left);
    final rightInt = BigInt.tryParse(right);
    if (leftInt != null && rightInt != null) {
      return leftInt.compareTo(rightInt);
    }
    if (left.length != right.length) {
      return left.length.compareTo(right.length);
    }
    return left.compareTo(right);
  }
}
