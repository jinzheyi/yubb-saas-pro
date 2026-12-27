import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/l10n/app_strings.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/app/theme/app_design_tokens.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_remote_data_source.dart';
import 'package:shengyu_ui_admin_im/core/network/api_exception.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';

enum _ResetMode { email, mobile }

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  _ResetMode _mode = _ResetMode.email;
  bool _sending = false;
  bool _submitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  int _countdown = 0;
  Timer? _timer;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _mobileController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_sending || _countdown > 0) return;
    final strings = ref.read(appStringsProvider);
    final api = ref.read(authRemoteDataSourceProvider);
    if (_mode == _ResetMode.email) {
      final email = _emailController.text.trim();
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        setState(() => _error = strings.invalidEmailError);
        return;
      }
      setState(() {
        _sending = true;
        _error = null;
      });
      try {
        await api.sendResetEmailCode(email: email);
        _startCountdown();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(strings.resetEmailCodeSent)),
          );
        }
      } catch (e) {
        if (mounted) setState(() => _error = _errorMessage(e));
      } finally {
        if (mounted) setState(() => _sending = false);
      }
    } else {
      final mobile = _mobileController.text.trim();
      if (mobile.length < 11) {
        setState(() => _error = strings.invalidMobileError);
        return;
      }
      setState(() {
        _sending = true;
        _error = null;
      });
      try {
        // SmsSceneEnum.MEMBER_RESET_PASSWORD / ADMIN_MEMBER_RESET_PASSWORD = 23
        await api.sendSmsCode(mobile: mobile, scene: 23);
        _startCountdown();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(strings.smsCodeSent)),
          );
        }
      } catch (e) {
        if (mounted) setState(() => _error = _errorMessage(e));
      } finally {
        if (mounted) setState(() => _sending = false);
      }
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _countdown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown <= 1) {
        timer.cancel();
        setState(() => _countdown = 0);
      } else {
        setState(() => _countdown--);
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authRemoteDataSourceProvider).resetPassword(
            email: _mode == _ResetMode.email
                ? _emailController.text.trim()
                : null,
            mobile: _mode == _ResetMode.mobile
                ? _mobileController.text.trim()
                : null,
            code: _codeController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      final strings = ref.read(appStringsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.resetPasswordSuccess)),
      );
      context.goNamed(RouteNames.login);
    } catch (e) {
      if (mounted) setState(() => _error = _errorMessage(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _errorMessage(Object e) => e is ApiException
      ? e.message
      : ref.read(appStringsProvider).operationFailedRetry;

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(title: strings.forgotPasswordTitle),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: ThemeColors.surface(context),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(
                          color: ThemeColors.divider(context)
                              .withValues(alpha: 0.85),
                          width: 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 36,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: ThemeColors.searchBarBg(context),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: ThemeColors.divider(context)
                                    .withValues(alpha: 0.8),
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              children: [
                                for (final opt in [
                                  (_ResetMode.email, strings.verifyByEmailTab),
                                  (
                                    _ResetMode.mobile,
                                    strings.verifyByMobileTab,
                                  ),
                                ])
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => setState(() {
                                        _mode = opt.$1;
                                        _error = null;
                                      }),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: _mode == opt.$1
                                              ? ThemeColors.surface(context)
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                              AppRadius.sm),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          opt.$2,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: _mode == opt.$1
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                            color: _mode == opt.$1
                                                ? ThemeColors.textPrimary(
                                                    context)
                                                : ThemeColors.textSecondary(
                                                    context),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_mode == _ResetMode.email)
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: strings.registeredEmailLabel,
                                prefixIcon: const Icon(
                                  Icons.email_outlined,
                                  size: 18,
                                ),
                              ),
                              validator: (v) => RegExp(
                                r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                              ).hasMatch(v?.trim() ?? '')
                                  ? null
                                  : strings.invalidEmailError,
                            )
                          else
                            TextFormField(
                              controller: _mobileController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: strings.boundMobileLabel,
                                prefixIcon: const Icon(
                                  Icons.phone_iphone_outlined,
                                  size: 18,
                                ),
                              ),
                              validator: (v) => (v?.trim().length ?? 0) >= 11
                                  ? null
                                  : strings.invalidMobileError,
                            ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _codeController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: strings.verificationCodeLabel,
                                    prefixIcon: const Icon(
                                      Icons.verified_outlined,
                                      size: 18,
                                    ),
                                  ),
                                  validator: (v) => (v ?? '').trim().isEmpty
                                      ? strings.enterVerificationCodeError
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 44,
                                child: OutlinedButton(
                                  onPressed: (_sending || _countdown > 0)
                                      ? null
                                      : _sendCode,
                                  child: Text(
                                    _countdown > 0
                                        ? '${_countdown}s'
                                        : (_sending
                                            ? strings.sendingCode
                                            : strings.getVerificationCode),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: strings.newPasswordRangeLabel,
                              prefixIcon:
                                  const Icon(Icons.lock_outline, size: 18),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 18,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                            validator: (v) {
                              final text = v ?? '';
                              if (text.length < 6 || text.length > 20) {
                                return strings.passwordRange6To20Error;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirmController,
                            obscureText: _obscureConfirm,
                            decoration: InputDecoration(
                              labelText: strings.confirmNewPasswordLabel,
                              prefixIcon:
                                  const Icon(Icons.lock_outline, size: 18),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 18,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                            validator: (v) => v != _passwordController.text
                                ? strings.passwordMismatchError
                                : null,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: ThemeColors.errorText(context),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 44,
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: Text(
                          _submitting
                              ? strings.submittingAction
                              : strings.resetPasswordButton,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
