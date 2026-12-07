import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/router/app_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/call_launch_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/core/platform/device_info_service.dart';
import 'package:shengyu_ui_admin_im/features/im/call/infrastructure/call_audio_cue_service.dart';
import 'package:shengyu_ui_admin_im/features/im/call/infrastructure/call_screen_awake_service.dart';
import 'package:shengyu_ui_admin_im/features/im/call/infrastructure/native_call_ui_gateway.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/controllers/livekit_call_controller.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/providers/livekit_call_providers.dart';

final liveKitCallSessionCoordinatorProvider =
    ChangeNotifierProvider<LiveKitCallSessionCoordinator>((ref) {
      return LiveKitCallSessionCoordinator(ref);
    });

/// 全局通话会话协调器
///
/// 职责：
/// 1. 接管 [LiveKitCallController] 生命周期，使其在切为应用内小窗（关闭全屏页）后仍持续保持媒体与信令连接；
/// 2. 协调应用内可拖拽小窗（[isMinimized]）与系统桌面画中画（[isInPipMode]）；
/// 3. 监听系统外部来电（蜂窝电话接入），自动静音 LiveKit 麦克风并在结束后恢复；
/// 4. 当远端挂断/超时触发终态时，无论当前是全屏还是小窗，均自动完成响铃停止、挂断音播报与资源释放。
class LiveKitCallSessionCoordinator extends ChangeNotifier {
  LiveKitCallSessionCoordinator(this._ref) {
    _pipChannel.setMethodCallHandler(_handlePipMethodCall);
    _phoneStateChannel.setMethodCallHandler(_handlePhoneStateMethodCall);
  }

  static const MethodChannel _pipChannel = MethodChannel('com.shengyu.im/call_pip');
  static const MethodChannel _phoneStateChannel =
      MethodChannel('com.shengyu.im/call_phone_state');

  final Ref _ref;

  LiveKitCallController? _controller;
  CallLaunchArgs? _args;
  Object? _callActivityLease;
  Object? _screenAwakeLease;

  bool _isMinimized = false;
  bool _isInPipMode = false;
  bool _externalPhoneCallActive = false;
  bool _wasMicEnabledBeforePhoneCall = false;

  bool _accepted = false;
  bool _accepting = false;
  bool _closing = false;
  bool _ringtoneStarted = false;
  bool _endCueStarted = false;
  bool _wasReconnecting = false;
  bool _showRecoveredBanner = false;
  bool _disposed = false;
  bool _restoringRoute = false;

  final Set<String> _operations = <String>{};
  Timer? _operationMessageTimer;
  Timer? _recoveredBannerTimer;

  LiveKitCallController? get controller => _controller;
  CallLaunchArgs? get args => _args;
  bool get hasActiveCall => _controller != null && _args != null;
  bool get isMinimized => _isMinimized;
  bool get isInPipMode => _isInPipMode;
  bool get externalPhoneCallActive => _externalPhoneCallActive;
  bool get accepted => _accepted;
  bool get accepting => _accepting;
  bool get closing => _closing;
  bool get showRecoveredBanner => _showRecoveredBanner;
  Set<String> get operations => _operations;

  CallAudioCueService get _audioCues => _ref.read(callAudioCueServiceProvider);
  LiveKitCallActivityRegistry get _callActivity =>
      _ref.read(liveKitCallActivityProvider);
  CallScreenAwakeService get _screenAwake =>
      _ref.read(callScreenAwakeServiceProvider);
  NativeCallUiGateway get _nativeCallUi =>
      _ref.read(nativeCallUiGatewayProvider);

  Future<dynamic> _handlePipMethodCall(MethodCall call) async {
    if (call.method == 'onPipModeChanged') {
      final inPip = call.arguments as bool? ?? false;
      if (_isInPipMode != inPip) {
        _isInPipMode = inPip;
        notifyListeners();
      }
    }
    return null;
  }

  Future<dynamic> _handlePhoneStateMethodCall(MethodCall call) async {
    if (call.method != 'onExternalPhoneCallStateChanged') return null;
    final state = call.arguments?.toString() ?? 'idle';
    final controller = _controller;
    if (controller == null || _closing) return null;

    if (state == 'ringing' || state == 'offhook') {
      if (!_externalPhoneCallActive) {
        _externalPhoneCallActive = true;
        _wasMicEnabledBeforePhoneCall = controller.microphoneEnabled;
        if (controller.microphoneEnabled) {
          unawaited(
            controller.toggleMicrophone().catchError((Object e) {
              debugPrint('[CallSessionCoordinator] 外部来电自动静音失败: $e');
            }),
          );
        }
        notifyListeners();
      }
    } else if (state == 'idle') {
      if (_externalPhoneCallActive) {
        _externalPhoneCallActive = false;
        if (_wasMicEnabledBeforePhoneCall && !controller.microphoneEnabled) {
          unawaited(
            controller.toggleMicrophone().catchError((Object e) {
              debugPrint('[CallSessionCoordinator] 外部通话结束恢复麦克风失败: $e');
            }),
          );
        }
        notifyListeners();
      }
    }
    return null;
  }

  /// 创建新通话或从悬浮小窗无损恢复已有通话控制器
  LiveKitCallController attachOrStart(
    CallLaunchArgs launchArgs, {
    void Function(CallLaunchFailure failure)? onLaunchFailure,
  }) {
    final existing = _controller;
    final existingArgs = _args;
    if (existing != null &&
        existingArgs != null &&
        !_closing &&
        (existingArgs.callSessionId == launchArgs.callSessionId ||
            launchArgs.callSessionId.isEmpty && existing.callId.isNotEmpty)) {
      _isMinimized = false;
      notifyListeners();
      return existing;
    }

    _cleanupImmediateSync();

    _args = launchArgs;
    _isMinimized = false;
    _accepted = false;
    _accepting = false;
    _closing = false;
    _ringtoneStarted = false;
    _endCueStarted = false;
    _wasReconnecting = false;
    _showRecoveredBanner = false;
    _externalPhoneCallActive = false;
    _operations.clear();

    _callActivityLease = _callActivity.acquire(launchArgs.callSessionId);
    _screenAwakeLease = _screenAwake.acquire();

    final ctrl = LiveKitCallController(
      dio: _ref.read(dioProvider),
      deviceInfoService: _ref.read(deviceInfoServiceProvider),
      callEvents: _ref.read(liveKitCallEventBusProvider).stream,
      args: launchArgs,
      localUserId: _ref.read(authSessionProvider).userId,
      onCallIdChanged: (callId) {
        final lease = _callActivityLease;
        if (lease != null) {
          _callActivity.update(lease, callId);
        }
        if (launchArgs.entryMode == CallEntryMode.outgoing) {
          startRingingOnce();
        }
      },
    )..addListener(_onControllerChanged);

    _controller = ctrl;
    unawaited(_syncNativePipState(active: true, isVideo: launchArgs.callType == CallType.video));

    if (launchArgs.entryMode == CallEntryMode.outgoing) {
      startRingingOnce();
      unawaited(_runInitial(ctrl, ctrl.startOutgoing(), onLaunchFailure));
    } else if (launchArgs.entryMode == CallEntryMode.restore) {
      unawaited(_runInitial(ctrl, ctrl.restore(), onLaunchFailure));
    } else if (launchArgs.acceptedFromNative) {
      _accepted = true;
      _accepting = true;
      unawaited(acceptIncoming());
    } else {
      startRingingOnce();
    }

    scheduleMicrotask(() {
      if (!_disposed) {
        notifyListeners();
      }
    });
    return ctrl;
  }

  Future<void> _runInitial(
    LiveKitCallController ctrl,
    Future<void> operation,
    void Function(CallLaunchFailure failure)? onLaunchFailure,
  ) async {
    try {
      await operation;
    } catch (error) {
      debugPrint('[CallSessionCoordinator] 建立通话失败: $error');
      if (ctrl.launchFailure == CallLaunchFailure.groupMemberBusy) {
        onLaunchFailure?.call(CallLaunchFailure.groupMemberBusy);
      }
    }
  }

  void _onControllerChanged() {
    final ctrl = _controller;
    if (ctrl == null || _disposed) return;

    final reconnecting = ctrl.reconnecting;
    if (_wasReconnecting && !reconnecting && ctrl.connected) {
      _showRecoveredBanner = true;
      _recoveredBannerTimer?.cancel();
      _recoveredBannerTimer = Timer(const Duration(milliseconds: 1500), () {
        if (!_disposed) {
          _showRecoveredBanner = false;
          notifyListeners();
        }
      });
    }
    _wasReconnecting = reconnecting;

    if (ctrl.operationMessage != null) {
      _operationMessageTimer?.cancel();
      _operationMessageTimer = Timer(const Duration(seconds: 2), () {
        if (!_disposed && _controller == ctrl) {
          ctrl.clearOperationMessage();
        }
      });
    }

    if (ctrl.answered) {
      unawaited(_audioCues.stopRinging());
    }

    // 若当前处于最小化小窗态，远端挂断/超时时由协调器直接收尾并关闭小窗
    if (ctrl.shouldClose && !_closing && _isMinimized) {
      unawaited(autoEndFromMinimized());
    }

    notifyListeners();
  }

  void startRingingOnce() {
    if (_ringtoneStarted || _endCueStarted) return;
    _ringtoneStarted = true;
    unawaited(_audioCues.startRinging());
  }

  void playEndCueOnce() {
    if (_endCueStarted) return;
    _endCueStarted = true;
    unawaited(_audioCues.playEndCue());
  }

  Future<void> acceptIncoming() async {
    final ctrl = _controller;
    if (ctrl == null || _operations.contains('accept') || _closing) return;
    await _audioCues.stopRinging();
    _operations.add('accept');
    _accepting = true;
    _accepted = true;
    notifyListeners();
    try {
      await ctrl.acceptIncoming();
    } catch (error) {
      debugPrint('[CallSessionCoordinator] 接听通话失败: $error');
    } finally {
      _operations.remove('accept');
      _accepting = false;
      notifyListeners();
    }
  }

  Future<void> runDeviceOperation(
    String key,
    Future<void> Function() operation,
  ) async {
    final ctrl = _controller;
    if (ctrl == null || _operations.contains(key) || _closing) return;
    _operations.add(key);
    notifyListeners();
    try {
      await operation();
    } catch (error) {
      ctrl.reportOperationFailure(error);
    } finally {
      _operations.remove(key);
      notifyListeners();
    }
  }

  /// 最小化为应用内悬浮小窗（保持通话存活，不销毁控制器）
  void minimizeToFloatingWindow() {
    if (_controller == null || _closing) return;
    _isMinimized = true;
    notifyListeners();
  }

  /// 点击应用内悬浮小窗恢复全屏通话页
  Future<void> restoreToFullScreen() async {
    final currentArgs = _args;
    if (_controller == null || currentArgs == null || _closing || _restoringRoute) {
      return;
    }
    _restoringRoute = true;
    _isMinimized = false;
    notifyListeners();
    try {
      final router = _ref.read(appRouterProvider);
      await router.pushNamed(RouteNames.call, extra: currentArgs);
    } finally {
      _restoringRoute = false;
    }
  }

  /// 主动请求进入 Android 系统桌面画中画（PiP）
  Future<bool> enterDesktopPip() async {
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) {
      return false;
    }
    try {
      final isVideo = _args?.callType == CallType.video;
      final entered = await _pipChannel.invokeMethod<bool>(
        'enterPictureInPicture',
        <String, Object>{'isVideo': isVideo},
      );
      return entered ?? false;
    } catch (e) {
      debugPrint('[CallSessionCoordinator] 进入桌面 PiP 失败: $e');
      return false;
    }
  }

  Future<void> autoEndFromMinimized() async {
    if (_closing) return;
    _closing = true;
    playEndCueOnce();
    notifyListeners();
    await _controller?.disposeCall();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _cleanupImmediateSync();
    notifyListeners();
  }

  /// 账号被踢下线、登出、会话失效或切换租户时强制终止当前通话并关闭小窗/PiP
  Future<void> forceEndOnSessionTerminated() async {
    if (_disposed) return;
    final ctrl = _controller;
    if (ctrl == null && !_closing) {
      unawaited(_syncNativePipState(active: false, isVideo: false));
      return;
    }
    if (_closing) return;
    _closing = true;
    notifyListeners();
    try {
      await _audioCues.stopRinging();
    } catch (_) {}
    if (ctrl != null) {
      try {
        await ctrl.disposeCall();
      } catch (_) {}
    }
    _cleanupImmediateSync();
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> finishAndClose(
    Future<void> Function(LiveKitCallController controller) operation, {
    Duration endOverlayDelay = const Duration(milliseconds: 500),
  }) async {
    final ctrl = _controller;
    if (ctrl == null || _closing) return;
    _closing = true;
    playEndCueOnce();
    notifyListeners();

    final serverFinalization = operation(ctrl);
    await ctrl.disposeCall();
    if (endOverlayDelay > Duration.zero) {
      await Future<void>.delayed(endOverlayDelay);
    }
    _cleanupImmediateSync();
    notifyListeners();

    unawaited(
      serverFinalization.catchError((Object error) {
        debugPrint('[CallSessionCoordinator] 服务端终结等待生命周期收敛: $error');
      }),
    );
  }

  void forceReleaseOnLaunchFailure() {
    _cleanupImmediateSync();
    notifyListeners();
  }

  void _cleanupImmediateSync() {
    _operationMessageTimer?.cancel();
    _recoveredBannerTimer?.cancel();
    _isMinimized = false;
    _externalPhoneCallActive = false;
    _wasMicEnabledBeforePhoneCall = false;
    _restoringRoute = false;
    _closing = false;

    final callLease = _callActivityLease;
    _callActivityLease = null;
    if (callLease != null) {
      try {
        _callActivity.release(callLease);
      } catch (_) {}
    }
    final awakeLease = _screenAwakeLease;
    _screenAwakeLease = null;
    if (awakeLease != null) {
      try {
        _screenAwake.release(awakeLease);
      } catch (_) {}
    }

    final ctrl = _controller;
    _controller = null;
    _args = null;
    if (ctrl != null) {
      ctrl.removeListener(_onControllerChanged);
      try {
        unawaited(_nativeCallUi.end(ctrl.callId));
      } catch (_) {}
      ctrl.dispose();
    }
    if (!_disposed) {
      try {
        unawaited(_audioCues.stopRinging());
      } catch (_) {}
      unawaited(_syncNativePipState(active: false, isVideo: false));
    }
  }

  Future<void> _syncNativePipState({
    required bool active,
    required bool isVideo,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    try {
      await _pipChannel.invokeMethod<void>(
        'setCallActive',
        <String, Object>{'active': active, 'isVideo': isVideo},
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _cleanupImmediateSync();
    super.dispose();
  }
}
