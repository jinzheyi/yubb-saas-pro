import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_auth_payload_builder.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_message_dispatcher.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_message_type.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_session_coordinator.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_state.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeWebSocketSink implements WebSocketSink {
  _FakeWebSocketSink(this._controller, this._onClose);

  final StreamController<dynamic> _controller;
  final Future<void> Function() _onClose;

  @override
  void add(dynamic data) => _controller.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _controller.addError(error, stackTrace);

  @override
  Future addStream(Stream stream) => _controller.addStream(stream);

  @override
  Future close([int? closeCode, String? closeReason]) async {
    await _onClose();
    await _controller.close();
  }

  @override
  Future get done => _controller.done;
}

class _FakeWebSocketChannel extends StreamChannelMixin<dynamic>
    implements WebSocketChannel {
  _FakeWebSocketChannel({this.autoRespondAuth = true}) {
    _outboundController.stream.listen((raw) {
      sentFrames.add(raw.toString());
      final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final header = decoded['header'] as Map<String, dynamic>;
      final type = header['messageType'] as int?;
      if (autoRespondAuth && type == SocketMessageType.probe) {
        inboundController.add(
          jsonEncode({
            'header': {
              'messageId': 'probe-${DateTime.now().microsecondsSinceEpoch}',
              'messageType': SocketMessageType.probeResp,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            },
            'body': {'version': 1, 'codec': 'json'},
          }),
        );
      } else if (autoRespondAuth && type == SocketMessageType.authReq) {
        inboundController.add(
          jsonEncode({
            'header': {
              'messageId': 'resp-${DateTime.now().microsecondsSinceEpoch}',
              'messageType': SocketMessageType.authResp,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            },
            'body': {'success': true, 'code': 0, 'message': 'ok'},
          }),
        );
      }
    });
  }

  final bool autoRespondAuth;
  final StreamController<dynamic> inboundController =
      StreamController<dynamic>.broadcast();
  final StreamController<dynamic> _outboundController =
      StreamController<dynamic>();
  final List<String> sentFrames = <String>[];
  bool closed = false;

  @override
  Stream<dynamic> get stream => inboundController.stream;

  @override
  late final WebSocketSink sink = _FakeWebSocketSink(_outboundController, () async {
    closed = true;
    if (!inboundController.isClosed) {
      await inboundController.close();
    }
  });

  @override
  Future<void> get ready => Future<void>.value();

  @override
  int? get closeCode => closed ? 1000 : null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;
}

AuthSession _buildSession({String token = 'tok-1'}) {
  return AuthSession(
    accessToken: token,
    refreshToken: 'ref-1',
    userId: '2038793697430458369',
    tenantId: '2038793695253614593',
    deviceType: 3,
    deviceId: 'dev-1',
    deviceName: 'Pixel',
    clientVersion: '1.0.0',
    locale: 'zh-CN',
  );
}

void main() {
  test('concurrent auth calls coalesce into a single PROBE + AUTH handshake', () async {
    final channels = <_FakeWebSocketChannel>[];
    final dispatcher = SocketMessageDispatcher();
    final client = ImSocketClient(
      dispatcher: dispatcher,
      socketUrl: 'wss://example.com/ws',
      authPayloadBuilder: SocketAuthPayloadBuilder(),
      channelFactory: (_) {
        final ch = _FakeWebSocketChannel();
        channels.add(ch);
        return ch;
      },
    );

    final session = _buildSession();
    await client.connect();
    await Future.wait([
      client.auth(session),
      client.auth(session),
      client.auth(session),
    ]);

    expect(channels.length, 1);
    expect(channels.first.sentFrames.length, 2);
    expect(client.state, ImSocketConnectionState.connected);

    await client.dispose();
    dispatcher.dispose();
  });

  test('forceReconnect does not flash disconnected state and ignores stale channel close', () async {
    final channels = <_FakeWebSocketChannel>[];
    final dispatcher = SocketMessageDispatcher();
    final client = ImSocketClient(
      dispatcher: dispatcher,
      socketUrl: 'wss://example.com/ws',
      authPayloadBuilder: SocketAuthPayloadBuilder(),
      channelFactory: (_) {
        final ch = _FakeWebSocketChannel();
        channels.add(ch);
        return ch;
      },
    );

    final states = <ImSocketConnectionState>[];
    final sub = client.states.listen(states.add);

    final coordinator = SocketSessionCoordinator(client);
    final session = _buildSession();
    coordinator.onSessionChanged(AuthSession.anonymous(), session);
    await coordinator.waitForIdle();
    expect(client.state, ImSocketConnectionState.connected);

    states.clear();
    coordinator.forceReconnect();
    await coordinator.waitForIdle();

    expect(client.state, ImSocketConnectionState.connected);
    expect(channels.length, 2);
    expect(states.contains(ImSocketConnectionState.disconnected), isFalse);

    await sub.cancel();
    await client.dispose();
    dispatcher.dispose();
  });
}
