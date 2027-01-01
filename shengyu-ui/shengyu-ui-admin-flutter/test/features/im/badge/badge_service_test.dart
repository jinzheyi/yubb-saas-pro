import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/active_conversation_service.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';

class _DelayedHttpAdapter implements HttpClientAdapter {
  _DelayedHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('BadgeService & TabBadgeDisplay', () {
    test('全量快照正确设置 hasServerSnapshot 与四大 Tab 状态', () {
      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      service.applyWebSocketPayload({
        'unreadCount': 7,
        'conversationBadges': [
          {'conversationId': '101', 'unreadCount': 4},
          {'conversationId': '102', 'unreadCount': 3},
        ],
        'menuBadges': [
          {'menuId': BadgeMenuIds.contactsGroupJoinRequest, 'badgeCount': 2},
          {'menuId': BadgeMenuIds.workbenchBpmPending, 'badgeCount': 5},
          {'menuId': BadgeMenuIds.workbenchNoticeUnread, 'badgeCount': 12},
        ],
      });

      expect(service.state.hasServerSnapshot, isTrue);
      expect(service.state.totalUnreadCount, 7);
      expect(service.state.conversationBadges, {'101': 4, '102': 3});
      expect(service.state.contactsTabBadge, 2);
      expect(service.state.workbenchTabDisplay, TabBadgeDisplay.count(5));
    });

    test('工作台强弱角标规则：待审批显数字，无待审批仅公告/通知降级显小红点', () {
      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      // 仅未读公告 -> 红点
      service.syncWorkbenchSummary(
        pendingBpm: 0,
        unreadNotice: 3,
        unreadNotify: 0,
      );
      expect(service.state.workbenchTabBadge, 0);
      expect(service.state.workbenchTabDisplay, const TabBadgeDisplay.dot());

      // 出现待审批 -> 升级为数字（不叠加公告数）
      service.syncWorkbenchSummary(
        pendingBpm: 2,
        unreadNotice: 3,
        unreadNotify: 4,
      );
      expect(service.state.workbenchTabBadge, 2);
      expect(service.state.workbenchTabDisplay, TabBadgeDisplay.count(2));

      // 全部清空 -> 无角标
      service.syncWorkbenchSummary(
        pendingBpm: 0,
        unreadNotice: 0,
        unreadNotify: 0,
      );
      expect(service.state.workbenchTabDisplay, const TabBadgeDisplay.none());
    });

    test('增量更新仅合并变化会话，保留其他会话与 menuBadges', () {
      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      service.applyWebSocketPayload({
        'unreadCount': 5,
        'conversationBadges': [
          {'conversationId': '101', 'unreadCount': 5},
        ],
        'menuBadges': [
          {'menuId': BadgeMenuIds.workbenchBpmPending, 'badgeCount': 3},
        ],
      });

      service.applyIncrementalPayload({
        'incremental': true,
        'unreadCount': 8,
        'conversationBadges': [
          {'conversationId': '102', 'unreadCount': 3},
        ],
      });

      expect(service.state.totalUnreadCount, 8);
      expect(service.state.conversationBadges, {'101': 5, '102': 3});
      expect(service.state.workbenchTabDisplay, TabBadgeDisplay.count(3));
    });

    test('clearConversationBadge 对免打扰会话清零时不得误扣 totalUnreadCount', () {
      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      // 正常会话 101 有 3 条未读，免打扰会话 202 有 5 条未读；服务端 totalUnreadCount 为 3
      service.applyWebSocketPayload({
        'unreadCount': 3,
        'conversationBadges': [
          {'conversationId': '101', 'unreadCount': 3},
          {'conversationId': '202', 'unreadCount': 5},
        ],
        'menuBadges': const [],
      });

      // 进入免打扰会话 202：移除 202 的红点，但不扣减 101 的 3 条强未读
      service.clearConversationBadge('202', isMuted: true);
      expect(service.state.conversationBadges.containsKey('202'), isFalse);
      expect(service.state.totalUnreadCount, 3);

      // 进入正常会话 101：扣除 3 条，归零
      service.clearConversationBadge('101', isMuted: false);
      expect(service.state.conversationBadges.isEmpty, isTrue);
      expect(service.state.totalUnreadCount, 0);
    });

    test('单调序号防乱序：慢速旧 HTTP 响应不会覆盖更新的 WebSocket 推送', () async {
      final completer = Completer<ResponseBody>();
      final dio = Dio()
        ..httpClientAdapter = _DelayedHttpAdapter((_) => completer.future);

      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      // 发起较慢的 HTTP 全量初始化
      final pendingHttp = service.initBadgeData(dio);

      // 在 HTTP 返回前，WS 推送了最新状态（totalUnreadCount = 9）
      service.applyWebSocketPayload({
        'unreadCount': 9,
        'conversationBadges': [
          {'conversationId': '101', 'unreadCount': 9},
        ],
        'menuBadges': const [],
      });
      expect(service.state.totalUnreadCount, 9);

      // 慢速 HTTP 返回陈旧数据（totalUnreadCount = 1），应被丢弃
      completer.complete(
        ResponseBody.fromString(
          '{"code":0,"data":{"unreadCount":1,"conversationBadges":[{"chatId":"101","unreadCount":1}],"menuBadges":[]}}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      await pendingHttp;

      expect(service.state.totalUnreadCount, 9);
      expect(service.state.conversationBadges['101'], 9);
    });

    test('reset 彻底清空内存状态', () {
      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      service.applyWebSocketPayload({
        'unreadCount': 4,
        'conversationBadges': [
          {'conversationId': '101', 'unreadCount': 4},
        ],
        'menuBadges': [
          {'menuId': BadgeMenuIds.contactsGroupJoinRequest, 'badgeCount': 1},
        ],
      });

      service.reset();
      expect(service.state.totalUnreadCount, 0);
      expect(service.state.conversationBadges, isEmpty);
      expect(service.state.menuBadges, isEmpty);
      expect(service.state.hasServerSnapshot, isFalse);
    });

    test('markConversationUnread 与 toggleConversationMuted 实现 0ms 乐观闭环', () {
      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      service.applyWebSocketPayload({
        'unreadCount': 2,
        'conversationBadges': [
          {'conversationId': '101', 'unreadCount': 2},
        ],
        'menuBadges': const [],
      });

      // 手动将已读的非免打扰会话 202 标为未读 -> 总数 +1
      service.markConversationUnread('202', isMuted: false);
      expect(service.state.conversationBadges['202'], 1);
      expect(service.state.totalUnreadCount, 3);

      // 手动将已读的免打扰会话 303 标为未读 -> 列表出现红点(1)，但总数不变
      service.markConversationUnread('303', isMuted: true);
      expect(service.state.conversationBadges['303'], 1);
      expect(service.state.totalUnreadCount, 3);

      // 将会话 101 开启免打扰 -> 总数即时扣减 2
      service.toggleConversationMuted('101', isMuted: true);
      expect(service.state.totalUnreadCount, 1);

      // 关闭免打扰 -> 总数即时恢复 +2
      service.toggleConversationMuted('101', isMuted: false);
      expect(service.state.totalUnreadCount, 3);
    });

    test('syncBpmPendingCount 仅更新待审批计数，保留公告/站内信弱提醒', () {
      final service = BadgeService(scopeKey: 't1_u1', loadPersisted: false);
      addTearDown(service.dispose);

      service.syncWorkbenchSummary(
        pendingBpm: 3,
        unreadNotice: 5,
        unreadNotify: 2,
      );
      expect(service.state.workbenchTabDisplay, TabBadgeDisplay.count(3));

      // 审批中心全部处理完毕 -> 待审批归 0，自动降级为红点（因仍有未读公告/站内信）
      service.syncBpmPendingCount(0);
      expect(service.state.workbenchTabBadge, 0);
      expect(service.state.workbenchUnreadNoticeCount, 5);
      expect(service.state.workbenchUnreadNotifyCount, 2);
      expect(service.state.workbenchTabDisplay, const TabBadgeDisplay.dot());
    });
  });

  group('ActiveConversationService', () {
    test('切聊竞态保护：旧页面 A 延迟 deactivateChat(A) 不得误注销新激活会话 B', () {
      final active = ActiveConversationService();
      addTearDown(active.dispose);

      active.activateChat('chat_A');
      expect(active.isActive('chat_A'), isTrue);

      // 切换到 chat_B
      active.activateChat('chat_B');
      expect(active.isActive('chat_B'), isTrue);

      // chat_A 的延迟 dispose 回调到达，应忽略
      active.deactivateChat('chat_A');
      expect(active.isActive('chat_B'), isTrue);
      expect(active.state.currentChatId, 'chat_B');

      // chat_B 正常注销
      active.deactivateChat('chat_B');
      expect(active.state.isViewing, isFalse);
      expect(active.state.currentChatId, isNull);
    });
  });
}
