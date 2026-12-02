import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_mode_controller.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/responsive/app_breakpoints.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_event.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_event_types.dart';
import 'package:shengyu_ui_admin_im/core/widgets/connection_status_notice_bar.dart';
import 'package:shengyu_ui_admin_im/core/widgets/kicked_dialog.dart';
import 'package:shengyu_ui_admin_im/core/widgets/network_status_notice_bar.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/providers/profile_providers.dart';
import 'package:shengyu_ui_admin_im/features/update/presentation/widgets/update_check_binding.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.currentLocation,
    required this.strings,
  });

  final Widget child;
  final String currentLocation;
  final AppLocalizations strings;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  StreamSubscription<ImSocketEvent>? _kickedSubscription;

  @override
  void initState() {
    super.initState();
    _kickedSubscription = ref
        .read(socketMessageDispatcherProvider)
        .stream
        .listen(_handleSocketEvent);
  }

  void _handleSocketEvent(ImSocketEvent event) {
    if (event.type == SocketEventTypes.sessionKicked) {
      _showKickedDialog(event.payload);
    }
  }

  void _showKickedDialog(Map<String, Object?> payload) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => KickedDialog(
        message: payload['message'] as String? ?? '你的账号已被迫下线',
        byDevice: payload['byDevice'] as String?,
        kickedAt: payload['kickedAt'] as int?,
      ),
    );
  }

  @override
  void dispose() {
    _kickedSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPrimaryTab = _isPrimaryTabLocation(widget.currentLocation);
    final isWide = context.isWideLayout;

    final mainContent = Column(
      children: [
        const NetworkStatusNoticeBar(),
        const ConnectionStatusNoticeBar(),
        Expanded(child: UpdateCheckBinding(child: widget.child)),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: isWide && isPrimaryTab
            ? Row(
                children: [
                  _AppSideNavigationRail(
                    currentLocation: widget.currentLocation,
                    strings: widget.strings,
                  ),
                  Expanded(child: mainContent),
                ],
              )
            : mainContent,
      ),
      bottomNavigationBar: !isWide && isPrimaryTab
          ? _AppBottomNavigationBar(
              currentLocation: widget.currentLocation,
              strings: widget.strings,
            )
          : null,
    );
  }

  bool _isPrimaryTabLocation(String location) {
    return location == RoutePaths.conversations ||
        location == RoutePaths.contacts ||
        location == RoutePaths.workbench ||
        location == RoutePaths.profile;
  }
}

class _AppSideNavigationRail extends ConsumerWidget {
  const _AppSideNavigationRail({
    required this.currentLocation,
    required this.strings,
  });

  final String currentLocation;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final badgeState = ref.watch(badgeServiceProvider);
    final messagesTabBadge = ref.watch(effectiveMessagesTabBadgeProvider);
    final session = ref.watch(authSessionProvider);
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final items = _buildNavItems(strings, badgeState, messagesTabBadge);
    final resolvedName = (profile?.nickname.trim().isNotEmpty == true)
        ? profile!.nickname.trim()
        : '我';
    final resolvedSeed = (profile?.userId.trim().isNotEmpty == true)
        ? profile!.userId.trim()
        : session.userId.trim();

    final railBg = isDark ? const Color(0xFF161A23) : const Color(0xFFECEFF4);
    final borderColor = ThemeColors.bottomNavBorder(context);

    return Container(
      width: AppBreakpoints.sideRailWidth,
      decoration: BoxDecoration(
        color: railBg,
        border: Border(right: BorderSide(color: borderColor, width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    Tooltip(
                      message: profile?.nickname ?? strings.tabProfile,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => context.goNamed(RouteNames.profile),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AppAvatar(
                              avatarUrl: profile?.avatarUrl,
                              name: resolvedName,
                              seed: resolvedSeed.isNotEmpty ? resolvedSeed : null,
                              size: 40,
                              borderRadius: 10,
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF22C55E),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: railBg, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: _SideRailButton(
                          item: item,
                          selected: currentLocation == item.location,
                        ),
                      ),
                    const Spacer(),
                    const SizedBox(height: 8),
                    _SideRailUtilityButton(
                      tooltip: isDark ? '切换浅色模式' : '切换深色模式',
                      icon: isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      onTap: () {
                        ref
                            .read(appThemeControllerProvider.notifier)
                            .selectThemeMode(
                              isDark ? ThemeMode.light : ThemeMode.dark,
                            );
                      },
                    ),
                    const SizedBox(height: 4),
                    _SideRailUtilityButton(
                      tooltip: '设置',
                      icon: Icons.settings_outlined,
                      onTap: () => context.pushNamed(RouteNames.settings),
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SideRailButton extends StatelessWidget {
  const _SideRailButton({required this.item, required this.selected});

  final _ShellNavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = isDark
        ? theme.colorScheme.primary.withValues(alpha: 0.22)
        : Colors.white;
    final color = selected
        ? theme.colorScheme.primary
        : ThemeColors.bottomNavInactiveText(context);

    return Tooltip(
      message: item.label,
      child: Material(
        color: selected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.goNamed(item.routeName),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AppIcon(
                  selected ? item.activeIcon : item.icon,
                  size: 23,
                  color: color,
                ),
                if (item.badgeCount > 0)
                  Positioned(
                    top: 4,
                    right: 3,
                    child: _Badge(count: item.badgeCount),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideRailUtilityButton extends StatelessWidget {
  const _SideRailUtilityButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              size: 21,
              color: ThemeColors.bottomNavInactiveText(context),
            ),
          ),
        ),
      ),
    );
  }
}

List<_ShellNavItem> _buildNavItems(
  AppLocalizations strings,
  dynamic badgeState,
  int messagesTabBadge,
) {
  return <_ShellNavItem>[
    _ShellNavItem(
      location: RoutePaths.conversations,
      routeName: RouteNames.conversations,
      icon: AppIconKind.chatOutline,
      activeIcon: AppIconKind.chatFill,
      label: strings.tabConversations,
      badgeCount: messagesTabBadge,
    ),
    _ShellNavItem(
      location: RoutePaths.contacts,
      routeName: RouteNames.contacts,
      icon: AppIconKind.contactsOutline,
      activeIcon: AppIconKind.contactsFill,
      label: strings.tabContacts,
      badgeCount: badgeState.contactsTabBadge as int,
    ),
    _ShellNavItem(
      location: RoutePaths.workbench,
      routeName: RouteNames.workbench,
      icon: AppIconKind.widgetsOutline,
      activeIcon: AppIconKind.widgetsFill,
      label: strings.tabWorkbench,
      badgeCount: badgeState.workbenchTabBadge as int,
    ),
    _ShellNavItem(
      location: RoutePaths.profile,
      routeName: RouteNames.profile,
      icon: AppIconKind.personOutline,
      activeIcon: AppIconKind.personFill,
      label: strings.tabProfile,
      badgeCount: 0,
    ),
  ];
}

class _AppBottomNavigationBar extends ConsumerWidget {
  const _AppBottomNavigationBar({
    required this.currentLocation,
    required this.strings,
  });

  final String currentLocation;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badgeState = ref.watch(badgeServiceProvider);
    final messagesTabBadge = ref.watch(effectiveMessagesTabBadgeProvider);

    final items = _buildNavItems(strings, badgeState, messagesTabBadge);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ThemeColors.bottomNavBg(context),
        border: Border(
          top: BorderSide(color: ThemeColors.bottomNavBorder(context)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              for (final item in items)
                Expanded(
                  child: _BottomNavButton(
                    item: item,
                    selected: currentLocation == item.location,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({required this.item, required this.selected});

  final _ShellNavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : ThemeColors.bottomNavInactiveText(context);
    return InkWell(
      onTap: () => context.goNamed(item.routeName),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AppIcon(
                selected ? item.activeIcon : item.icon,
                size: 24,
                color: color,
              ),
              if (item.badgeCount > 0)
                Positioned(
                  top: -6,
                  right: -10,
                  child: _Badge(count: item.badgeCount),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab 角标组件，参考微信样式
class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final displayText = count > 99 ? '99+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF54A45),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        displayText,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _ShellNavItem {
  const _ShellNavItem({
    required this.location,
    required this.routeName,
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final String location;
  final String routeName;
  final AppIconKind icon;
  final AppIconKind activeIcon;
  final String label;
  final int badgeCount;
}
