import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_remote_data_source.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/auth/session_cleanup_service.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error_mapper.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/providers/conversation_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/notification/presentation/providers/global_im_notification_binding.dart';
import 'package:shengyu_ui_admin_im/features/login/application/usecases/login_use_case.dart';
import 'package:shengyu_ui_admin_im/features/login/presentation/states/login_page_state.dart';

class LoginController extends StateNotifier<LoginPageState> {
  LoginController(this._loginUseCase, this._authSessionController, this._ref)
    : super(const LoginPageState());

  final LoginUseCase _loginUseCase;
  final AuthSessionController _authSessionController;
  final Ref _ref;
  Timer? _smsTimer;

  void switchLoginMode(bool isPhoneLogin) {
    if (state.isPhoneLogin == isPhoneLogin) return;
    state = state.copyWith(isPhoneLogin: isPhoneLogin, error: null);
  }

  Future<void> loadLoginConfig() async {
    try {
      final config = await _ref.read(authRemoteDataSourceProvider).getLoginConfig();
      final enableSms = config['enableSmsLogin'] == true;
      final primaryMode = (config['primaryLoginMode'] ?? 'email').toString();
      state = state.copyWith(
        enableSmsLogin: enableSms,
        isPhoneLogin: enableSms && primaryMode == 'mobile',
        error: state.error,
      );
    } catch (_) {
      // 获取失败保持默认邮箱为主策略
    }
  }

  void updateUsername(String value) {
    state = state.copyWith(username: value, error: null);
  }

  void updatePassword(String value) {
    state = state.copyWith(password: value, error: null);
  }

  void updateMobile(String value) {
    state = state.copyWith(mobile: value, error: null);
  }

  void updateSmsCode(String value) {
    state = state.copyWith(smsCode: value, error: null);
  }

  Future<bool> sendSmsCode() async {
    final mobile = state.mobile.trim();
    if (mobile.isEmpty || state.isSendingSms || state.smsCountdown > 0) {
      return false;
    }
    state = state.copyWith(isSendingSms: true, error: null);
    try {
      await _loginUseCase.sendSmsCode(mobile: mobile);
      _startSmsCountdown();
      state = state.copyWith(isSendingSms: false, error: null);
      return true;
    } catch (error, stackTrace) {
      state = state.copyWith(
        isSendingSms: false,
        error: AppErrorMapper.map(error, stackTrace),
      );
      return false;
    }
  }

  void _startSmsCountdown() {
    _smsTimer?.cancel();
    state = state.copyWith(smsCountdown: 60);
    _smsTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = state.smsCountdown - 1;
      if (next <= 0) {
        timer.cancel();
        state = state.copyWith(smsCountdown: 0);
      } else {
        state = state.copyWith(smsCountdown: next);
      }
    });
  }

  Future<void> submit({required String locale}) async {
    if (!state.canSubmit) {
      return;
    }

    state = state.copyWith(status: LoginPageStatus.submitting, error: null);
    try {
      final currentSession = _ref.read(authSessionProvider);
      final wasAuthenticated = currentSession.isAuthenticated;

      if (wasAuthenticated) {
        unawaited(_ref.read(imSocketClientProvider).disconnect());
        _ref.read(sessionCleanupServiceProvider).forceClearAllUserScopes();
      }

      final session = state.isPhoneLogin
          ? await _loginUseCase.loginBySms(
              mobile: state.mobile.trim(),
              code: state.smsCode.trim(),
              locale: locale,
            )
          : await _loginUseCase(
              username: state.username.trim(),
              password: state.password,
              locale: locale,
            );
      await _authSessionController.saveSession(session);
      debugPrint('[Fcm] login completed; scheduling device registration');
      unawaited(
        _ref
            .read(pushDeviceRegistrationServiceProvider)
            .registerCurrentDevice(),
      );
      // Ask only after a successful, user-initiated login; a denial must not
      // affect authentication or conversation recovery.
      unawaited(
        _ref
            .read(imLocalNotificationServiceProvider)
            .requestPermissionIfNeeded(),
      );
      // 登录成功后先恢复该用户的本地会话快照，再路由到会话页。这样后续登录
      // 直接呈现上次看到的会话，网络同步和 Socket 建连在后台完成。
      await _ref.read(conversationListControllerProvider.notifier).warmStart();
      state = state.copyWith(status: LoginPageStatus.idle, error: null);
    } catch (error, stackTrace) {
      state = state.copyWith(
        status: LoginPageStatus.failed,
        error: AppErrorMapper.map(error, stackTrace),
      );
    }
  }

  @override
  void dispose() {
    _smsTimer?.cancel();
    super.dispose();
  }
}
