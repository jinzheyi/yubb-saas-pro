import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:shengyu_ui_admin_im/infrastructure/database/im_database.dart';
import 'package:shengyu_ui_admin_im/infrastructure/database/tables/messages_table.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart' as domain;
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message_extra.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/quote_info.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/services/message_semantics_normalizer.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_status.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_type.dart';

/// 消息 Domain Entity ↔ Drift 数据库行 映射器
class MessageDbMapper {
  static const String _dbMessageTypeKey = '__dbMessageType';

  /// Domain Entity → Drift Companion（用于写入数据库）
  static MessagesCompanion toCompanion(
    domain.Message entity, {
    required String userId,
  }) {
    final normalizedClientMsgId = entity.clientMessageId?.trim();
    return MessagesCompanion(
      messageId: Value(entity.messageId),
      clientMessageId: Value(
        normalizedClientMsgId == null || normalizedClientMsgId.isEmpty
            ? null
            : normalizedClientMsgId,
      ),
      chatId: Value(entity.chatId),
      type: Value(_toDbType(entity.type)),
      status: Value(_toDbStatus(entity.status)),
      content: Value(entity.content),
      senderId: Value(entity.senderId),
      senderName: Value(entity.senderName),
      senderAvatar: Value(entity.senderAvatar),
      sentAt: Value(entity.sentAt),
      sequence: Value(entity.sequence),
      isOutgoing: Value(entity.isOutgoing),
      extraJson: Value(_encodeExtra(entity.extra, type: entity.type)),
      quoteInfoJson: Value(_encodeQuoteInfo(entity.quoteInfo)),
      createdAt: Value(DateTime.now()),
      userId: Value(userId),
      cachedAt: Value(DateTime.now().millisecondsSinceEpoch),
    );
  }

  /// Drift 查询结果 → Domain Entity
  static domain.Message toEntity(Message row) {
    final decodedMap = _decodeExtraMap(row.extraJson);
    final extra = decodedMap != null
        ? MessageExtra.fromJson(decodedMap)
        : const MessageExtra();
    final resolvedType = _resolveEntityType(row.type, extra, decodedMap);
    return MessageSemanticsNormalizer.normalize(
      domain.Message(
        messageId: row.messageId,
        chatId: row.chatId,
        senderId: row.senderId,
        senderName: row.senderName,
        senderAvatar: row.senderAvatar,
        type: resolvedType,
        status: _fromDbStatus(row.status),
        content: row.content,
        sentAt: row.sentAt,
        isOutgoing: row.isOutgoing,
        clientMessageId: row.clientMessageId,
        sequence: row.sequence,
        quoteInfo: _decodeQuoteInfo(row.quoteInfoJson),
        extra: extra,
      ),
    );
  }

  static MessageTypeDb _toDbType(MessageType type) {
    switch (type) {
      case MessageType.text: return MessageTypeDb.text;
      case MessageType.image: return MessageTypeDb.image;
      case MessageType.voice: return MessageTypeDb.voice;
      case MessageType.video: return MessageTypeDb.video;
      case MessageType.file: return MessageTypeDb.file;
      case MessageType.system: return MessageTypeDb.system;
      default: return MessageTypeDb.text;
    }
  }

  static MessageType _fromDbTypeType(MessageTypeDb type) {
    switch (type) {
      case MessageTypeDb.text: return MessageType.text;
      case MessageTypeDb.image: return MessageType.image;
      case MessageTypeDb.voice: return MessageType.voice;
      case MessageTypeDb.video: return MessageType.video;
      case MessageTypeDb.file: return MessageType.file;
      case MessageTypeDb.system: return MessageType.system;
    }
  }

  static MessageStatusDb _toDbStatus(MessageStatus status) {
    switch (status) {
      case MessageStatus.sending: return MessageStatusDb.sending;
      case MessageStatus.sent: return MessageStatusDb.sent;
      case MessageStatus.delivered: return MessageStatusDb.delivered;
      case MessageStatus.failed: return MessageStatusDb.failed;
      case MessageStatus.recalled: return MessageStatusDb.recalled;
      default: return MessageStatusDb.sent;
    }
  }

  static MessageStatus _fromDbStatus(MessageStatusDb status) {
    switch (status) {
      case MessageStatusDb.sending: return MessageStatus.sending;
      case MessageStatusDb.sent: return MessageStatus.sent;
      case MessageStatusDb.delivered: return MessageStatus.delivered;
      case MessageStatusDb.failed: return MessageStatus.failed;
      case MessageStatusDb.recalled: return MessageStatus.recalled;
    }
  }

  static String? _encodeExtra(MessageExtra extra, {required MessageType type}) {
    final needsTypeTag =
        type != MessageType.text &&
        type != MessageType.image &&
        type != MessageType.voice &&
        type != MessageType.video &&
        type != MessageType.file &&
        type != MessageType.system;
    if (extra == const MessageExtra() && !needsTypeTag) return null;
    final map = extra.toJson();
    if (needsTypeTag) {
      map[_dbMessageTypeKey] = type.name;
    }
    return map.isEmpty ? null : jsonEncode(map);
  }

  static Map<String, dynamic>? _decodeExtraMap(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static MessageType _resolveEntityType(
    MessageTypeDb dbType,
    MessageExtra extra,
    Map<String, dynamic>? decodedMap,
  ) {
    final taggedName = decodedMap?[_dbMessageTypeKey]?.toString().trim() ?? '';
    if (taggedName.isNotEmpty) {
      for (final candidate in MessageType.values) {
        if (candidate.name == taggedName) {
          return candidate;
        }
      }
    }
    final baseType = _fromDbTypeType(dbType);
    if (baseType != MessageType.text) {
      return baseType;
    }
    // 兼容历史已落盘但未带 __dbMessageType 的缓存行，从 extra 还原真实消息类型
    final customType = (extra.customType ?? '').trim().toUpperCase();
    if (customType == 'CONTACT_CARD') {
      return MessageType.contactCard;
    }
    if (customType == 'STICKER') {
      return MessageType.sticker;
    }
    if (customType.isNotEmpty) {
      return MessageType.custom;
    }
    if (extra.callId?.trim().isNotEmpty == true || extra.callType != null) {
      return MessageType.callRecord;
    }
    if (extra.locationLatitude != null ||
        extra.locationName?.trim().isNotEmpty == true ||
        extra.locationAddress?.trim().isNotEmpty == true) {
      return MessageType.location;
    }
    if (extra.stickerId?.trim().isNotEmpty == true) {
      return MessageType.sticker;
    }
    if (extra.contactUserId?.trim().isNotEmpty == true) {
      return MessageType.contactCard;
    }
    return baseType;
  }

  static String? _encodeQuoteInfo(QuoteInfo? quoteInfo) {
    if (quoteInfo == null) return null;
    return jsonEncode(quoteInfo.toJson());
  }

  static QuoteInfo? _decodeQuoteInfo(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      return QuoteInfo.fromJson(jsonDecode(json));
    } catch (_) {
      return null;
    }
  }
}
