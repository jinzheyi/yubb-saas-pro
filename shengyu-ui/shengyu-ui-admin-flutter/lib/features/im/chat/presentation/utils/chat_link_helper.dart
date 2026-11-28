import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_type.dart';

/// 聊天消息链接识别与 URL 提取工具类
class ChatLinkHelper {
  const ChatLinkHelper._();

  static final RegExp _directUrlPattern = RegExp(
    r'^https?:\/\/\S+$',
    caseSensitive: false,
  );
  static final RegExp _wwwUrlPattern = RegExp(
    r'^www\.\S+$',
    caseSensitive: false,
  );

  /// 判断消息是否为链接类型消息
  static bool isLinkMessage(Message message) {
    if (message.type == MessageType.text) {
      if (looksLikeLinkContent(message.content)) {
        return true;
      }
      final parsed = _tryParseJsonObject(message.content);
      if (parsed != null) {
        final contentText = parsed['content']?.toString().trim() ?? '';
        if (looksLikeLinkContent(contentText)) {
          return true;
        }
        return _resolveLinkUrlFromObject(parsed).isNotEmpty;
      }
      return false;
    }
    if (message.type != MessageType.custom) {
      return false;
    }
    final customType = message.extra.customType?.trim().toUpperCase() ?? '';
    if (customType == 'LINK' ||
        customType == 'URL' ||
        customType == 'WEB_LINK') {
      return true;
    }
    if (looksLikeLinkContent(message.content)) {
      return true;
    }
    final parsedContent = _tryParseJsonObject(message.content);
    if (parsedContent != null &&
        _resolveLinkUrlFromObject(parsedContent).isNotEmpty) {
      return true;
    }
    return _resolveLinkUrlFromObject(_buildMessageExtraMap(message)).isNotEmpty;
  }

  /// 从消息内容或 extra 中解析可跳转链接 URL
  static String resolveLinkUrlFromMessage(Message message) {
    if (message.type == MessageType.text) {
      final direct = message.content.trim();
      if (looksLikeLinkContent(direct)) {
        return direct;
      }
      final parsed = _tryParseJsonObject(message.content);
      if (parsed != null) {
        final contentText = parsed['content']?.toString().trim() ?? '';
        if (looksLikeLinkContent(contentText)) {
          return contentText;
        }
        final nested = _resolveLinkUrlFromObject(parsed);
        if (nested.isNotEmpty) {
          return nested;
        }
      }
      return '';
    }
    final parsedContent = _tryParseJsonObject(message.content);
    if (parsedContent != null) {
      final resolved = _resolveLinkUrlFromObject(parsedContent);
      if (resolved.isNotEmpty) {
        return resolved;
      }
    }
    return _resolveLinkUrlFromObject(_buildMessageExtraMap(message));
  }

  static bool looksLikeLinkContent(String text) {
    final value = text.trim();
    if (value.isEmpty) {
      return false;
    }
    return _directUrlPattern.hasMatch(value) || _wwwUrlPattern.hasMatch(value);
  }

  static Map<String, dynamic>? _tryParseJsonObject(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty ||
        ((!trimmed.startsWith('{') || !trimmed.endsWith('}')) &&
            (!trimmed.startsWith('[') || !trimmed.endsWith(']')))) {
      return null;
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (e) {
      debugPrint('[ChatLinkHelper] jsonDecode failed: $e');
    }
    return null;
  }

  static String _resolveLinkUrlFromObject(Map<String, dynamic>? obj) {
    if (obj == null) {
      return '';
    }
    for (final key in const ['url', 'link', 'href']) {
      final value = obj[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }
    final nested = obj['content'];
    if (nested is String) {
      final value = nested.trim();
      if (looksLikeLinkContent(value)) {
        return value;
      }
    } else if (nested is Map<String, dynamic>) {
      final value = _resolveLinkUrlFromObject(nested);
      if (value.isNotEmpty) {
        return value;
      }
    } else if (nested is Map) {
      final value = _resolveLinkUrlFromObject(
        nested.map((key, value) => MapEntry(key.toString(), value)),
      );
      if (value.isNotEmpty) {
        return value;
      }
    }
    return '';
  }

  static Map<String, dynamic> _buildMessageExtraMap(Message message) {
    return <String, dynamic>{
      if (message.extra.customType?.trim().isNotEmpty == true)
        'type': message.extra.customType!.trim(),
      if (message.extra.fileUrl?.trim().isNotEmpty == true)
        'url': message.extra.fileUrl!.trim(),
      if (message.extra.thumbnailUrl?.trim().isNotEmpty == true)
        'thumbUrl': message.extra.thumbnailUrl!.trim(),
    };
  }
}
