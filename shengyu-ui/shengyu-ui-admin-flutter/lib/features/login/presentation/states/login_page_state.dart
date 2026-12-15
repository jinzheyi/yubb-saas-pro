import 'package:shengyu_ui_admin_im/core/error/app_error.dart';

enum LoginPageStatus { idle, submitting, failed }

class LoginPageState {
  const LoginPageState({
    this.status = LoginPageStatus.idle,
    this.isPhoneLogin = false,
    this.enableSmsLogin = false,
    this.username = '',
    this.password = '',
    this.mobile = '',
    this.smsCode = '',
    this.smsCountdown = 0,
    this.isSendingSms = false,
    this.error,
  });

  final LoginPageStatus status;
  final bool isPhoneLogin;
  final bool enableSmsLogin;
  final String username;
  final String password;
  final String mobile;
  final String smsCode;
  final int smsCountdown;
  final bool isSendingSms;
  final AppError? error;

  bool get canSubmit => isPhoneLogin
      ? mobile.trim().isNotEmpty && smsCode.trim().isNotEmpty
      : username.trim().isNotEmpty && password.isNotEmpty;

  LoginPageState copyWith({
    LoginPageStatus? status,
    bool? isPhoneLogin,
    bool? enableSmsLogin,
    String? username,
    String? password,
    String? mobile,
    String? smsCode,
    int? smsCountdown,
    bool? isSendingSms,
    AppError? error,
  }) {
    return LoginPageState(
      status: status ?? this.status,
      isPhoneLogin: isPhoneLogin ?? this.isPhoneLogin,
      enableSmsLogin: enableSmsLogin ?? this.enableSmsLogin,
      username: username ?? this.username,
      password: password ?? this.password,
      mobile: mobile ?? this.mobile,
      smsCode: smsCode ?? this.smsCode,
      smsCountdown: smsCountdown ?? this.smsCountdown,
      isSendingSms: isSendingSms ?? this.isSendingSms,
      error: error,
    );
  }
}
