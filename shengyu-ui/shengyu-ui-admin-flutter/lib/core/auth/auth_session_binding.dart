import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/router/app_router.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_refresh_service.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/auth/session_cleanup_service.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_event.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_event_types.dart';
import 'package:shengyu_ui_admin_im/core/widgets/kicked_dialog.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/providers/livekit_call_session_coordinator.dart';

bool _kickedDialogShowing = false;
Map<String, Object?>? _pendingKickedPayload;
_KickedResumeObserver? _kickedResumeObserver;

class _KickedResumeObserver with WidgetsBindingObserver {
  _KickedResumeObserver(this.ref);
  final Ref ref;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingKickedPayload != null) {
      final payload = _pendingKickedPayload!;
      _pendingKickedPayload = null;
      _detachObserver();
      _showGlobalKickedDialog(ref, payload);
    }
  }

  void _detachObserver() {
    WidgetsBinding.instance.removeObserver(this);
    if (_kickedResumeObserver == this) {
      _kickedResumeObserver = null;
    }
  }
}

final authSessionBindingProvider = Provider<void>((ref) {
  ref.watch(sessionCleanupServiceProvider);
  final StreamSubscription<ImSocketEvent> subscription = ref
      .read(socketMessageDispatcherProvider)
      .stream
      .listen((event) => _handleSessionEvent(ref, event));
  ref.onDispose(() {
    subscription.cancel();
    _kickedResumeObserver?._detachObserver();
    _pendingKickedPayload = null;
    _kickedDialogShowing = false;
  });
});

void _handleSessionEvent(Ref ref, ImSocketEvent event) {
  switch (event.type) {
    case SocketEventTypes.sessionInvalidated:
    case SocketEventTypes.sessionLoggedOut:
    case SocketEventTypes.sessionRevoked:
    case SocketEventTypes.sessionReauthRequired:
      unawaited(
        ref
            .read(liveKitCallSessionCoordinatorProvider)
            .forceEndOnSessionTerminated(),
      );
      unawaited(ref.read(imSocketClientProvider).disconnect());
      unawaited(_clearSessionOnce(ref));
      break;
    case SocketEventTypes.sessionKicked:
      // 无论当前处于全屏通话、应用内小窗还是桌面 PiP，立即强制结束通话、断开长连并清空本地令牌，
      // 防止弹窗期间后台定时器/请求继续携带已吊销 Token 触发 401 循环。
      unawaited(
        ref
            .read(liveKitCallSessionCoordinatorProvider)
            .forceEndOnSessionTerminated(),
      );
      unawaited(ref.read(imSocketClientProvider).disconnect());
      unawaited(_clearSessionOnce(ref));
      _showGlobalKickedDialog(ref, event.payload);
      break;
    case SocketEventTypes.tokenRenewSuggested:
      unawaited(_refreshSession(ref));
      break;
    default:
      break;
  }
}

void _showGlobalKickedDialog(Ref ref, Map<String, Object?> payload) {
  if (_kickedDialogShowing) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_kickedDialogShowing) return;
    final router = ref.read(appRouterProvider);
    final navContext = router.routerDelegate.navigatorKey.currentContext;
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    // 若当前处于后台（例如刚从桌面 PiP 自动退至后台），先暂存待弹窗，等用户回到前台立即弹出
    if (navContext == null ||
        !navContext.mounted ||
        lifecycleState == AppLifecycleState.paused ||
        lifecycleState == AppLifecycleState.hidden) {
      _pendingKickedPayload = payload;
      _kickedResumeObserver ??= _KickedResumeObserver(ref);
      WidgetsBinding.instance.addObserver(_kickedResumeObserver!);
      return;
    }
    _kickedDialogShowing = true;
    showDialog<void>(
      context: navContext,
      barrierDismissible: false,
      builder: (_) => KickedDialog(
        message: payload['message'] as String? ?? '你的账号已被迫下线',
        byDevice: payload['byDevice'] as String?,
        kickedAt: payload['kickedAt'] as int?,
      ),
    ).whenComplete(() {
      _kickedDialogShowing = false;
    });
  });
}

Future<void> _clearSessionOnce(Ref ref) async {
  final wasAuthenticated = ref.read(authSessionProvider).isAuthenticated;
  await ref.read(authSessionProvider.notifier).clearSession();
  if (!wasAuthenticated) {
    ref.read(sessionCleanupServiceProvider).forceClearAllUserScopes();
  }
}

Future<void> _refreshSession(Ref ref) async {
  try {
    await ref
        .read(refreshTokenCoordinatorProvider)
        .refresh(
          () => ref.read(authRefreshServiceProvider).refreshCurrentSession(),
        );
  } catch (_) {
    await ref
        .read(liveKitCallSessionCoordinatorProvider)
        .forceEndOnSessionTerminated();
    await ref.read(imSocketClientProvider).disconnect();
    await _clearSessionOnce(ref);
  }
}
