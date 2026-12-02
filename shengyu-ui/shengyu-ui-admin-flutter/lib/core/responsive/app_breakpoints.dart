import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 多端自适应布局模式。
enum AppLayoutMode {
  /// 手机竖屏（< 600dp）：单栏 + 底部导航栏
  compact,

  /// 平板竖屏 / 小桌面窗口（600–899dp）：左侧窄导航栏 + 舒适限宽内容区
  medium,

  /// 平板横屏 / Windows 桌面端（>= 900dp）：左侧窄导航栏 + Master-Detail 多栏联动
  expanded,
}

/// 全局响应式断点与多栏尺寸常量。
abstract final class AppBreakpoints {
  static const double compactMaxWidth = 600;
  static const double expandedMinWidth = 900;

  static const double sideRailWidth = 68;
  static const double masterListWidthMedium = 300;
  static const double masterListWidthExpanded = 336;
  static const double contentMaxWidthMedium = 760;
  static const double contentMaxWidthWide = 920;
  static const double chatDrawerWidth = 340;
}

extension AppResponsiveContext on BuildContext {
  Size get viewportSize => MediaQuery.sizeOf(this);

  double get viewportWidth => viewportSize.width;

  AppLayoutMode get layoutMode {
    final size = viewportSize;
    final width = size.width;
    final height = size.height;
    // 手机横屏时宽度虽常超过 800dp，但高度与最短边仍属于手机尺寸（< 600dp 且高 < 520dp），
    // 保持 compact 单栏模式，避免误切入三栏导致窄高下导航栏与聊天区挤压溢出。
    if (size.shortestSide < AppBreakpoints.compactMaxWidth && height < 520) {
      return AppLayoutMode.compact;
    }
    if (width < AppBreakpoints.compactMaxWidth) {
      return AppLayoutMode.compact;
    }
    if (width < AppBreakpoints.expandedMinWidth) {
      return AppLayoutMode.medium;
    }
    return AppLayoutMode.expanded;
  }

  bool get isCompact => layoutMode == AppLayoutMode.compact;

  bool get isMedium => layoutMode == AppLayoutMode.medium;

  bool get isExpanded => layoutMode == AppLayoutMode.expanded;

  /// 平板（竖/横屏）及桌面端统一走宽屏导航壳层。
  bool get isWideLayout => !isCompact;

  /// 根据当前聊天面板可用宽度动态计算消息气泡最大宽度。
  double chatBubbleMaxWidth(double availableWidth) {
    if (availableWidth <= 0) {
      return 260;
    }
    if (availableWidth < AppBreakpoints.compactMaxWidth) {
      return availableWidth * 0.72;
    }
    return math.min(availableWidth * 0.62, 520.0).clamp(240.0, 520.0);
  }

  /// 根据可用宽度动态计算宫格列数（如工作台、表情、更多面板）。
  int responsiveGridColumns(
    double availableWidth, {
    int compact = 4,
    int medium = 6,
    int expanded = 8,
  }) {
    if (availableWidth < AppBreakpoints.compactMaxWidth) {
      return compact;
    }
    if (availableWidth < AppBreakpoints.expandedMinWidth) {
      return medium;
    }
    return expanded;
  }
}
