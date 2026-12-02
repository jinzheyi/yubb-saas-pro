import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';

enum AppToastType { info, success, error }

/// 全局统一轻提示（Toast），修复无 Material 祖先导致的黄色双下划线问题，
/// 并支持防重叠替换与淡入微缩放动画。
abstract final class AppToast {
  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context, {
    required String message,
    AppToastType type = AppToastType.info,
    Duration duration = const Duration(milliseconds: 2200),
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }

    _dismissTimer?.cancel();
    _dismissTimer = null;
    try {
      _activeEntry?.remove();
    } catch (_) {}
    _activeEntry = null;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _AppToastView(
        message: trimmed,
        type: type,
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);

    _dismissTimer = Timer(duration, () {
      if (_activeEntry == entry) {
        try {
          entry.remove();
        } catch (_) {}
        _activeEntry = null;
      }
      _dismissTimer = null;
    });
  }

  static void success(BuildContext context, String message) {
    show(context, message: message, type: AppToastType.success);
  }

  static void error(BuildContext context, String message) {
    show(context, message: message, type: AppToastType.error);
  }

  static void info(BuildContext context, String message) {
    show(context, message: message, type: AppToastType.info);
  }
}

class _AppToastView extends StatelessWidget {
  const _AppToastView({
    required this.message,
    required this.type,
  });

  final String message;
  final AppToastType type;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xEB30343B) : const Color(0xEB22252A);

    return Positioned.fill(
      child: IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.scale(
                    scale: 0.92 + 0.08 * value,
                    child: child,
                  ),
                );
              },
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: (mediaQuery.size.width - 72).clamp(160.0, 320.0),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (type == AppToastType.success) ...[
                      const AppIcon(
                        AppIconKind.checkCircle,
                        size: 18,
                        color: Color(0xFF07C160),
                      ),
                      const SizedBox(width: 8),
                    ] else if (type == AppToastType.error) ...[
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: Color(0xFFFF6B6B),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          height: 1.35,
                          decoration: TextDecoration.none,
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
