import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/responsive/app_breakpoints.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/message_status_footer.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';

class CustomMessageBubble extends StatelessWidget {
  const CustomMessageBubble({
    super.key,
    required this.message,
    required this.onRetryMessage,
    required this.onOpenMessage,
    this.onLongPressMessage,
    this.onOpenReadReceipt,
    this.enableReadReceiptEntry = false,
    this.showOutgoingStatusFooter = true,
    this.outgoingFooterLabel,
  });

  final Message message;
  final ValueChanged<Message> onRetryMessage;
  final ValueChanged<Message> onOpenMessage;
  final void Function(Message, Offset globalPosition)? onLongPressMessage;
  final ValueChanged<Message>? onOpenReadReceipt;
  final bool enableReadReceiptEntry;
  final bool showOutgoingStatusFooter;
  final String? outgoingFooterLabel;

  static final Map<String, _CustomCardModel> _cardModelCache =
      <String, _CustomCardModel>{};
  static const int _maxCardCacheSize = 200;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final model = _getCachedCardModel(strings);
    final useWeChatCardSurface = model.isForwardCombine;

    return Column(
      crossAxisAlignment: message.isOutgoing
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onLongPressStart: onLongPressMessage == null
              ? null
              : (details) =>
                    onLongPressMessage!(message, details.globalPosition),
          child: InkWell(
            onTap: () => onOpenMessage(message),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: context.isWideLayout ? 360 : 272,
              ),
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 9),
              decoration: BoxDecoration(
                color: useWeChatCardSurface
                    ? ThemeColors.chatBubbleIncoming(context)
                    : (message.isOutgoing
                          ? const Color(0xFFD2E3FC)
                          : ThemeColors.chatBubbleIncoming(context)),
                border: (useWeChatCardSurface || !message.isOutgoing)
                    ? Border.all(color: ThemeColors.divider(context))
                    : null,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(10),
                  topRight: const Radius.circular(10),
                  bottomLeft: Radius.circular(message.isOutgoing ? 10 : 5),
                  bottomRight: Radius.circular(message.isOutgoing ? 5 : 10),
                ),
              ),
              child: model.isForwardCombine
                  ? _ForwardCombineCard(
                      title: model.title,
                      comment: model.comment,
                      lines: model.lines,
                      count: model.count,
                      footer: strings.chatClickToViewDetail,
                    )
                  : Text(
                      model.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: message.isOutgoing
                            ? const Color(0xFF1F2329)
                            : const Color(0xFF202531),
                      ),
                    ),
            ),
          ),
        ),
        MessageStatusFooter(
          message: message,
          onRetryMessage: onRetryMessage,
          onOpenReadReceipt: onOpenReadReceipt,
          enableReadReceiptEntry: enableReadReceiptEntry,
          showOutgoingStatusFooter: showOutgoingStatusFooter,
          outgoingFooterLabel: outgoingFooterLabel,
        ),
      ],
    );
  }

  _CustomCardModel _getCachedCardModel(AppLocalizations strings) {
    final key =
        '${message.messageId}_${message.content.hashCode}_${message.extra.customType ?? ''}_${strings.localeName}';
    final cached = _cardModelCache[key];
    if (cached != null) {
      return cached;
    }
    final built = _buildCardModel(strings);
    if (_cardModelCache.length >= _maxCardCacheSize) {
      _cardModelCache.remove(_cardModelCache.keys.first);
    }
    _cardModelCache[key] = built;
    return built;
  }

  _CustomCardModel _buildCardModel(AppLocalizations strings) {
    final rawBody = _decodeMap(message.content);
    final body = _unwrapForwardPayload(rawBody);
    final bodyType = (body?['type']?.toString() ?? '').trim().toUpperCase();
    final customType = (message.extra.customType ?? '').trim().toUpperCase();
    if (customType == 'FORWARD_COMBINE' || bodyType == 'FORWARD_COMBINE') {
      final comment = body?['comment']?.toString().trim() ?? '';
      final rawTitle = body?['title']?.toString().trim() ?? '';
      final lines = _extractForwardPreviewLines(body, strings);
      final rawCount = body?['count'];
      final count = rawCount is num
          ? rawCount.toInt()
          : int.tryParse(rawCount?.toString() ?? '') ??
                (body?['messages'] is List
                    ? (body!['messages'] as List).length
                    : lines.length);
      return _CustomCardModel(
        title: rawTitle.isNotEmpty ? rawTitle : strings.chatForwardCombine,
        comment: comment,
        lines: lines,
        count: count,
        isForwardCombine: true,
      );
    }
    return _CustomCardModel(title: strings.chatCustomMessage);
  }

  Map<String, dynamic>? _unwrapForwardPayload(Map<String, dynamic>? body) {
    if (body == null) {
      return null;
    }
    if (body['messages'] is List || body['previewLines'] is List) {
      return body;
    }
    for (final key in const ['content', 'body', 'data']) {
      final nested = body[key];
      if (nested is Map<String, dynamic>) {
        return nested;
      }
      if (nested is Map) {
        return nested.map((k, v) => MapEntry(k.toString(), v));
      }
      if (nested is String) {
        final decoded = _decodeMap(nested);
        if (decoded != null) {
          return decoded;
        }
      }
    }
    return body;
  }

  List<String> _extractForwardPreviewLines(
    Map<String, dynamic>? body,
    AppLocalizations strings,
  ) {
    if (body == null) {
      return const [];
    }
    final rawPreview = body['previewLines'];
    if (rawPreview is List && rawPreview.isNotEmpty) {
      final lines = rawPreview
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .take(4)
          .toList(growable: false);
      if (lines.isNotEmpty) {
        return lines;
      }
    }
    final rawMessages = body['messages'];
    if (rawMessages is! List || rawMessages.isEmpty) {
      return const [];
    }
    final result = <String>[];
    for (final item in rawMessages.take(4)) {
      if (item is! Map) {
        continue;
      }
      final sender = (item['senderName']?.toString() ?? '').trim();
      final msgType = (item['type']?.toString() ?? '').trim().toUpperCase();
      final content = (item['content']?.toString() ?? '').trim();
      String summary;
      switch (msgType) {
        case 'IMAGE':
          summary = strings.chatPreviewImage;
        case 'VIDEO':
          summary = strings.chatPreviewVideo;
        case 'FILE':
          summary = strings.chatPreviewFile;
        case 'VOICE':
        case 'AUDIO':
          summary = strings.chatPreviewVoice;
        case 'LOCATION':
          summary = strings.chatPreviewLocation;
        case 'FORWARD_COMBINE':
          summary = '[${strings.chatForwardCombine}]';
        default:
          if (item['messageType'] != null) {
            summary = _forwardCombinePreviewForItem(
              item.map((k, v) => MapEntry(k.toString(), v)),
              strings,
            );
          } else {
            summary = content.replaceAll(RegExp(r'\s+'), ' ');
            if (summary.isEmpty) {
              summary = strings.chatPreviewMessage;
            }
          }
      }
      if (summary.length > 36) {
        summary = '${summary.substring(0, 36)}...';
      }
      result.add(sender.isNotEmpty ? '$sender: $summary' : summary);
    }
    return result;
  }

  String _forwardCombinePreviewForItem(
    Map<String, dynamic> item,
    AppLocalizations strings,
  ) {
    final messageType = item['messageType'] is num
        ? (item['messageType'] as num).toInt()
        : int.tryParse(item['messageType']?.toString() ?? '') ?? 0;
    if (messageType == 1 || messageType == 100 || messageType == 205) {
      final parsed = _decodeMap(item['content']);
      final replyContent = parsed?['replyContent']?.toString().trim() ?? '';
      if (replyContent.isNotEmpty) {
        return replyContent;
      }
      final content = parsed?['content']?.toString().trim() ?? '';
      if (content.isNotEmpty) {
        return content;
      }
      final raw = item['content']?.toString().trim() ?? '';
      return raw.isNotEmpty ? raw : strings.chatPreviewMessage;
    }
    if (messageType == 9 || messageType == 106) {
      final body = _decodeMap(item['content']);
      final type = body?['type']?.toString() ?? '';
      if (type == 'FORWARD_COMBINE') {
        return strings.chatForwardCombine;
      }
      if (type == 'STICKER') {
        return strings.chatPreviewSticker;
      }
      if (type == 'CONTACT_CARD') {
        return strings.chatPreviewContactCard;
      }
      return strings.chatPreviewMessage;
    }
    return switch (messageType) {
      2 || 101 => strings.chatPreviewImage,
      3 || 102 => strings.chatPreviewVoice,
      4 || 103 => strings.chatPreviewVideo,
      5 || 104 => strings.chatPreviewFile,
      6 || 105 => strings.chatPreviewLocation,
      7 => strings.chatPreviewEmoji,
      8 => strings.chatPreviewSticker,
      _ => strings.chatPreviewMessage,
    };
  }

  Map<String, dynamic>? _decodeMap(Object? raw) {
    try {
      if (raw is Map<String, dynamic>) {
        return raw;
      }
      if (raw is Map) {
        return raw.map((key, value) => MapEntry(key.toString(), value));
      }
      if (raw is! String) {
        return null;
      }
      final trimmed = raw.trim();
      if (trimmed.isEmpty ||
          ((!trimmed.startsWith('{') || !trimmed.endsWith('}')) &&
              (!trimmed.startsWith('[') || !trimmed.endsWith(']')))) {
        return null;
      }
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (e) {
      debugPrint('[CustomBubble] jsonDecode failed: $e');
    }
    return null;
  }
}

class _CustomCardModel {
  const _CustomCardModel({
    required this.title,
    this.comment = '',
    this.lines = const <String>[],
    this.count = 0,
    this.isForwardCombine = false,
  });

  final String title;
  final String comment;
  final List<String> lines;
  final int count;
  final bool isForwardCombine;
}

class _ForwardCombineCard extends StatelessWidget {
  const _ForwardCombineCard({
    required this.title,
    required this.comment,
    required this.lines,
    required this.count,
    required this.footer,
  });

  final String title;
  final String comment;
  final List<String> lines;
  final int count;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final titleColor = ThemeColors.textPrimary(context);
    final secondaryColor = ThemeColors.textSecondary(context);
    final dividerColor = ThemeColors.divider(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: titleColor,
            height: 1.3,
          ),
        ),
        if (comment.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            comment,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: secondaryColor),
          ),
        ],
        if (lines.isNotEmpty) ...[
          const SizedBox(height: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) const SizedBox(height: 3),
                Text(
                  lines[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: secondaryColor,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 8),
        Container(height: 0.5, color: dividerColor),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                count > 0 ? '聊天记录 · $count条' : footer,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: secondaryColor.withValues(alpha: 0.85),
                ),
              ),
            ),
            AppIcon(
              AppIconKind.chevronRight,
              size: 13,
              color: secondaryColor.withValues(alpha: 0.7),
            ),
          ],
        ),
      ],
    );
  }
}
