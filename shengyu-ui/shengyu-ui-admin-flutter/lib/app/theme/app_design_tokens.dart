import 'package:flutter/material.dart';

/// 统一现代圆角规范。
abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

/// 统一间距规范。
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}

/// 现代轻量化阴影与边框装饰。
abstract final class AppShadows {
  static const List<BoxShadow> cardLight = [
    BoxShadow(
      color: Color(0x08162033),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> popoverLight = [
    BoxShadow(
      color: Color(0x16162033),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}
