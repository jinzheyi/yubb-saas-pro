import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/l10n/app_locale_controller.dart';
import 'package:shengyu_ui_admin_im/app/l10n/app_strings.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/app/theme/app_design_tokens.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/login/presentation/providers/login_providers.dart';
import 'package:shengyu_ui_admin_im/features/login/presentation/states/login_page_state.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_error_view.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _mobileController;
  late final TextEditingController _smsCodeController;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();
    _mobileController = TextEditingController();
    _smsCodeController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(loginControllerProvider.notifier).loadLoginConfig();
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _mobileController.dispose();
    _smsCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final locale = ref.watch(appLocaleProvider);
    final localeState = ref.watch(appLocaleControllerProvider);
    final state = ref.watch(loginControllerProvider);

    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () => _showLanguageSheet(context, ref),
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: ThemeColors.surface(context),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: ThemeColors.divider(context)
                              .withValues(alpha: 0.85),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.translate_rounded,
                            size: 15,
                            color: ThemeColors.textSecondary(context),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _languageLabel(strings, localeState.languageMode),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: ThemeColors.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 企业级扁平品牌头（对齐工作台与 Web SaaS 风格）
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: ImBrandColors.primary,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.lg),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  strings.appName.isNotEmpty
                                      ? strings.appName.substring(0, 1)
                                      : 'S',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.appName,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: ThemeColors.textPrimary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      strings.loginIntro,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color:
                                            ThemeColors.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: ThemeColors.surface(context),
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              border: Border.all(
                                color: ThemeColors.divider(context)
                                    .withValues(alpha: 0.85),
                                width: 0.8,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (state.enableSmsLogin) ...[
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
                                          Expanded(
                                            child: _LoginModeTab(
                                              label:
                                                  strings.usernamePasswordLogin,
                                              selected: !state.isPhoneLogin,
                                              onTap: () => ref
                                                  .read(loginControllerProvider
                                                      .notifier)
                                                  .switchLoginMode(false),
                                            ),
                                          ),
                                          Expanded(
                                            child: _LoginModeTab(
                                              label: strings.phoneLogin,
                                              selected: state.isPhoneLogin,
                                              onTap: () => ref
                                                  .read(loginControllerProvider
                                                      .notifier)
                                                  .switchLoginMode(true),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ] else ...[
                                    Text(
                                      strings.usernamePasswordLogin,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: ThemeColors.textPrimary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                  if (!state.isPhoneLogin) ...[
                                    TextField(
                                      controller: _usernameController,
                                      onChanged: ref
                                          .read(
                                            loginControllerProvider.notifier,
                                          )
                                          .updateUsername,
                                      decoration: InputDecoration(
                                        labelText: strings.usernameLabel,
                                        prefixIcon: Icon(
                                          Icons.person_outline_rounded,
                                          size: 18,
                                          color: ThemeColors.textSecondary(
                                              context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      onChanged: ref
                                          .read(
                                            loginControllerProvider.notifier,
                                          )
                                          .updatePassword,
                                      onSubmitted: (_) {
                                        if (state.canSubmit &&
                                            state.status !=
                                                LoginPageStatus.submitting) {
                                          ref
                                              .read(
                                                loginControllerProvider
                                                    .notifier,
                                              )
                                              .submit(locale: locale);
                                        }
                                      },
                                      decoration: InputDecoration(
                                        labelText: strings.passwordLabel,
                                        prefixIcon: Icon(
                                          Icons.lock_outline_rounded,
                                          size: 18,
                                          color: ThemeColors.textSecondary(
                                              context),
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 18,
                                            color: ThemeColors.textSecondary(
                                                context),
                                          ),
                                          onPressed: () => setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ] else ...[
                                    TextField(
                                      controller: _mobileController,
                                      keyboardType: TextInputType.phone,
                                      onChanged: ref
                                          .read(
                                            loginControllerProvider.notifier,
                                          )
                                          .updateMobile,
                                      decoration: InputDecoration(
                                        labelText: strings.phoneNumberLabel,
                                        prefixIcon: Icon(
                                          Icons.phone_iphone_outlined,
                                          size: 18,
                                          color: ThemeColors.textSecondary(
                                              context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _smsCodeController,
                                            keyboardType: TextInputType.number,
                                            onChanged: ref
                                                .read(
                                                  loginControllerProvider
                                                      .notifier,
                                                )
                                                .updateSmsCode,
                                            decoration: InputDecoration(
                                              labelText: strings.smsCodeLabel,
                                              prefixIcon: Icon(
                                                Icons.sms_outlined,
                                                size: 18,
                                                color:
                                                    ThemeColors.textSecondary(
                                                        context),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        SizedBox(
                                          height: 44,
                                          child: OutlinedButton(
                                            onPressed: (state.mobile
                                                        .trim()
                                                        .isEmpty ||
                                                    state.isSendingSms ||
                                                    state.smsCountdown > 0)
                                                ? null
                                                : () => ref
                                                    .read(
                                                        loginControllerProvider
                                                            .notifier)
                                                    .sendSmsCode(),
                                            child: Text(
                                              state.smsCountdown > 0
                                                  ? '${state.smsCountdown}s'
                                                  : (state.isSendingSms
                                                      ? strings.sendingCode
                                                      : strings
                                                          .getVerificationCode),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (state.error != null) ...[
                                    const SizedBox(height: 12),
                                    AppErrorView(
                                      error: state.error,
                                      onRetry: null,
                                    ),
                                  ],
                                  const SizedBox(height: 18),
                                  SizedBox(
                                    height: 44,
                                    child: FilledButton(
                                      onPressed:
                                          (!state.canSubmit ||
                                                  state.status ==
                                                      LoginPageStatus
                                                          .submitting)
                                              ? null
                                              : () async {
                                                  await ref
                                                      .read(
                                                        loginControllerProvider
                                                            .notifier,
                                                      )
                                                      .submit(locale: locale);
                                                },
                                      child: state.status ==
                                              LoginPageStatus.submitting
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(strings.loginAction),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 6,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () => context.pushNamed(
                                          RouteNames.forgotPassword,
                                        ),
                                        child: Text(
                                          strings.forgotPasswordAction,
                                        ),
                                      ),
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 6,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () => context.pushNamed(
                                          RouteNames.register,
                                        ),
                                        child: Text(
                                          strings.joinOrCreateOrgAction,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  strings.loginCopyright(strings.appName),
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemeColors.textSecondary(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLanguageSheet(BuildContext context, WidgetRef ref) {
    final strings = ref.read(appStringsProvider);
    final state = ref.read(appLocaleControllerProvider);
    final controller = ref.read(appLocaleControllerProvider.notifier);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(strings.languageSettingsTitle)),
              _LanguageOptionTile(
                title: strings.languageModeSystemTitle,
                description: strings.languageModeSystemDescription,
                selected: state.languageMode == AppLanguageMode.system,
                onTap: () async {
                  await controller.selectLanguageMode(AppLanguageMode.system);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              _LanguageOptionTile(
                title: strings.languageModeZhCnTitle,
                description: strings.languageModeZhCnDescription,
                selected: state.languageMode == AppLanguageMode.zhCn,
                onTap: () async {
                  await controller.selectLanguageMode(AppLanguageMode.zhCn);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              _LanguageOptionTile(
                title: strings.languageModeEnTitle,
                description: strings.languageModeEnDescription,
                selected: state.languageMode == AppLanguageMode.en,
                onTap: () async {
                  await controller.selectLanguageMode(AppLanguageMode.en);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              _LanguageOptionTile(
                title: strings.languageModeJaTitle,
                description: strings.languageModeJaDescription,
                selected: state.languageMode == AppLanguageMode.ja,
                onTap: () async {
                  await controller.selectLanguageMode(AppLanguageMode.ja);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              _LanguageOptionTile(
                title: strings.languageModeKoTitle,
                description: strings.languageModeKoDescription,
                selected: state.languageMode == AppLanguageMode.ko,
                onTap: () async {
                  await controller.selectLanguageMode(AppLanguageMode.ko);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _languageLabel(AppLocalizations strings, AppLanguageMode mode) {
    return switch (mode) {
      AppLanguageMode.system => strings.languageModeSystemTitle,
      AppLanguageMode.zhCn => strings.languageModeZhCnTitle,
      AppLanguageMode.en => strings.languageModeEnTitle,
      AppLanguageMode.ja => strings.languageModeJaTitle,
      AppLanguageMode.ko => strings.languageModeKoTitle,
    };
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(title),
      subtitle: Text(description),
      trailing: selected
          ? const AppIcon(
              AppIconKind.checkCircle,
              size: 20,
              color: Color(0xFF246BFD),
            )
          : null,
    );
  }
}

class _LoginModeTab extends StatelessWidget {
  const _LoginModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: selected ? ThemeColors.surface(context) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected
                ? ThemeColors.textPrimary(context)
                : ThemeColors.textSecondary(context),
          ),
        ),
      ),
    );
  }
}
