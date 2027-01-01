import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/storage/storage_key_registry.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/active_conversation_service.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/providers/conversation_providers.dart';
import 'package:shengyu_ui_admin_im/features/update/presentation/providers/update_providers.dart';

// ============================================================
// 类型定义与展示模型
// ============================================================

/// Tab / 入口角标视觉形态（对齐企微/飞书/微信规范）
enum BadgeVisualMode {
  /// 无角标
  none,

  /// 弱提醒纯小红点（如工作台仅未读公告/站内信、“我”Tab 版本更新）
  dot,

  /// 强提醒数字角标（如非免打扰未读消息、入群待审批、待我审批）
  count,
}

/// 统一角标展示快照
@immutable
class TabBadgeDisplay {
  const TabBadgeDisplay._({required this.mode, required this.count});

  const TabBadgeDisplay.none() : mode = BadgeVisualMode.none, count = 0;

  const TabBadgeDisplay.dot() : mode = BadgeVisualMode.dot, count = 0;

  factory TabBadgeDisplay.count(int count) {
    if (count <= 0) {
      return const TabBadgeDisplay.none();
    }
    return TabBadgeDisplay._(mode: BadgeVisualMode.count, count: count);
  }

  final BadgeVisualMode mode;
  final int count;

  bool get isVisible => mode != BadgeVisualMode.none;
  bool get isDot => mode == BadgeVisualMode.dot;
  bool get isCount => mode == BadgeVisualMode.count && count > 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TabBadgeDisplay &&
        other.mode == mode &&
        other.count == count;
  }

  @override
  int get hashCode => Object.hash(mode, count);

  @override
  String toString() => 'TabBadgeDisplay(mode: $mode, count: $count)';
}

/// 会话角标（对应 Protobuf ConversationBadge）
class ConversationBadgeItem {
  const ConversationBadgeItem({required this.chatId, required this.unreadCount});

  final String chatId;
  final int unreadCount;
}

/// 菜单角标（对应 Protobuf MenuBadge）
class MenuBadgeItem {
  const MenuBadgeItem({required this.menuId, required this.badgeCount});

  final String menuId;
  final int badgeCount;
}

// ============================================================
// 菜单角标 ID 常量（与后端 MenuBadge.menuId 一致）
// ============================================================

class BadgeMenuIds {
  /// 通讯录 → 群组加入申请（Tab 栏 + 列表项共用）
  static const contactsGroupJoinRequest = 'contactsGroupJoinRequest';

  /// 工作台 → 强待办总数（当前等于待我审批数，兼容旧版协议）
  static const workbenchTodo = 'workbenchTodo';

  /// 工作台 → 待我审批数（强待办：驱动工作台 Tab 数字）
  static const workbenchBpmPending = 'workbenchBpmPending';

  /// 工作台 → 未读企业公告数（弱提醒：无强待办时驱动工作台 Tab 红点）
  static const workbenchNoticeUnread = 'workbenchNoticeUnread';

  /// 工作台 → 未读站内通知数（弱提醒：无强待办时驱动工作台 Tab 红点）
  static const workbenchNotifyUnread = 'workbenchNotifyUnread';

  /// 设置 → 版本更新（弱提醒：驱动“我”Tab → 设置 → 关于 三级红点）
  static const settingsVersionUpdate = 'settingsVersionUpdate';
}

// ============================================================
// BadgeState — 不可变状态快照
// ============================================================

class BadgeState {
  const BadgeState({
    this.totalUnreadCount = 0,
    this.conversationBadges = const {},
    this.menuBadges = const {},
    this.lastUpdateTime = 0,
    this.hasServerSnapshot = false,
  });

  /// 消息 tab 强未读总数（来自后端，已排除免打扰/离群/已删除会话）
  final int totalUnreadCount;

  /// chatId -> 未读数（包含免打扰会话，用于会话行渲染红点或数字）
  final Map<String, int> conversationBadges;

  /// menuId -> 角标数
  final Map<String, int> menuBadges;

  /// 最后更新时间戳（毫秒），用于判断持久化缓存是否过期
  final int lastUpdateTime;

  /// 本次会话是否已收到过服务端权威全量快照（用于判断 Map 中缺失的 chatId 是否应视为 0）
  final bool hasServerSnapshot;

  // ====== 派生属性 ======

  /// 消息 tab 角标 = 总未读数（未扣除活跃会话前）
  int get conversationsTabBadge => totalUnreadCount;

  /// 通讯录 tab 角标 = 群组加入申请数
  int get contactsTabBadge =>
      menuBadges[BadgeMenuIds.contactsGroupJoinRequest] ?? 0;

  /// 工作台强待办数（待我审批）
  int get workbenchPendingApprovalCount =>
      menuBadges[BadgeMenuIds.workbenchBpmPending] ??
      menuBadges[BadgeMenuIds.workbenchTodo] ??
      0;

  /// 工作台未读公告数（弱提醒）
  int get workbenchUnreadNoticeCount =>
      menuBadges[BadgeMenuIds.workbenchNoticeUnread] ?? 0;

  /// 工作台未读站内通知数（弱提醒）
  int get workbenchUnreadNotifyCount =>
      menuBadges[BadgeMenuIds.workbenchNotifyUnread] ?? 0;

  /// 工作台 tab 数字角标（仅强待办）
  int get workbenchTabBadge => workbenchPendingApprovalCount;

  /// 工作台是否存在弱提醒（未读公告或未读站内通知）
  bool get hasWorkbenchWeakReminder =>
      workbenchUnreadNoticeCount > 0 || workbenchUnreadNotifyCount > 0;

  /// 工作台 tab 统一展示模型：有强待办显数字，否则有弱提醒显红点
  TabBadgeDisplay get workbenchTabDisplay {
    if (workbenchPendingApprovalCount > 0) {
      return TabBadgeDisplay.count(workbenchPendingApprovalCount);
    }
    if (hasWorkbenchWeakReminder) {
      return const TabBadgeDisplay.dot();
    }
    return const TabBadgeDisplay.none();
  }

  BadgeState copyWith({
    int? totalUnreadCount,
    Map<String, int>? conversationBadges,
    Map<String, int>? menuBadges,
    int? lastUpdateTime,
    bool? hasServerSnapshot,
  }) {
    return BadgeState(
      totalUnreadCount: totalUnreadCount ?? this.totalUnreadCount,
      conversationBadges:
          conversationBadges != null
              ? Map<String, int>.unmodifiable(conversationBadges)
              : this.conversationBadges,
      menuBadges:
          menuBadges != null
              ? Map<String, int>.unmodifiable(menuBadges)
              : this.menuBadges,
      lastUpdateTime: lastUpdateTime ?? this.lastUpdateTime,
      hasServerSnapshot: hasServerSnapshot ?? this.hasServerSnapshot,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalUnreadCount': totalUnreadCount,
      'conversationBadges': conversationBadges,
      'menuBadges': menuBadges,
      'lastUpdateTime': lastUpdateTime,
      'version': _dataVersion,
    };
  }

  factory BadgeState.fromJson(Map<String, dynamic> json) {
    final conv = <String, int>{};
    final rawConv = json['conversationBadges'];
    if (rawConv is Map) {
      rawConv.forEach((k, v) {
        if (k is String && v is num && v.toInt() > 0) {
          conv[k] = v.toInt();
        }
      });
    }
    final menus = <String, int>{};
    final rawMenus = json['menuBadges'];
    if (rawMenus is Map) {
      rawMenus.forEach((k, v) {
        if (k is String && v is num && v.toInt() > 0) {
          menus[k] = v.toInt();
        }
      });
    }
    return BadgeState(
      totalUnreadCount: ((json['totalUnreadCount'] as num?)?.toInt() ?? 0)
          .clamp(0, 1 << 30),
      conversationBadges: Map<String, int>.unmodifiable(conv),
      menuBadges: Map<String, int>.unmodifiable(menus),
      lastUpdateTime: (json['lastUpdateTime'] as num?)?.toInt() ?? 0,
      // 本地持久化恢复不视为本次会话的服务端权威快照
      hasServerSnapshot: false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BadgeState &&
        other.totalUnreadCount == totalUnreadCount &&
        other.hasServerSnapshot == hasServerSnapshot &&
        _mapsEqual(other.conversationBadges, conversationBadges) &&
        _mapsEqual(other.menuBadges, menuBadges) &&
        other.lastUpdateTime == lastUpdateTime;
  }

  @override
  int get hashCode => Object.hash(
    totalUnreadCount,
    hasServerSnapshot,
    _stableMapHash(conversationBadges),
    _stableMapHash(menuBadges),
    lastUpdateTime,
  );

  static const String _dataVersion = '2.0';

  static bool _mapsEqual(Map<String, int> a, Map<String, int> b) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (b[k] != a[k]) return false;
    }
    return true;
  }

  static int _stableMapHash(Map<String, int> map) {
    if (map.isEmpty) return 0;
    final keys = map.keys.toList()..sort();
    return Object.hashAll(keys.map((k) => Object.hash(k, map[k])));
  }
}

// ============================================================
// BadgeService — StateNotifier（企业级角标服务）
// ============================================================

class BadgeService extends StateNotifier<BadgeState> {
  BadgeService({String scopeKey = 'default', bool loadPersisted = true})
    : _scopeKey = scopeKey.trim().isEmpty ? 'default' : scopeKey.trim(),
      super(const BadgeState()) {
    if (loadPersisted && _scopeKey != 'anonymous') {
      unawaited(_loadPersisted());
    }
  }

  static const String _baseUrl = '/system/im/badge/get';
  static const int _dataExpiryMs = 24 * 60 * 60 * 1000; // 24h
  static const int _saveThrottleMs = 1000;
  static const int _maxConversationBadges = 1000;

  final String _scopeKey;
  Timer? _saveThrottleTimer;
  bool _hasPendingSave = false;
  int _lastServerSyncAt = 0;

  /// 单调递增同步序号：防止并发/慢速旧 HTTP 响应或冷启动本地恢复覆盖最新状态
  int _syncSeq = 0;

  String get _storageKey => '${StorageKeyRegistry.imBadgeSnapshot}.$_scopeKey';

  @override
  void dispose() {
    _saveThrottleTimer?.cancel();
    _saveThrottleTimer = null;
    super.dispose();
  }

  // ====== 公共 API ======

  /// 从后端 /system/im/badge/get 初始化角标
  /// 使用单调序号 [_syncSeq] 防乱序，避免慢响应覆盖新状态
  Future<void> initBadgeData(Dio dio, {bool force = false}) async {
    final requestSeq = ++_syncSeq;
    _lastServerSyncAt = DateTime.now().millisecondsSinceEpoch;
    try {
      final response = await dio.get(_baseUrl);
      if (!mounted || requestSeq != _syncSeq) {
        return;
      }
      final result = response.data;
      if (result is! Map<String, dynamic>) return;
      // 后端返回 CommonResult<AppImBadgeRespVO> 包装：
      // {"code":0, "data":{"unreadCount":10, "conversationBadges":[...], "menuBadges":[...]}}
      final payload =
          result['data'] as Map<String, dynamic>? ??
          result['result'] as Map<String, dynamic>?;
      if (payload != null) {
        _applySnapshot(payload, authoritative: true);
      }
    } catch (_) {
      // 失败时保留当前状态
    }
  }

  /// 确保角标数据新鲜（回前台等场景）
  bool isStale({int maxAgeMs = 5000}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _lastServerSyncAt == 0 || (now - _lastServerSyncAt) >= maxAgeMs;
  }

  /// 标记下次拉取忽略冷却期（不再破坏并发序号保护）
  void forceRefresh() {
    _lastServerSyncAt = 0;
  }

  /// 处理 WebSocket 全量 badgeUpdated 推送
  void applyWebSocketPayload(Map<String, dynamic> payload) {
    _syncSeq++;
    _applySnapshot(payload, authoritative: true);
  }

  /// 增量更新角标（仅更新变化的会话，保留其他会话与 menuBadges；若 payload 含 menuBadges 则合并）
  void applyIncrementalPayload(Map<String, dynamic> payload) {
    _syncSeq++;
    final updatedConv = Map<String, int>.from(state.conversationBadges);
    final conversationBadgesList = payload['conversationBadges'] as List?;
    if (conversationBadgesList != null) {
      for (final item in conversationBadgesList) {
        if (item is! Map) continue;
        final chatId =
            (item['chatId'] ?? item['conversationId'])?.toString().trim() ?? '';
        if (chatId.isEmpty || chatId == '0') continue;
        final unreadCount = (item['unreadCount'] as num?)?.toInt() ?? 0;
        if (unreadCount <= 0) {
          updatedConv.remove(chatId);
        } else {
          updatedConv[chatId] = unreadCount;
        }
      }
    }

    final updatedMenus = Map<String, int>.from(state.menuBadges);
    final rawMenus = payload['menuBadges'];
    if (rawMenus is List && rawMenus.isNotEmpty) {
      for (final item in rawMenus) {
        if (item is! Map) continue;
        final menuId = item['menuId']?.toString().trim() ?? '';
        if (menuId.isEmpty) continue;
        final count = (item['badgeCount'] as num?)?.toInt() ?? 0;
        if (count <= 0) {
          updatedMenus.remove(menuId);
        } else {
          updatedMenus[menuId] = count;
        }
      }
    }

    // 优先采用服务端排除免打扰/离群后的权威总未读数；缺失时退化为增量差值估算
    final serverTotal = (payload['unreadCount'] as num?)?.toInt();
    final nextTotal =
        serverTotal != null
            ? (serverTotal < 0 ? 0 : serverTotal)
            : updatedConv.values.fold(0, (sum, v) => sum + v);

    final trimmedConv = _trimConversationBadges(updatedConv);
    final next = state.copyWith(
      totalUnreadCount: nextTotal,
      conversationBadges: trimmedConv,
      menuBadges: updatedMenus,
      lastUpdateTime: DateTime.now().millisecondsSinceEpoch,
    );

    if (next == state) return;
    state = next;
    _throttledPersist();
  }

  /// 工作台首页拉取成功后双向同步到全局角标服务，彻底消除“页内有角标、Tab 上无角标”
  void syncWorkbenchSummary({
    required int pendingBpm,
    required int unreadNotice,
    required int unreadNotify,
  }) {
    final safeBpm = pendingBpm < 0 ? 0 : pendingBpm;
    final safeNotice = unreadNotice < 0 ? 0 : unreadNotice;
    final safeNotify = unreadNotify < 0 ? 0 : unreadNotify;

    final nextMenus = Map<String, int>.from(state.menuBadges);
    void setOrRemove(String key, int value) {
      if (value > 0) {
        nextMenus[key] = value;
      } else {
        nextMenus.remove(key);
      }
    }

    setOrRemove(BadgeMenuIds.workbenchTodo, safeBpm);
    setOrRemove(BadgeMenuIds.workbenchBpmPending, safeBpm);
    setOrRemove(BadgeMenuIds.workbenchNoticeUnread, safeNotice);
    setOrRemove(BadgeMenuIds.workbenchNotifyUnread, safeNotify);

    if (BadgeState._mapsEqual(nextMenus, state.menuBadges)) {
      return;
    }

    state = state.copyWith(
      menuBadges: nextMenus,
      lastUpdateTime: DateTime.now().millisecondsSinceEpoch,
    );
    _throttledPersist();
  }

  /// 审批中心页签计数刷新后同步待我审批数至全局角标（保留公告与站内信弱提醒）
  void syncBpmPendingCount(int pendingBpm) {
    final safeBpm = pendingBpm < 0 ? 0 : pendingBpm;
    final nextMenus = Map<String, int>.from(state.menuBadges);
    if (safeBpm > 0) {
      nextMenus[BadgeMenuIds.workbenchTodo] = safeBpm;
      nextMenus[BadgeMenuIds.workbenchBpmPending] = safeBpm;
    } else {
      nextMenus.remove(BadgeMenuIds.workbenchTodo);
      nextMenus.remove(BadgeMenuIds.workbenchBpmPending);
    }
    if (BadgeState._mapsEqual(nextMenus, state.menuBadges)) {
      return;
    }
    state = state.copyWith(
      menuBadges: nextMenus,
      lastUpdateTime: DateTime.now().millisecondsSinceEpoch,
    );
    _throttledPersist();
  }

  /// 手动将指定会话标为未读（本地乐观同步，与长按菜单“标为未读”闭环）
  void markConversationUnread(String chatId, {bool isMuted = false}) {
    final normalized = chatId.trim();
    if (normalized.isEmpty) return;
    final existing = state.conversationBadges[normalized] ?? 0;
    if (existing > 0) return;

    final nextBadges = Map<String, int>.from(state.conversationBadges)
      ..[normalized] = 1;
    final nextTotal =
        isMuted ? state.totalUnreadCount : state.totalUnreadCount + 1;

    state = state.copyWith(
      totalUnreadCount: nextTotal,
      conversationBadges: nextBadges,
      lastUpdateTime: DateTime.now().millisecondsSinceEpoch,
    );
    _throttledPersist();
  }

  /// 切换会话免打扰时 0ms 乐观重算消息 Tab 强未读总数（随后由服务端 WS 权威校准）
  void toggleConversationMuted(String chatId, {required bool isMuted}) {
    final normalized = chatId.trim();
    if (normalized.isEmpty) return;
    final unread = state.conversationBadges[normalized] ?? 0;
    if (unread <= 0) return;

    final nextTotal = isMuted
        ? (state.totalUnreadCount - unread).clamp(0, state.totalUnreadCount)
        : state.totalUnreadCount + unread;
    if (nextTotal == state.totalUnreadCount) return;

    state = state.copyWith(
      totalUnreadCount: nextTotal,
      lastUpdateTime: DateTime.now().millisecondsSinceEpoch,
    );
    _throttledPersist();
  }

  /// 清空角标（退出登录或切换租户时调用）
  void reset() {
    _syncSeq++;
    _saveThrottleTimer?.cancel();
    _saveThrottleTimer = null;
    _hasPendingSave = false;
    _lastServerSyncAt = 0;
    state = const BadgeState();
    unawaited(_clearPersisted());
  }

  /// 获取指定会话角标
  int getConversationBadge(String chatId) {
    return state.conversationBadges[chatId] ?? 0;
  }

  /// 清除指定会话的角标（进入聊天页时乐观清零）
  ///
  /// [isMuted] 为 true 时该会话本来未计入 [totalUnreadCount]，因此不扣减总未读数。
  void clearConversationBadge(String chatId, {bool isMuted = false}) {
    final current = state.conversationBadges[chatId];
    if (current == null || current == 0) return;

    final nextBadges = Map<String, int>.from(state.conversationBadges)
      ..remove(chatId);

    final nextTotal =
        isMuted
            ? state.totalUnreadCount
            : (state.totalUnreadCount - current).clamp(
                0,
                state.totalUnreadCount,
              );

    final next = state.copyWith(
      totalUnreadCount: nextTotal,
      conversationBadges: nextBadges,
      lastUpdateTime: DateTime.now().millisecondsSinceEpoch,
    );

    if (next == state) return;
    state = next;
    _throttledPersist();
  }

  /// 获取指定菜单角标
  int getMenuBadge(String menuId) {
    return state.menuBadges[menuId] ?? 0;
  }

  // ====== 内部实现 ======

  void _applySnapshot(
    Map<String, dynamic> data, {
    required bool authoritative,
  }) {
    final unread = (data['unreadCount'] as num?)?.toInt() ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;

    // 解析会话角标（兼容 HTTP chatId 和 WebSocket conversationId）
    final convBadges = <String, int>{};
    final rawConv = data['conversationBadges'];
    if (rawConv is List) {
      for (final item in rawConv) {
        if (item is! Map) continue;
        final chatId =
            (item['chatId'] ?? item['conversationId'])?.toString().trim() ?? '';
        if (chatId.isEmpty || chatId == '0') continue;
        final count = (item['unreadCount'] as num?)?.toInt() ?? 0;
        if (count > 0) {
          convBadges[chatId] = count;
        }
      }
    }

    // 解析菜单角标
    final menus = <String, int>{};
    final rawMenus = data['menuBadges'];
    if (rawMenus is List) {
      for (final item in rawMenus) {
        if (item is! Map) continue;
        final menuId = item['menuId']?.toString().trim() ?? '';
        if (menuId.isEmpty) continue;
        final count = (item['badgeCount'] as num?)?.toInt() ?? 0;
        if (count > 0) {
          menus[menuId] = count;
        }
      }
    }

    final trimmedConv = _trimConversationBadges(convBadges);
    final next = state.copyWith(
      totalUnreadCount: unread < 0 ? 0 : unread,
      conversationBadges: trimmedConv,
      menuBadges: menus,
      lastUpdateTime: now,
      hasServerSnapshot: authoritative || state.hasServerSnapshot,
    );

    if (next == state) {
      return;
    }

    state = next;
    _throttledPersist();
  }

  Map<String, int> _trimConversationBadges(Map<String, int> badges) {
    if (badges.length <= _maxConversationBadges) {
      return badges;
    }
    final entries = badges.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final toRemove = badges.length - _maxConversationBadges;
    final copy = Map<String, int>.from(badges);
    for (var i = 0; i < toRemove; i++) {
      copy.remove(entries[i].key);
    }
    return copy;
  }

  // ====== 节流持久化（按 tenantId:userId 隔离） ======

  void _throttledPersist() {
    if (_scopeKey == 'anonymous') return;
    _hasPendingSave = true;
    if (_saveThrottleTimer != null) return;
    unawaited(_doPersist());
    _saveThrottleTimer = Timer(const Duration(milliseconds: _saveThrottleMs), () {
      _saveThrottleTimer = null;
      if (_hasPendingSave && mounted) {
        unawaited(_doPersist());
      }
    });
  }

  Future<void> _doPersist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      await prefs.setString(_storageKey, jsonEncode(state.toJson()));
      _hasPendingSave = false;
    } catch (e, st) {
      debugPrint('BadgeService._doPersist failed: $e\n$st');
    }
  }

  Future<void> _clearPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
      // 同时清理历史遗留的未隔离全局 Key
      await prefs.remove(StorageKeyRegistry.imBadgeSnapshot);
    } catch (e, st) {
      debugPrint('BadgeService._clearPersisted failed: $e\n$st');
    }
  }

  Future<void> _loadPersisted() async {
    final loadSeq = _syncSeq;
    try {
      final prefs = await SharedPreferences.getInstance();
      // 若期间已收到服务端快照或已被 dispose，禁止用旧本地缓存回滚
      if (!mounted || loadSeq != _syncSeq) return;
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final version = json['version'] as String? ?? '';
        if (version != BadgeState._dataVersion) {
          await prefs.remove(_storageKey);
          return;
        }
        final persisted = BadgeState.fromJson(json);
        final now = DateTime.now().millisecondsSinceEpoch;
        if (persisted.lastUpdateTime > 0 &&
            (now - persisted.lastUpdateTime) > _dataExpiryMs) {
          return;
        }
        if (!mounted || loadSeq != _syncSeq) return;
        state = persisted;
      }
    } catch (e, st) {
      debugPrint('BadgeService._loadPersisted failed: $e\n$st');
    }
  }
}

// ============================================================
// Riverpod Providers（四大 Tab 统一派生真源）
// ============================================================

/// 全局角标状态 Provider（按 tenantId + userId 自动隔离生命周期）
final badgeServiceProvider = StateNotifierProvider<BadgeService, BadgeState>((
  ref,
) {
  final scopeKey = ref.watch(
    authSessionProvider.select(
      (s) => s.isAuthenticated ? '${s.tenantId}_${s.userId}' : 'anonymous',
    ),
  );
  return BadgeService(scopeKey: scopeKey);
});

/// 计算后的消息 Tab 数字角标（严格排除免打扰会话与当前正在查看的非免打扰会话）
final effectiveMessagesTabBadgeProvider = Provider<int>((ref) {
  final badgeState = ref.watch(badgeServiceProvider);
  final activeState = ref.watch(activeConversationServiceProvider);
  final conversations = ref.watch(
    conversationListControllerProvider.select((s) => s.conversations),
  );

  // 1. 构建当前会话列表的免打扰索引
  final mutedByChatId = <String, bool>{
    for (final c in conversations) c.chatId: c.isMuted,
  };

  // 2. 以服务端总未读数为基准；仅当正在查看的会话属于“非免打扰”会话时才扣除，
  //    避免查看免打扰会话时误扣其他正常会话的未读数。
  var totalUnread = badgeState.totalUnreadCount;
  if (activeState.isViewing && activeState.currentChatId != null) {
    final activeChatId = activeState.currentChatId!;
    final isActiveMuted = mutedByChatId[activeChatId] ?? false;
    if (!isActiveMuted) {
      final activeChatUnread = badgeState.conversationBadges[activeChatId] ?? 0;
      totalUnread = (totalUnread - activeChatUnread).clamp(0, totalUnread);
    }
  }

  return totalUnread;
});

/// 消息 Tab 展示模型（对齐微信/企微标准：纯免打扰未读静默不显示角标）
final effectiveMessagesTabBadgeDisplayProvider = Provider<TabBadgeDisplay>((
  ref,
) {
  final count = ref.watch(effectiveMessagesTabBadgeProvider);
  return TabBadgeDisplay.count(count);
});

/// 通讯录 Tab 展示模型（入群待审批强数字）
final effectiveContactsTabBadgeDisplayProvider = Provider<TabBadgeDisplay>((
  ref,
) {
  final count = ref.watch(
    badgeServiceProvider.select((state) => state.contactsTabBadge),
  );
  return TabBadgeDisplay.count(count);
});

/// 工作台 Tab 展示模型（待我审批显数字；无待审批但有未读公告/站内信降级显红点）
final effectiveWorkbenchTabBadgeDisplayProvider = Provider<TabBadgeDisplay>((
  ref,
) {
  return ref.watch(
    badgeServiceProvider.select((state) => state.workbenchTabDisplay),
  );
});

/// “我” Tab 展示模型（存在版本更新时透传弱提醒红点）
final effectiveProfileTabBadgeDisplayProvider = Provider<TabBadgeDisplay>((
  ref,
) {
  final hasUpdate = ref.watch(
    updateControllerProvider.select((async) => async.valueOrNull?.hasUpdate == true),
  );
  final serverVersionFlag = ref.watch(
    badgeServiceProvider.select(
      (state) => state.menuBadges[BadgeMenuIds.settingsVersionUpdate] ?? 0,
    ),
  );
  if (hasUpdate || serverVersionFlag > 0) {
    return const TabBadgeDisplay.dot();
  }
  return const TabBadgeDisplay.none();
});
