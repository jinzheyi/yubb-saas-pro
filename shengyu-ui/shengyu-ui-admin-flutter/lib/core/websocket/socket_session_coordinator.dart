import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_state.dart';

final socketSessionCoordinatorProvider = Provider<SocketSessionCoordinator>((
  ref,
) {
  final coordinator = SocketSessionCoordinator(
    ref.read(imSocketClientProvider),
  );
  ref.listen<AuthSession>(
    authSessionProvider,
    coordinator.onSessionChanged,
    fireImmediately: true,
  );
  return coordinator;
});

class SocketSessionCoordinator {
  SocketSessionCoordinator(this._socketClient);

  final ImSocketClient _socketClient;
  Future<void> _serial = Future<void>.value();
  int _chainLength = 0;
  AuthSession _currentSession = AuthSession.anonymous();

  void onSessionChanged(AuthSession? previous, AuthSession next) {
    _currentSession = next;
    _enqueue(() => _syncSession(previous, next));
  }

  Future<void> waitForIdle() => _serial;

  /// 入队任务，限制链长度 + 异常隔离（防止无限增长和异常传播）
  Future<void> _enqueue(Future<void> Function() task) async {
    _serial = _serial
        .then((_) async {
          try {
            await task();
          } catch (e, st) {
            debugPrint('[SocketSessionCoordinator] task error: $e\n$st');
          }
        })
        .catchError((Object e) {
          debugPrint('[SocketSessionCoordinator] catchError: $e');
        });

    // 链长度限制：超过 100 个任务后等待并重置
    if (_chainLength++ > 100) {
      await _serial;
      _serial = Future.value();
      _chainLength = 0;
    }
  }

  Future<void> _syncSession(AuthSession? previous, AuthSession next) async {
    final previousSession = previous ?? AuthSession.anonymous();

    if (!next.isAuthenticated) {
      if (previousSession.isAuthenticated ||
          _socketClient.state != ImSocketConnectionState.disconnected) {
        await _socketClient.disconnect();
      }
      return;
    }

    if (!previousSession.isAuthenticated) {
      await _socketClient.connect();
      await _socketClient.auth(next);
      return;
    }

    if (previousSession.tenantId != next.tenantId ||
        previousSession.userId != next.userId) {
      await _socketClient.reconnect(force: true, sessionOverride: next);
      return;
    }

    if (previousSession.accessToken != next.accessToken) {
      if (_socketClient.state == ImSocketConnectionState.connected) {
        await _socketClient.reauth(next);
      } else {
        await _socketClient.reconnect(force: true, sessionOverride: next);
      }
      return;
    }

    if (_socketClient.state == ImSocketConnectionState.disconnected ||
        _socketClient.state == ImSocketConnectionState.invalidated) {
      await _socketClient.reconnect(force: true, sessionOverride: next);
    }
  }

  bool _isStale = false;

  /// 通知 App 进入后台
  void notifyAppBackgrounded() {
    debugPrint(
      '[SocketSessionCoordinator] app backgrounded, pausing heartbeat & marking stale',
    );
    _socketClient.pauseHeartbeat();
    _isStale = true;
  }

  /// 强制重连
  void forceReconnect() {
    debugPrint('[SocketSessionCoordinator] force reconnect');
    _enqueue(_forceReconnectInternal);
  }

  /// 检查连接是否 stale 并决定是否重连
  void checkAndReconnectIfStale() {
    debugPrint('[SocketSessionCoordinator] checking connection staleness');
    if (_isStale ||
        _socketClient.state != ImSocketConnectionState.connected) {
      _isStale = false;
      forceReconnect();
    } else {
      debugPrint(
        '[SocketSessionCoordinator] connection is fresh, resuming heartbeat probe',
      );
      _socketClient.resumeHeartbeat();
    }
  }

  Future<void> _forceReconnectInternal() async {
    try {
      _isStale = false;
      final session = _currentSession;
      if (!session.isAuthenticated) {
        if (_socketClient.state != ImSocketConnectionState.disconnected) {
          await _socketClient.disconnect();
        }
        return;
      }
      // 无缝强制重连：不经过 disconnect()（避免触发 _manualDisconnect 及底部/顶部红条闪烁），
      // 若本次重连遇瞬时抖动失败，ImSocketClient 会自动按指数退避继续重试。
      await _socketClient.reconnect(force: true, sessionOverride: session);
      debugPrint(
        '[SocketSessionCoordinator] authenticated reconnect completed',
      );
    } catch (e, st) {
      debugPrint('[SocketSessionCoordinator] force reconnect error: $e\n$st');
    }
  }
}
