import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/l10n/app_strings.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_remote_data_source.dart';
import 'package:shengyu_ui_admin_im/core/network/api_exception.dart';
import 'package:shengyu_ui_admin_im/core/platform/device_info_service.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});
  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

enum _Mode { join, create }

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _tenant = TextEditingController();
  final _invite = TextEditingController();
  final _mobile = TextEditingController();
  _Mode _mode = _Mode.join;
  bool _busy = false;
  bool _sending = false;
  int _seconds = 0;
  Timer? _timer;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    for (final item in [_email, _code, _name, _tenant, _invite, _mobile]) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final joining = _mode == _Mode.join;
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(title: strings.registerTitle),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ThemeColors.surface(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: ThemeColors.divider(context).withValues(alpha: 0.85),
                  width: 0.8,
                ),
              ),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 36,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: ThemeColors.searchBarBg(context),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: ThemeColors.divider(context)
                              .withValues(alpha: 0.8),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          for (final option in [
                            (
                              _Mode.join,
                              Icons.group_add_outlined,
                              strings.joinOrgTab,
                            ),
                            (
                              _Mode.create,
                              Icons.add_business_outlined,
                              strings.createOrgTab,
                            ),
                          ])
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _busy
                                    ? null
                                    : () => setState(() {
                                          _mode = option.$1;
                                          _error = null;
                                        }),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: _mode == option.$1
                                        ? ThemeColors.surface(context)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  alignment: Alignment.center,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        option.$2,
                                        size: 16,
                                        color: _mode == option.$1
                                            ? ImBrandColors.primary
                                            : ThemeColors.textSecondary(
                                                context),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        option.$3,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: _mode == option.$1
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: _mode == option.$1
                                              ? ThemeColors.textPrimary(context)
                                              : ThemeColors.textSecondary(
                                                  context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: ThemeColors.noticeBg(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        joining ? strings.joinOrgHint : strings.createOrgHint,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ThemeColors.noticeText(context),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: strings.emailAccountLabel,
                      ),
                      validator: _emailValidator,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _code,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: InputDecoration(
                              labelText: strings.emailCodeLabel,
                              counterText: '',
                            ),
                            validator: (v) => (v ?? '').trim().length == 6
                                ? null
                                : strings.enterSixDigitEmailCodeError,
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: _sending || _seconds > 0
                                ? null
                                : _sendCode,
                            child: Text(
                              _seconds > 0
                                  ? strings.resendAfterSeconds(_seconds)
                                  : (_sending
                                      ? strings.sendingCode
                                      : strings.sendCodeAction),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (joining) ...[
                    TextFormField(
                      controller: _invite,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: strings.inviteCodeLabel,
                      ),
                      validator: (v) =>
                          _required(v, strings.enterInviteCodeError),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _name,
                      decoration: InputDecoration(
                        labelText: strings.nicknameOptionalLabel,
                      ),
                    ),
                  ] else ...[
                    TextFormField(
                      controller: _name,
                      decoration: InputDecoration(
                        labelText: strings.nicknameLabel,
                      ),
                      validator: (v) =>
                          _required(v, strings.enterNicknameError),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _tenant,
                      decoration: InputDecoration(
                        labelText: strings.orgNameLabel,
                      ),
                      validator: (v) =>
                          _required(v, strings.enterOrgNameError),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _mobile,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: strings.mobileOptionalLabel,
                      ),
                    ),
                  ],
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            fontSize: 13,
                            color: ThemeColors.errorText(context),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 44,
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(
                  _busy
                      ? strings.submittingAction
                      : joining
                      ? strings.verifyAndJoinOrgAction
                      : strings.verifyAndCreateOrgAction,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => context.goNamed(RouteNames.login),
              child: Text(strings.alreadyHaveAccountBackToLogin),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendCode() async {
    final message = _emailValidator(_email.text);
    if (message != null) return setState(() => _error = message);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(authRemoteDataSourceProvider)
          .sendRegisterEmailCode(email: _email.text.trim());
      _timer?.cancel();
      setState(() => _seconds = 60);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _seconds <= 1) {
          timer.cancel();
          if (mounted) setState(() => _seconds = 0);
        } else {
          setState(() => _seconds--);
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.read(appStringsProvider).emailCodeSentCheckInbox),
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ref.read(authRemoteDataSourceProvider);
      final deviceInfo = await ref.read(deviceInfoServiceProvider).getOrCreate();
      final result = _mode == _Mode.join
          ? await api.joinTenantByInvite(
              email: _email.text.trim(),
              emailCode: _code.text.trim(),
              inviteCode: _invite.text.trim(),
              nickname: _name.text.trim(),
            )
          : await api.registerTenant(
              username: _email.text.trim(),
              emailCode: _code.text.trim(),
              nickname: _name.text.trim(),
              tenantName: _tenant.text.trim(),
              mobile: _mobile.text.trim(),
              deviceType: deviceInfo.deviceType,
              deviceId: deviceInfo.deviceId,
              clientVersion: deviceInfo.clientVersion,
            );
      if (!mounted) return;
      final strings = ref.read(appStringsProvider);
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(strings.submitSuccessTitle),
          content: Text(
            result['message'] as String? ?? strings.registerSuccessDefaultMsg,
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(strings.goToLoginAction),
            ),
          ],
        ),
      );
      if (mounted) context.goNamed(RouteNames.login);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _message(Object e) => e is ApiException
      ? e.message
      : ref.read(appStringsProvider).operationFailedRetry;
  String? _emailValidator(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value?.trim() ?? '')
      ? null
      : ref.read(appStringsProvider).invalidEmailError;
  String? _required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;
}
