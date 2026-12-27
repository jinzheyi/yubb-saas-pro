import 'package:flutter/material.dart';

/// 统一企业级扁平圆角规范（对标圣钰 Web SaaS 8–10px 克制圆角）
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 10;
  static const double xl = 12;
  static const double pill = 999;
}

/// 统一间距规范
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}

/// 扁平化阴影规范：卡片零阴影（改用 0.8px 极细描边），仅浮层保留极轻投影
abstract final class AppShadows {
  static const List<BoxShadow> cardLight = [];

  static const List<BoxShadow> popoverLight = [
    BoxShadow(
      color: Color(0x12162033),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];
}
