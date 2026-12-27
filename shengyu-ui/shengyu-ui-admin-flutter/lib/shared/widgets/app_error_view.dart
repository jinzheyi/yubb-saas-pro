import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/l10n/app_strings.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error.dart';

class AppErrorView extends ConsumerWidget {
  const AppErrorView({super.key, this.error, this.onRetry});

  final AppError? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 38,
              color: ThemeColors.emptyText(context).withValues(alpha: 0.7),
            ),
            const SizedBox(height: 10),
            Text(
              error?.message ?? strings.unknownError,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: ThemeColors.textSecondary(context),
                height: 1.4,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onRetry,
                child: Text(strings.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
