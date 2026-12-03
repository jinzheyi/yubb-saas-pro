import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_message_type.dart';

final socketOutboundSenderProvider = Provider<SocketOutboundSender>((ref) {
  return SocketOutboundSender(ref.read(imSocketClientProvider));
});

class SocketOutboundSender {
  SocketOutboundSender(this._socketClient);

  final ImSocketClient _socketClient;

  bool get canSendBusinessMessage => _socketClient.canSendBusinessMessage;

  Future<bool> sendTextIfConnected({
    required String chatId,
    required String clientMessageId,
    required String content,
  }) {
    return _socketClient.sendEnvelope({
      'header': {
        'messageId': DateTime.now().microsecondsSinceEpoch.toString(),
        'messageType': SocketMessageType.text,
        'chatId': chatId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
      'body': {
        'chatId': chatId,
        'clientMessageId': clientMessageId,
        'type': 'text',
        'content': content,
      },
    }, requireAuthenticated: true);
  }

  /// 通过 WebSocket 发送文本消息并等待服务端确认（ACK）。
  /// 返回发送确认结果（含服务端真实 messageId 与 sequence），失败时抛出异常供调用方降级为 HTTP。
  Future<({String clientMessageId, String? messageId, String? sequence})>
  sendTextMessage({
    required String chatId,
    required String content,
    required String clientMessageId,
    String? receiverId,
    String? groupId,
    int? messageType,
    Map<String, dynamic>? extra,
    String? quotedMessageId,
    String? quotedContent,
    String? quotedSenderName,
    List<String>? atUserIds,
    List<Map<String, dynamic>>? mentions,
  }) async {
    // 服务端 JsonBusinessMessageHandler 要求 header.messageId 必须为正整数（Long），否则会直接关闭连接
    final numericMessageId = DateTime.now().microsecondsSinceEpoch.toString();
    final isQuoteReply =
        messageType == SocketMessageType.quoteReply ||
        (quotedMessageId != null && quotedMessageId.trim().isNotEmpty);
    final resolvedMessageType =
        messageType ??
        (isQuoteReply ? SocketMessageType.quoteReply : SocketMessageType.text);
    final body = <String, Object?>{
      'chatId': chatId,
      'clientMessageId': clientMessageId,
      'content': content,
      'type': isQuoteReply ? 'quoteReply' : 'text',
      'extra': ?extra,
      if (isQuoteReply) ...{
        'replyContent': content,
        'quotedMessageId': quotedMessageId?.trim() ?? '',
        'quotedContent': quotedContent ?? '',
        'quotedSenderName': quotedSenderName ?? '',
      },
      if (atUserIds != null && atUserIds.isNotEmpty) 'atUserIds': atUserIds,
      if (mentions != null && mentions.isNotEmpty) 'mentions': mentions,
    };
    final envelope = <String, Object?>{
      'header': {
        'messageId': numericMessageId,
        'messageType': resolvedMessageType,
        'chatId': chatId,
        'clientMessageId': clientMessageId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'receiverId': ?receiverId,
        'groupId': ?groupId,
      },
      'body': body,
    };

    final ack = await _socketClient.sendEnvelopeWithAck(
      envelope,
      clientMessageId: clientMessageId,
      messageId: numericMessageId,
      requireAuthenticated: true,
    );

    // 检查 ACK 是否表示发送成功（兼容标准 ACK 及服务端 TextMessageProcessor / QuoteReplyMessageProcessor 原样回推确认）
    final header = ack['header'] as Map<String, dynamic>?;
    final ackMsgType = header?['messageType'];
    final isEchoAck =
        ackMsgType == SocketMessageType.text ||
        ackMsgType?.toString() == '${SocketMessageType.text}' ||
        ackMsgType == SocketMessageType.quoteReply ||
        ackMsgType?.toString() == '${SocketMessageType.quoteReply}';
    final success =
        isEchoAck || header?['success'] == true || header?['code'] == 0;
    if (!success) {
      final errorMsg = header?['message']?.toString() ?? '发送失败';
      throw StateError('[WebSocket] send message ack error: $errorMsg');
    }

    final resolvedMessageId = header?['messageId']?.toString().trim();
    final rawSeq = header?['sequence'];
    final resolvedSequence =
        rawSeq != null && rawSeq.toString().trim() != '0'
        ? rawSeq.toString().trim()
        : null;

    return (
      clientMessageId: clientMessageId,
      messageId: (resolvedMessageId != null && resolvedMessageId.isNotEmpty)
          ? resolvedMessageId
          : numericMessageId,
      sequence: resolvedSequence,
    );
  }

  Future<bool> sendReadReceiptIfConnected({
    required String senderId,
    required String receiverId,
    required String tenantId,
    required List<String> messageIds,
  }) {
    final normalizedIds = messageIds
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty && item != '0')
        .toList(growable: false);
    if (senderId.trim().isEmpty ||
        receiverId.trim().isEmpty ||
        tenantId.trim().isEmpty ||
        normalizedIds.isEmpty) {
      return Future.value(false);
    }
    return _socketClient.sendEnvelope({
      'header': {
        'messageId': DateTime.now().microsecondsSinceEpoch.toString(),
        'messageType': SocketMessageType.readReceipt,
        'senderId': senderId,
        'receiverId': receiverId,
        'groupId': '0',
        'tenantId': tenantId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
      'body': {
        'messageIds': normalizedIds,
      },
    }, requireAuthenticated: true);
  }

  Future<bool> sendTypingIfConnected({
    required String senderId,
    required String receiverId,
    required String groupId,
    required String tenantId,
    required String senderName,
  }) {
    if (senderId.trim().isEmpty || tenantId.trim().isEmpty) {
      return Future.value(false);
    }
    return _socketClient.sendEnvelope({
      'header': {
        'messageId': DateTime.now().microsecondsSinceEpoch.toString(),
        'messageType': SocketMessageType.typing,
        'senderId': senderId,
        'receiverId': receiverId,
        'groupId': groupId,
        'tenantId': tenantId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
      'body': {
        'targetUserId': int.tryParse(receiverId.trim()) ?? 0,
        'groupId': int.tryParse(groupId.trim()) ?? 0,
        'isTyping': true,
        'senderName': senderName,
      },
    }, requireAuthenticated: true);
  }
}
