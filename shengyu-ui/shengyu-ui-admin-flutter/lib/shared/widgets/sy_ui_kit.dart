import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/app/theme/app_design_tokens.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error_mapper.dart';
import 'package:shengyu_ui_admin_im/core/network/api_exception.dart';

/// 圣钰全端统一语义色（严格对齐圣钰 Web SaaS 扁平设计规范 + WCAG AA 亮暗自适应）
abstract final class ImBrandColors {
  static const Color primary = Color(0xFF246BFD);
  static const Color success = Color(0xFF07C160);
  static const Color danger = Color(0xFFE5484D);
  static const Color warning = Color(0xFFF59E0B);

  static Color textColor(BuildContext context, Color base) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (base == primary) {
      return isDark ? const Color(0xFF6BA4FF) : const Color(0xFF1D5AE0);
    }
    if (base == success) {
      return isDark ? const Color(0xFF4ADE80) : const Color(0xFF047857);
    }
    if (base == danger) {
      return isDark ? const Color(0xFFFF7A7E) : const Color(0xFFC81E1E);
    }
    if (base == warning) {
      return isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    }
    return isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
  }
}

bool imIsAuthExpiredError(Object error) {
  if (error is ApiException && error.code == 401) return true;
  if (error is DioException) {
    if (error.response?.statusCode == 401) return true;
    final data = error.response?.data;
    if (data is Map) {
      final code = data['code'];
      if (code == 401 || code == '401') return true;
    }
    if (error.error is ApiException &&
        (error.error as ApiException).code == 401) {
      return true;
    }
  }
  return false;
}

String imFriendlyErrorMessage(Object error) {
  if (imIsAuthExpiredError(error)) {
    return '登录已过期，正在返回登录页';
  }
  return AppErrorMapper.map(error).message;
}

void showImSnackBar(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
}

/// 圣钰全端唯一统一搜索栏组件（同时支持“点击跳转态”与“内联输入态”）。
///
/// 覆盖：消息 / 通讯录 / 工作台 / 审批 / 公告 / 企业文件 / 组织架构 / 群聊列表等全量页面，
/// 保证高度（36dp）、圆角（8dp）、浅灰底 + 0.8px 极细描边、图标与字号 100% 一致。
class SySearchBar extends StatelessWidget {
  const SySearchBar({
    super.key,
    required this.hintText,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onTap,
    this.autofocus = false,
    this.readOnly = false,
    this.trailing,
  });

  /// 仅点击跳转搜索页模式（如工作台首页）
  const SySearchBar.trigger({
    super.key,
    required this.hintText,
    required this.onTap,
  })  : controller = null,
        focusNode = null,
        onChanged = null,
        onSubmitted = null,
        onClear = null,
        autofocus = false,
        readOnly = true,
        trailing = null;

  final String hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onTap;
  final bool autofocus;
  final bool readOnly;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final borderColor = ThemeColors.divider(context).withValues(alpha: 0.85);
    final bgColor = ThemeColors.searchBarBg(context);

    if (readOnly || controller == null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: borderColor, width: 0.8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 17,
                  color: ThemeColors.textSecondary(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hintText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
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

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      alignment: Alignment.center,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller!,
        builder: (context, value, _) {
          final hasText = value.text.isNotEmpty;
          return Row(
            children: [
              const SizedBox(width: 10),
              Icon(
                Icons.search_rounded,
                size: 17,
                color: ThemeColors.textSecondary(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: autofocus,
                  textInputAction: TextInputAction.search,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  onTap: onTap,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: ThemeColors.textPrimary(context),
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: TextStyle(
                      fontSize: 13.5,
                      color: ThemeColors.textSecondary(context),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              if (hasText)
                IconButton(
                  tooltip: '清除搜索',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: Icon(
                    Icons.cancel_rounded,
                    size: 16,
                    color: ThemeColors.textSecondary(context),
                  ),
                  onPressed: () {
                    controller!.clear();
                    onClear?.call();
                  },
                ),
              if (trailing != null) ...[
                trailing!,
                const SizedBox(width: 6),
              ] else if (!hasText)
                const SizedBox(width: 8),
            ],
          );
        },
      ),
    );
  }
}

/// 圣钰全端统一扁平复选框（替代厚重原生 Material Checkbox）
class SyCheckBox extends StatelessWidget {
  const SyCheckBox({
    super.key,
    required this.checked,
    this.disabled = false,
    this.onChanged,
    this.size = 20,
    this.circular = false,
  });

  final bool checked;
  final bool disabled;
  final ValueChanged<bool>? onChanged;
  final double size;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = disabled
        ? ImBrandColors.primary.withValues(alpha: 0.4)
        : ImBrandColors.primary;
    final borderColor = checked
        ? activeBg
        : (disabled
            ? ThemeColors.divider(context).withValues(alpha: 0.5)
            : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)));
    final radius = circular ? size / 2 : 5.5;

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: checked ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1.3),
      ),
      alignment: Alignment.center,
      child: checked
          ? Icon(
              Icons.check_rounded,
              size: size * 0.72,
              color: Colors.white,
            )
          : null,
    );

    if (onChanged == null || disabled) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged!(!checked),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: box,
      ),
    );
  }
}

/// 圣钰全端统一柔和淡色圆角方标（彻底替代刺眼实心霓虹方标）
class SyIconBadge extends StatelessWidget {
  const SyIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 34,
    this.iconSize = 18,
    this.radius = AppRadius.md,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// 圣钰全端统一二级/深级页顶栏
class ImSubPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ImSubPageAppBar({
    super.key,
    required this.title,
    this.actions,
    this.bottom,
    this.showBack = true,
    this.onBack,
    this.showBottomBorder = true,
  });

  final String title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool showBack;
  final VoidCallback? onBack;
  final bool showBottomBorder;

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final divider = ThemeColors.divider(context);
    return AppBar(
      backgroundColor: ThemeColors.surface(context),
      foregroundColor: ThemeColors.textPrimary(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leading: showBack
          ? IconButton(
              tooltip: '返回',
              icon: const Icon(Icons.chevron_left_rounded, size: 26),
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: ThemeColors.textPrimary(context),
        ),
      ),
      actions: actions,
      bottom: bottom ??
          (showBottomBorder
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(0.6),
                  child: Container(
                    height: 0.6,
                    color: divider.withValues(alpha: 0.8),
                  ),
                )
              : null),
    );
  }
}

/// 兼容旧名 `ImSearchField`，内部完全复用全端统一的 `SySearchBar`
class ImSearchField extends StatelessWidget {
  const ImSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return SySearchBar(
      controller: controller,
      hintText: hintText,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onClear: onClear,
      autofocus: autofocus,
    );
  }
}

class ImFilterOption<T> {
  const ImFilterOption({required this.value, required this.label});

  final T value;
  final String label;
}

class ImSegmentFilterBar<T> extends StatelessWidget {
  const ImSegmentFilterBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  final List<ImFilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: ListView.separated(
        padding: padding,
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final opt = options[index];
          final isSelected = opt.value == selected;
          return Semantics(
            button: true,
            selected: isSelected,
            child: InkWell(
              onTap: () => onSelected(opt.value),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? ImBrandColors.primary.withValues(alpha: 0.12)
                      : ThemeColors.surfaceDim(context),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isSelected
                        ? ImBrandColors.primary.withValues(alpha: 0.25)
                        : ThemeColors.divider(context).withValues(alpha: 0.6),
                    width: 0.6,
                  ),
                ),
                child: Text(
                  opt.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? ImBrandColors.textColor(context, ImBrandColors.primary)
                        : ThemeColors.textSecondary(context),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ImGroupedSection extends StatelessWidget {
  const ImGroupedSection({
    super.key,
    this.header,
    this.headerTrailing,
    required this.children,
    this.dividerIndent = 16,
    this.showDividers = true,
  });

  final String? header;
  final Widget? headerTrailing;
  final List<Widget> children;
  final double dividerIndent;
  final bool showDividers;

  @override
  Widget build(BuildContext context) {
    final dividerColor = ThemeColors.divider(context).withValues(alpha: 0.75);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null && header!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    header!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ThemeColors.textSecondary(context),
                    ),
                  ),
                ),
                ?headerTrailing,
              ],
            ),
          ),
        Material(
          color: ThemeColors.surface(context),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (showDividers && i != children.length - 1)
                  Divider(
                    height: 0.6,
                    thickness: 0.6,
                    indent: dividerIndent,
                    endIndent: 0,
                    color: dividerColor,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ImListRow extends StatelessWidget {
  const ImListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.showChevron = true,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: ThemeColors.textPrimary(context),
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: ThemeColors.textSecondary(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null && value!.isNotEmpty) ...[
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 14,
                    color: ThemeColors.textSecondary(context),
                  ),
                ),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
            if (showChevron && onTap != null) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: ThemeColors.chevronColor(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ImStatusBadge extends StatelessWidget {
  const ImStatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final fgColor = ImBrandColors.textColor(context, color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: fgColor,
          height: 1.2,
        ),
      ),
    );
  }
}

class ImBottomActionBar extends StatelessWidget {
  const ImBottomActionBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 10),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ThemeColors.surface(context),
        border: Border(
          top: BorderSide(
            color: ThemeColors.divider(context).withValues(alpha: 0.8),
            width: 0.6,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class ImPrimaryButton extends StatelessWidget {
  const ImPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.color = ImBrandColors.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color.withValues(alpha: 0.45),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}

class ImSoftButton extends StatelessWidget {
  const ImSoftButton({
    super.key,
    required this.label,
    this.onPressed,
    this.foregroundColor,
    this.backgroundColor,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = foregroundColor ?? ThemeColors.textPrimary(context);
    final bg = backgroundColor ?? ThemeColors.surfaceDim(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: icon == null
            ? Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17, color: fg),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class ImPageStateView extends StatelessWidget {
  const ImPageStateView({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  factory ImPageStateView.empty({
    Key? key,
    IconData icon = Icons.inbox_outlined,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) =>
      ImPageStateView(
        key: key,
        icon: icon,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
      );

  factory ImPageStateView.error({
    Key? key,
    required Object error,
    VoidCallback? onRetry,
  }) {
    if (imIsAuthExpiredError(error)) {
      return ImPageStateView(
        key: key,
        icon: Icons.lock_outline_rounded,
        message: '登录状态已失效，正在返回登录页',
      );
    }
    return ImPageStateView(
      key: key,
      icon: Icons.cloud_off_rounded,
      message: imFriendlyErrorMessage(error),
      actionLabel: onRetry == null ? null : '重新加载',
      onAction: onRetry,
    );
  }

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 40,
              color: ThemeColors.emptyText(context).withValues(alpha: 0.7),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: ThemeColors.textSecondary(context),
                height: 1.4,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: 128,
                child: ImSoftButton(
                  label: actionLabel!,
                  foregroundColor:
                      ImBrandColors.textColor(context, ImBrandColors.primary),
                  backgroundColor: ImBrandColors.primary.withValues(alpha: 0.1),
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
