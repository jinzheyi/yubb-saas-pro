import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_envelope.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_event_types.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_header.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_inbound_mapper.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_message_type.dart';

void main() {
  const mapper = SocketInboundMapper();

  test('quoteReply maps quote payload into messageReceived and conversationHint', () {
    final envelope = SocketEnvelope(
      header: const SocketHeader(
        messageId: '9001',
        messageType: SocketMessageType.quoteReply,
        chatId: 'c_100',
        senderId: 'u_2',
        senderNickname: '张三',
        sequence: '42',
        extra: '{"clientMessageId":"cli-9001","quoteMessageId":"8999"}',
      ),
      body: const <String, Object?>{
        'content': '收到，已处理',
        'quoteContent': '请核对下合同',
        'quoteSenderName': '李四',
      },
    );

    final events = mapper.map(envelope);
    expect(events, hasLength(2));
    expect(events[0].type, SocketEventTypes.messageReceived);
    expect(events[0].payload['clientMessageId'], 'cli-9001');
    expect(events[0].payload['quoteMessageId'], '8999');
    expect(events[0].payload['quoteContent'], '请核对下合同');
    expect(events[1].type, SocketEventTypes.conversationHint);
    expect(events[1].chatId, 'c_100');
  });

  test('close message emits single closeByServer event without duplicate kick events', () {
    final envelope = SocketEnvelope(
      header: const SocketHeader(
        messageId: 'close-1',
        messageType: SocketMessageType.close,
        extra: '{"action":"KICKED","message":"您的账号在其他设备登录"}',
      ),
      body: const <String, Object?>{
        'action': 'KICKED',
      },
    );

    final events = mapper.map(envelope);
    expect(events, hasLength(1));
    expect(events.single.type, SocketEventTypes.closeByServer);
    expect(events.single.payload['action'], 'KICKED');
    expect(events.single.payload['message'], '您的账号在其他设备登录');
  });
}
