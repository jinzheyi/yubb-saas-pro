import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/group_context_args.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error_mapper.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/repositories/group_settings_repository.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/states/group_members_state.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/states/group_settings_state.dart';
import 'package:shengyu_ui_admin_im/shared/utils/im_avatar.dart';

class GroupMembersController extends StateNotifier<GroupMembersState> {
  GroupMembersController(this._repository, this._args, this._currentUserId)
    : super(
        GroupMembersState(
          groupName: _args.groupName?.trim().isNotEmpty == true
              ? _args.groupName!
              : '',
          currentUserId: _currentUserId,
        ),
      ) {
    load();
  }

  final GroupSettingsRepository _repository;
  final GroupContextArgs _args;
  final String _currentUserId;
  bool _disposed = false;
  Completer<void>? _loadCompleter;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load({bool force = false}) async {
    if (_disposed) {
      return;
    }
    // 优化：如果正在加载中，返回现有 Completer，避免并发重复请求
    if (_loadCompleter != null) {
      return _loadCompleter!.future;
    }
    // 优化：非强制刷新且已有数据且非错误状态，不重复加载（防抖）
    if (!force &&
        state.status == GroupMembersStatus.ready &&
        state.members.isNotEmpty) {
      return;
    }

    _loadCompleter = Completer<void>();
    if (state.members.isEmpty) {
      state = state.copyWith(status: GroupMembersStatus.loading, error: null);
    }
    try {
      final members = await _repository.getGroupMembers(_args.groupId);
      if (_disposed) {
        return;
      }
      var currentUserRoleCode = state.currentUserRoleCode;
      final items = members.map((member) {
        if (member.userId == _currentUserId) {
          currentUserRoleCode = member.role;
        }
        return GroupMemberPreviewItem(
          id: member.userId,
          name: member.nickname.isNotEmpty ? member.nickname : member.userName,
          roleCode: member.role,
          colorValue: _memberColorValue(member.userId),
          avatarUrl: member.avatarUrl,
          deptName: member.deptName,
          joinTime: member.joinTime,
          muteEndTime: member.muteEndTime,
          isMuted: member.isMuted,
        );
      }).toList();

      // 从群设置状态中获取 groupMemberStatus
      int? groupMemberStatus;
      try {
        final settingsState = await _repository.getGroupSettings(_args.groupId);
        groupMemberStatus = settingsState.groupMemberStatus;
      } catch (_) {
        // 忽略，使用默认值
      }

      final validSelections = state.selectedMemberIds
          .where((memberId) => items.any((item) => item.id == memberId))
          .toSet();
      state = state.copyWith(
        status: GroupMembersStatus.ready,
        members: items,
        currentUserRoleCode: currentUserRoleCode,
        selectedMemberIds: validSelections,
        groupMemberStatus: groupMemberStatus,
      );
    } catch (error, stackTrace) {
      if (_disposed) {
        return;
      }
      state = state.copyWith(
        status: GroupMembersStatus.failed,
        error: AppErrorMapper.map(error, stackTrace),
      );
    } finally {
      final completer = _loadCompleter;
      _loadCompleter = null;
      completer?.complete();
    }
  }

  void updateKeyword(String value) {
    state = state.copyWith(keyword: value);
  }

  void toggleSelection(String memberId) {
    final next = state.selectedMemberIds.toSet();
    if (!next.add(memberId)) {
      next.remove(memberId);
    }
    state = state.copyWith(selectedMemberIds: next);
  }

  void clearSelection() {
    if (state.selectedMemberIds.isEmpty) {
      return;
    }
    state = state.copyWith(selectedMemberIds: <String>{});
  }

  Future<void> removeMembers(List<String> memberIds) async {
    await Future.wait(
      memberIds.map(
        (memberId) => _repository.removeGroupMember(
          groupId: _args.groupId,
          memberUserId: memberId,
        ),
      ),
    );
    if (!_disposed) {
      final removedSet = memberIds.toSet();
      state = state.copyWith(
        members: state.members
            .where((item) => !removedSet.contains(item.id))
            .toList(growable: false),
      );
    }
    await load(force: true);
  }

  GroupMemberPreviewItem _copyMemberItem(
    GroupMemberPreviewItem item, {
    int? roleCode,
    bool? isMuted,
  }) {
    return GroupMemberPreviewItem(
      id: item.id,
      name: item.name,
      roleCode: roleCode ?? item.roleCode,
      colorValue: item.colorValue,
      avatarUrl: item.avatarUrl,
      deptName: item.deptName,
      joinTime: item.joinTime,
      muteEndTime: item.muteEndTime,
      isMuted: isMuted ?? item.isMuted,
    );
  }

  Future<void> transferOwner(String memberId) async {
    await _repository.transferGroupOwner(
      groupId: _args.groupId,
      newOwnerId: memberId,
    );
    if (!_disposed) {
      state = state.copyWith(
        currentUserRoleCode: _currentUserId == memberId ? 1 : 3,
        members: state.members.map((item) {
          if (item.id == memberId) {
            return _copyMemberItem(item, roleCode: 1);
          }
          if (item.id == _currentUserId) {
            return _copyMemberItem(item, roleCode: 3);
          }
          return item;
        }).toList(growable: false),
      );
    }
    await load(force: true);
  }

  Future<void> setMemberRole({
    required String memberId,
    required int role,
  }) async {
    await _repository.setGroupMemberRole(
      groupId: _args.groupId,
      memberUserId: memberId,
      role: role,
    );
    if (!_disposed) {
      state = state.copyWith(
        members: state.members
            .map(
              (item) => item.id == memberId
                  ? _copyMemberItem(item, roleCode: role)
                  : item,
            )
            .toList(growable: false),
      );
    }
    await load(force: true);
  }

  Future<void> setMemberMuted({
    required String memberId,
    required bool muted,
  }) async {
    await _repository.setGroupMemberMuted(
      groupId: _args.groupId,
      memberUserId: memberId,
      muted: muted,
    );
    if (!_disposed) {
      state = state.copyWith(
        members: state.members
            .map(
              (item) => item.id == memberId
                  ? _copyMemberItem(item, isMuted: muted)
                  : item,
            )
            .toList(growable: false),
      );
    }
    await load(force: true);
  }

  int _memberColorValue(String seed) {
    return getUserAvatarColor(seed).toARGB32();
  }
}
