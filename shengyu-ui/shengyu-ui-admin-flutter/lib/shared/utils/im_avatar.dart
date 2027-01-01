import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/shared/enums/conversation_type.dart';

const List<Color> _enterpriseAvatarPalette = <Color>[
  Color(0xFF2563EB), // 蓝
  Color(0xFF0EA5E9), // 天蓝
  Color(0xFF0D9488), // 青绿
  Color(0xFF10B981), // 翠绿
  Color(0xFFF59E0B), // 琥珀
  Color(0xFFEA580C), // 橙红
  Color(0xFFEF4444), // 珊瑚红
  Color(0xFFDB2777), // 玫瑰粉
  Color(0xFF8B5CF6), // 紫罗兰
  Color(0xFF4F46E5), // 靛蓝
  Color(0xFF0891B2), // 深青
  Color(0xFF059669), // 森林绿
];

int _avalancheHash(String value, int salt) {
  var hash = (0x811c9dc5 ^ salt) & 0xffffffff;
  for (final codeUnit in value.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  hash ^= hash >> 16;
  hash = (hash * 0x85ebca6b) & 0xffffffff;
  hash ^= hash >> 13;
  hash = (hash * 0xc2b2ae35) & 0xffffffff;
  hash ^= hash >> 16;
  return hash & 0x7fffffff;
}

Color _hashToPaletteColor(String value, int salt) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return _enterpriseAvatarPalette[0];
  final idx = _avalancheHash(trimmed, salt) % _enterpriseAvatarPalette.length;
  return _enterpriseAvatarPalette[idx];
}

Color getUserAvatarColor(String userId) => _hashToPaletteColor(userId, 0);

Color getGroupAvatarColor(String groupId) =>
    _hashToPaletteColor(groupId, 100003);

Color getConversationAvatarColor(
  ConversationType conversationType,
  String targetId,
) {
  if (conversationType == ConversationType.group) {
    return getGroupAvatarColor(targetId);
  }
  return getUserAvatarColor(targetId);
}

String normalizeAvatarUrl(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty || value == 'null' || value == 'undefined') {
    return '';
  }
  return value;
}

String getAvatarText(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return '?';
  }
  if (trimmed.length <= 2) {
    return trimmed;
  }
  if (RegExp(r'[\u4e00-\u9fa5]').hasMatch(trimmed)) {
    return trimmed.substring(0, 2);
  }
  final words = trimmed
      .split(' ')
      .where((item) => item.trim().isNotEmpty)
      .toList(growable: false);
  if (words.length >= 2) {
    return '${words[0].substring(0, 1)}${words[1].substring(0, 1)}'
        .toUpperCase();
  }
  return trimmed.substring(0, 1).toUpperCase();
}

String resolveConversationAvatarText({
  required String? avatarText,
  required String title,
  required String? targetId,
}) {
  final serviceText = avatarText?.trim() ?? '';
  if (serviceText.isNotEmpty) {
    return serviceText;
  }
  final normalizedTitle = title.trim();
  if (normalizedTitle.isNotEmpty) {
    return getAvatarText(normalizedTitle);
  }
  final normalizedTargetId = targetId?.trim() ?? '';
  if (normalizedTargetId.isNotEmpty && normalizedTargetId != '0') {
    return getAvatarText(normalizedTargetId);
  }
  return '?';
}

Color resolveConversationAvatarBg({
  required String? avatarBg,
  required ConversationType conversationType,
  required String? targetId,
  required String chatId,
}) {
  final serviceBg = avatarBg?.trim() ?? '';
  if (serviceBg.isNotEmpty) {
    final hex = serviceBg.replaceFirst('#', '');
    if (hex.length == 6) {
      return Color(int.parse('0xff$hex'));
    }
    if (hex.length == 8) {
      return Color(int.parse('0x$hex'));
    }
  }
  final seed = (targetId?.trim().isNotEmpty ?? false)
      ? targetId!.trim()
      : chatId;
  return getConversationAvatarColor(conversationType, seed);
}
