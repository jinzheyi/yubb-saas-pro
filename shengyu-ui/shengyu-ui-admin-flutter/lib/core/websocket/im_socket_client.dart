import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session.dart';
import 'package:shengyu_ui_admin_im/core/network/network_monitor_service.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_envelope.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_event.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_auth_payload_builder.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_event_types.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_inbound_mapper.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_message_dispatcher.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_message_type.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_state.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

final socketMessageDispatcherProvider = Provider<SocketMessageDispatcher>((
  ref,
) {
  final dispatcher = SocketMessageDispatcher();
  ref.onDispose(dispatcher.dispose);
  return dispatcher;
});

final imSocketClientProvider = Provider<ImSocketClient>((ref) {
  final client = ImSocketClient(
    dispatcher: ref.read(socketMessageDispatcherProvider),
    socketUrl: AppConfig.socketUrl,
    socketUrlResolver: () => AppConfig.socketUrl,
    authPayloadBuilder: SocketAuthPayloadBuilder(),
  );
  var lastNetworkStatus = NetworkMonitorService().currentStatus;
  final netSub = NetworkMonitorService().statusStream.listen((status) {
    final wasOffline = lastNetworkStatus == NetworkStatus.none;
    lastNetworkStatus = status;
    if (status == NetworkStatus.wifi || status == NetworkStatus.mobile) {
      if (wasOffline ||
          client.state == ImSocketConnectionState.reconnectWaiting ||
          client.state == ImSocketConnectionState.disconnected) {
        unawaited(client.reconnect());
      }
    }
  });
  ref.onDispose(() {
    netSub.cancel();
    client.dispose();
  });
  return client;
});

/// WebSocket 连接状态 Provider（先推送当前快照，再订阅后续变更）
final socketConnectionStateProvider = StreamProvider<ImSocketConnectionState>((
  ref,
) async* {
  final client = ref.watch(imSocketClientProvider);
  yield client.state;
  yield* client.states;
});

/// 当前重连次数 Provider（先推送当前快照，再订阅后续变更）
final socketReconnectAttemptsProvider = StreamProvider<int>((ref) async* {
  final client = ref.watch(imSocketClientProvider);
  yield client.reconnectAttempts;
  yield* client.reconnectAttemptsStream;
});

/// 最大重连次数 Provider
final socketMaxReconnectAttemptsProvider = Provider<int>((ref) {
  return AppConfig.socketMaxReconnectAttempts;
});

typedef SocketChannelFactory = WebSocketChannel Function(Uri uri);

class ImSocketClient {
  ImSocketClient({
    required SocketMessageDispatcher dispatcher,
    required String socketUrl,
    String Function()? socketUrlResolver,
    required SocketAuthPayloadBuilder authPayloadBuilder,
    SocketChannelFactory? channelFactory,
  }) : _dispatcher = dispatcher,
       _socketUrl = socketUrl,
       _socketUrlResolver = socketUrlResolver,
       _authPayloadBuilder = authPayloadBuilder,
       _inboundMapper = const SocketInboundMapper(),
       _channelFactory = channelFactory ?? WebSocketChannel.connect;

  final SocketMessageDispatcher _dispatcher;
  final String _socketUrl;
  final String Function()? _socketUrlResolver;
  final SocketAuthPayloadBuilder _authPayloadBuilder;
  final SocketInboundMapper _inboundMapper;
  final SocketChannelFactory _channelFactory;
  final StreamController<ImSocketConnectionState> _stateController =
      StreamController<ImSocketConnectionState>.broadcast();
  final StreamController<int> _reconnectAttemptsController =
      StreamController<int>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _channelSubscription;
  Timer? _heartbeatTimer;
  Timer? _heartbeatTimeoutTimer;
  Timer? _reconnectTimer;
  Completer<void>? _reconnectDelayCompleter;
  Future<void>? _reconnectFuture;
  Future<void>? _connectFuture;
  Future<void>? _authFuture;
  Completer<void>? _probeCompleter;
  Completer<void>? _authCompleter;
  AuthSession? _activeSession;

  ImSocketConnectionState _state = ImSocketConnectionState.disconnected;
  bool _manualDisconnect = false;
  bool _allowReconnect = true;
  bool _disposed = false;
  int _reconnectAttempts = 0;
  int _connectionEpoch = 0;

  // ACK tracking: pending requests keyed by clientMessageId
  final Map<String, Completer<Map<String, dynamic>>> _pendingAcks =
      <String, Completer<Map<String, dynamic>>>{};
  // 服务端回推确认索引：messageId -> clientMessageId
  final Map<String, String> _pendingAckMessageIds = <String, String>{};

  int get reconnectAttempts => _reconnectAttempts;
  Stream<int> get reconnectAttemptsStream => _reconnectAttemptsController.stream;

  void _emitReconnectAttempts() {
    if (!_reconnectAttemptsController.isClosed) {
      _reconnectAttemptsController.add(_reconnectAttempts);
    }
  }

  Stream<ImSocketEvent> get events => _dispatcher.stream;
  Stream<ImSocketConnectionState> get states => _stateController.stream;
  ImSocketConnectionState get state => _state;
  bool get canSendBusinessMessage =>
      _channel != null && _state == ImSocketConnectionState.connected;

  Future<void> connect() async {
    if (_disposed) {
      return;
    }
    final inflight = _connectFuture;
    if (inflight != null) {
      return inflight;
    }
    if (_channel != null &&
        (_state == ImSocketConnectionState.connected ||
            _state == ImSocketConnectionState.connecting ||
            _state == ImSocketConnectionState.authenticating ||
            _state == ImSocketConnectionState.reauthenticating)) {
      return;
    }

    final completer = Completer<void>();
    _connectFuture = completer.future;
    try {
      _manualDisconnect = false;
      _allowReconnect = true;
      await _closeChannel();
      if (AppConfig.isLocalEnv) {
        await AppConfig.refreshLocalHost();
      }
      final resolvedSocketUrl = _socketUrlResolver?.call() ?? _socketUrl;
      final epoch = ++_connectionEpoch;
      _setState(ImSocketConnectionState.connecting);
      _dispatcher.dispatch(
        ImSocketEvent(
          type: SocketEventTypes.connectRequested,
          payload: {'socketUrl': resolvedSocketUrl},
        ),
      );
      final channel = _channelFactory(Uri.parse(resolvedSocketUrl));
      _channel = channel;

      // ===== 企业级：等待 WebSocket ready，并加超时保护防止断网恢复期间底层 Socket 无限挂起 =====
      try {
        await channel.ready.timeout(const Duration(seconds: 8));
      } catch (error) {
        if (identical(_channel, channel)) {
          _channel = null;
        }
        unawaited(channel.sink.close().catchError((_) {}));
        rethrow;
      }

      if (_disposed || _manualDisconnect || epoch != _connectionEpoch) {
        if (identical(_channel, channel)) {
          _channel = null;
        }
        unawaited(channel.sink.close().catchError((_) {}));
        return;
      }

      _channelSubscription = channel.stream.listen(
        (data) {
          if (epoch == _connectionEpoch) {
            _handleInboundFrame(data);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (epoch == _connectionEpoch) {
            _handleTransportError(error, stackTrace);
          }
        },
        onDone: () {
          if (epoch == _connectionEpoch) {
            _handleTransportClosed();
          }
        },
        cancelOnError: true,
      );
      _dispatcher.dispatch(
        const ImSocketEvent(type: SocketEventTypes.connected),
      );
    } finally {
      _connectFuture = null;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  Future<void> disconnect() async {
    _connectionEpoch++;
    _manualDisconnect = true;
    _allowReconnect = false;
    _activeSession = null;
    _reconnectAttempts = 0;
    _emitReconnectAttempts();
    _cancelReconnectTimer();
    _clearHeartbeatTimers();
    _completeAuthWithError(StateError('Socket disconnected'));
    _failAllPendingAcks(StateError('Socket disconnected'));
    await _closeChannel();
    _setState(ImSocketConnectionState.disconnected);
    _dispatcher.dispatch(
      const ImSocketEvent(type: SocketEventTypes.disconnected),
    );
  }

  Future<void> auth(AuthSession session) async {
    if (session.accessToken.isEmpty || _disposed) {
      return;
    }
    final inflight = _authFuture;
    if (inflight != null) {
      return inflight;
    }

    final completer = Completer<void>();
    _authFuture = completer.future;
    try {
      _activeSession = session;
      if (_channel == null) {
        await connect();
      }
      if (_channel == null || _disposed || _manualDisconnect) {
        return;
      }
      _setState(ImSocketConnectionState.probing);
      _probeCompleter = Completer<void>();
      _sendEnvelope(_authPayloadBuilder.buildProbeEnvelope(session));
      await _awaitProbeResult();
      if (_channel == null || _disposed || _manualDisconnect) {
        return;
      }
      _setState(ImSocketConnectionState.authenticating);
      _authCompleter = Completer<void>();
      _dispatcher.dispatch(
        ImSocketEvent(
          type: SocketEventTypes.authRequested,
          payload: _authPayloadBuilder.buildAuthEnvelope(session),
        ),
      );
      _sendEnvelope(_authPayloadBuilder.buildAuthEnvelope(session));
      await _awaitAuthResult();
    } finally {
      _authFuture = null;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  void handleAuthResponse({
    required bool success,
    int code = 0,
    String message = '',
  }) {
    if (success) {
      _reconnectAttempts = 0;
      _emitReconnectAttempts();
      _clearHeartbeatTimeout();
      _startHeartbeat();
      _completeAuthSuccessfully();
      _dispatcher.dispatch(
        const ImSocketEvent(type: SocketEventTypes.authSucceeded),
      );
      _setState(ImSocketConnectionState.connected);
      return;
    }

    _clearHeartbeatTimers();
    _completeAuthWithError(
      StateError(message.isEmpty ? 'Socket auth failed' : message),
    );
    _dispatcher.dispatch(
      ImSocketEvent(
        type: SocketEventTypes.authFailed,
        payload: {'code': code, 'message': message},
      ),
    );
    if (code == 401) {
      _dispatcher.dispatch(
        ImSocketEvent(
          type: SocketEventTypes.sessionReauthRequired,
          payload: {'message': message},
        ),
      );
    } else if (code == 400 || code == 403) {
      _dispatcher.dispatch(
        ImSocketEvent(
          type: SocketEventTypes.sessionInvalidated,
          payload: {'message': message},
        ),
      );
    }
    _setState(ImSocketConnectionState.invalidated);
  }

  void handleCloseMessage({
    required String action,
    String message = '',
    Map<String, Object?> payload = const <String, Object?>{},
  }) {
    _clearHeartbeatTimers();
    _dispatcher.dispatch(
      ImSocketEvent(
        type: SocketEventTypes.closeByServer,
        payload: {'action': action, 'message': message, ...payload},
      ),
    );

    switch (action) {
      case 'REAUTH_REQUIRED':
        _allowReconnect = false;
        _dispatcher.dispatch(
          ImSocketEvent(
            type: SocketEventTypes.sessionReauthRequired,
            payload: {'message': message, ...payload},
          ),
        );
        _setState(ImSocketConnectionState.invalidated);
        break;
      case 'KICKED':
        _allowReconnect = false;
        _dispatcher.dispatch(
          ImSocketEvent(
            type: SocketEventTypes.sessionKicked,
            payload: {'message': message, ...payload},
          ),
        );
        _setState(ImSocketConnectionState.invalidated);
        break;
      case 'LOGOUT':
        _allowReconnect = false;
        _dispatcher.dispatch(
          ImSocketEvent(
            type: SocketEventTypes.sessionLoggedOut,
            payload: {'message': message, ...payload},
          ),
        );
        _setState(ImSocketConnectionState.invalidated);
        break;
      case 'REVOKED':
        _allowReconnect = false;
        _dispatcher.dispatch(
          ImSocketEvent(
            type: SocketEventTypes.sessionRevoked,
            payload: {'message': message, ...payload},
          ),
        );
        _setState(ImSocketConnectionState.invalidated);
        break;
      default:
        _setState(
          _allowReconnect
              ? ImSocketConnectionState.reconnectWaiting
              : ImSocketConnectionState.disconnected,
        );
        break;
    }
  }

  void emitConversationHint({required String chatId}) {
    _dispatcher.dispatch(
      ImSocketEvent(type: SocketEventTypes.conversationHint, chatId: chatId),
    );
  }

  void emitMessageReceived({
    required String chatId,
    required Map<String, Object?> payload,
  }) {
    _dispatcher.dispatch(
      ImSocketEvent(
        type: SocketEventTypes.messageReceived,
        chatId: chatId,
        messageId: payload['messageId']?.toString(),
        payload: payload,
      ),
    );
  }

  void emitReadReceiptChanged({
    required String chatId,
    required String messageId,
  }) {
    _dispatcher.dispatch(
      ImSocketEvent(
        type: SocketEventTypes.readReceiptChanged,
        chatId: chatId,
        messageId: messageId,
      ),
    );
  }

  void notifyHeartbeatTimeout() {
    if (_disposed || _manualDisconnect) {
      return;
    }
    _clearHeartbeatTimers();
    _failAllPendingAcks(TimeoutException('Socket heartbeat timeout'));
    unawaited(_closeChannel());
    _dispatcher.dispatch(
      const ImSocketEvent(type: SocketEventTypes.heartbeatTimeout),
    );
    _setState(ImSocketConnectionState.reconnectWaiting);
    unawaited(_scheduleReconnect());
  }

  void handleInboundJson(Map<String, dynamic> json) {
    _clearHeartbeatTimeout();
    final header = json['header'];
    if (header is Map<String, dynamic>) {
      final mt = (header['messageType'] as num?)?.toInt();
      if (mt == SocketMessageType.probeResp) {
        _completeProbeSuccessfully();
        return;
      }
    }
    // 尝试解析为 ACK 响应
    if (_tryResolveAck(json)) {
      return;
    }
    final envelope = SocketEnvelope.fromJson(json);
    final events = _inboundMapper.map(envelope);
    for (final event in events) {
      _dispatchMappedEvent(event);
    }
  }

  bool _tryResolveAck(Map<String, dynamic> json) {
    final header = json['header'];
    if (header is! Map<String, dynamic>) {
      return false;
    }
    final ackType = header['ackType']?.toString().trim().toUpperCase() ?? '';
    final isStandardAck = ackType == 'MSG_SEND_ACK' || ackType == 'ACK';

    if (isStandardAck) {
      final clientMessageId =
          (header['clientMessageId'] ?? json['clientMessageId'])
              ?.toString()
              .trim() ??
          '';
      if (clientMessageId.isEmpty) {
        return false;
      }
      final completer = _pendingAcks.remove(clientMessageId);
      if (completer != null && !completer.isCompleted) {
        completer.complete(json);
        return true;
      }
      return false;
    }

    // 兼容服务端 TextMessageProcessor 原样回推给发送者的确认帧（messageType=100, header.messageId 匹配）
    final incomingMessageId = header['messageId']?.toString().trim() ?? '';
    if (incomingMessageId.isNotEmpty) {
      final mappedClientId = _pendingAckMessageIds.remove(incomingMessageId);
      if (mappedClientId != null) {
        final completer = _pendingAcks.remove(mappedClientId);
        if (completer != null && !completer.isCompleted) {
          completer.complete(json);
          return true;
        }
      }
    }
    return false;
  }

  bool handleInboundRaw(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) {
        return false;
      }
      handleInboundJson(json);
      return true;
    } on FormatException {
      return false;
    }
  }

  Future<void> reauth(AuthSession session) async {
    if (session.accessToken.isEmpty) {
      return;
    }
    _activeSession = session;
    _setState(ImSocketConnectionState.reauthenticating);
    _dispatcher.dispatch(
      const ImSocketEvent(type: SocketEventTypes.tokenRefreshed),
    );
    _authCompleter = Completer<void>();
    _sendEnvelope(_authPayloadBuilder.buildAuthEnvelope(session));
    await _awaitAuthResult();
  }

  Future<void> reconnect({bool force = false, AuthSession? sessionOverride}) async {
    if (_disposed) {
      return;
    }
    if (!force && (_manualDisconnect || !_allowReconnect)) {
      return;
    }
    if (!force &&
        _channel != null &&
        (_state == ImSocketConnectionState.connected ||
            _state == ImSocketConnectionState.connecting ||
            _state == ImSocketConnectionState.authenticating ||
            _state == ImSocketConnectionState.reauthenticating)) {
      return;
    }
    final session = sessionOverride ?? _activeSession;
    if (session == null || !session.isAuthenticated) {
      return;
    }
    _activeSession = session;
    if (force) {
      _manualDisconnect = false;
      _allowReconnect = true;
      _connectionEpoch++;
      _clearHeartbeatTimers();
      _completeAuthWithError(StateError('Socket reconnecting'));
      await _closeChannel();
    }
    // 取消正在等待的退避定时器，并重置重连计数，确保网络恢复后立即重连
    _cancelReconnectTimer();
    final delayCompleter = _reconnectDelayCompleter;
    if (delayCompleter != null && !delayCompleter.isCompleted) {
      delayCompleter.complete();
    }
    _reconnectAttempts = 0;
    _emitReconnectAttempts();
    await _scheduleReconnect(immediate: true);
  }

  /// 暂停心跳定时器（进入后台时调用，防止系统冻结定时器后回前台瞬间误判超时）
  void pauseHeartbeat() {
    _clearHeartbeatTimers();
  }

  /// 恢复心跳并立即发送一次探活包
  void resumeHeartbeat() {
    if (_disposed || _manualDisconnect || _channel == null) {
      return;
    }
    if (_state != ImSocketConnectionState.connected) {
      return;
    }
    _startHeartbeat(sendImmediately: true);
  }

  Future<bool> sendEnvelope(
    Map<String, Object?> envelope, {
    bool requireAuthenticated = true,
  }) async {
    if (_channel == null) {
      return false;
    }
    if (requireAuthenticated && _state != ImSocketConnectionState.connected) {
      return false;
    }
    _sendEnvelope(envelope);
    return true;
  }

  /// 发送消息并等待服务端确认（ACK）。
  /// [clientMessageId] 用于关联请求与响应，[timeout] 控制最长等待时间。
  /// 成功返回 ACK payload，超时或失败则抛出异常。
  Future<Map<String, dynamic>> sendEnvelopeWithAck(
    Map<String, Object?> envelope, {
    required String clientMessageId,
    String? messageId,
    bool requireAuthenticated = true,
    Duration? timeout,
  }) async {
    if (_channel == null) {
      throw StateError('Socket channel is not connected');
    }
    if (requireAuthenticated && _state != ImSocketConnectionState.connected) {
      throw StateError('Socket is not authenticated');
    }
    final completer = Completer<Map<String, dynamic>>();
    _pendingAcks[clientMessageId] = completer;
    final trimmedMessageId = messageId?.trim() ?? '';
    if (trimmedMessageId.isNotEmpty) {
      _pendingAckMessageIds[trimmedMessageId] = clientMessageId;
    }
    try {
      _sendEnvelope(envelope);
      final deadline = timeout ?? AppConfig.socketAuthTimeout;
      return await completer.future.timeout(deadline);
    } finally {
      _pendingAcks.remove(clientMessageId);
      if (trimmedMessageId.isNotEmpty) {
        _pendingAckMessageIds.remove(trimmedMessageId);
      }
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _manualDisconnect = true;
    _allowReconnect = false;
    _cancelReconnectTimer();
    _clearHeartbeatTimers();
    _completeAuthWithError(StateError('Socket disposed'));
    _failAllPendingAcks(StateError('Socket disposed'));
    await _closeChannel();
    await _stateController.close();
    await _reconnectAttemptsController.close();
  }

  void _setState(ImSocketConnectionState nextState) {
    _state = nextState;
    if (!_stateController.isClosed) {
      _stateController.add(nextState);
    }
  }

  void _dispatchMappedEvent(ImSocketEvent event) {
    switch (event.type) {
      case SocketEventTypes.authSucceeded:
        handleAuthResponse(success: true);
        break;
      case SocketEventTypes.authFailed:
        handleAuthResponse(
          success: false,
          code: (event.payload['code'] as num?)?.toInt() ?? 0,
          message: event.payload['message']?.toString() ?? '',
        );
        break;
      case SocketEventTypes.closeByServer:
        handleCloseMessage(
          action: event.payload['action']?.toString() ?? '',
          message: event.payload['message']?.toString() ?? '',
          payload: event.payload,
        );
        break;
      default:
        _dispatcher.dispatch(event);
        break;
    }
  }

  Future<void> _awaitProbeResult() async {
    final completer = _probeCompleter;
    if (completer == null) {
      return;
    }
    try {
      await completer.future.timeout(AppConfig.socketAuthTimeout);
    } on TimeoutException {
      final err = TimeoutException(
        'Socket probe timeout',
        AppConfig.socketAuthTimeout,
      );
      _completeProbeWithError(err);
      throw err;
    }
  }

  Future<void> _awaitAuthResult() async {
    final completer = _authCompleter;
    if (completer == null) {
      return;
    }
    try {
      await completer.future.timeout(AppConfig.socketAuthTimeout);
    } on TimeoutException {
      final err = TimeoutException(
        'Socket auth timeout',
        AppConfig.socketAuthTimeout,
      );
      _completeAuthWithError(err);
      throw err;
    }
  }

  void _handleInboundFrame(Object? data) {
    if (data is String) {
      handleInboundRaw(data);
      return;
    }
    if (data is List<int>) {
      handleInboundRaw(utf8.decode(data));
    }
  }

  void _handleTransportError(Object error, StackTrace stackTrace) {
    debugPrint('[ImSocketClient] transport error: $error');
    _clearHeartbeatTimers();
    _completeAuthWithError(error);
    _failAllPendingAcks(error);
    _setState(ImSocketConnectionState.reconnectWaiting);
    unawaited(_scheduleReconnect());
  }

  void _handleTransportClosed() {
    debugPrint(
      '[ImSocketClient] transport closed (state=$_state, manual=$_manualDisconnect, closeCode=${_channel?.closeCode}, reason=${_channel?.closeReason})',
    );
    _clearHeartbeatTimers();
    if (_authCompleter != null) {
      _completeAuthWithError(StateError('Socket transport closed'));
    }
    _failAllPendingAcks(StateError('Socket transport closed'));
    if (_manualDisconnect || _disposed) {
      return;
    }
    _setState(ImSocketConnectionState.reconnectWaiting);
    unawaited(_scheduleReconnect());
  }

  Future<void> _scheduleReconnect({bool immediate = false}) async {
    if (!_allowReconnect || _disposed || _manualDisconnect) {
      return;
    }
    final session = _activeSession;
    if (session == null || !session.isAuthenticated) {
      return;
    }
    final inflight = _reconnectFuture;
    if (inflight != null) {
      return inflight;
    }

    final completer = Completer<void>();
    _reconnectFuture = completer.future;
    try {
      final delay = immediate
          ? Duration.zero
          : _nextReconnectDelay(++_reconnectAttempts);
      _emitReconnectAttempts();
      if (_reconnectAttempts > AppConfig.socketMaxReconnectAttempts &&
          !immediate) {
        _setState(ImSocketConnectionState.disconnected);
        return;
      }
      if (immediate) {
        _setState(ImSocketConnectionState.connecting);
      } else {
        _setState(ImSocketConnectionState.reconnectWaiting);
        _dispatcher.dispatch(
          const ImSocketEvent(type: SocketEventTypes.reconnecting),
        );
      }
      if (delay > Duration.zero) {
        await _waitReconnectDelay(delay);
      }
      if (_disposed || _manualDisconnect || !_allowReconnect) {
        return;
      }
      try {
        await connect();
      } catch (e) {
        // 连接失败（如 WebSocket 握手失败），记录日志并安排下一次重连
        debugPrint('[ImSocketClient] Reconnect attempt $_reconnectAttempts failed: $e');
        if (_reconnectAttempts < AppConfig.socketMaxReconnectAttempts) {
          _reconnectFuture = null;
          if (!completer.isCompleted) {
            completer.complete();
          }
          unawaited(_scheduleReconnect());
        } else {
          _setState(ImSocketConnectionState.disconnected);
        }
        return;
      }
      try {
        await auth(session);
      } catch (e) {
        debugPrint('[ImSocketClient] Reconnect auth failed: $e');
        if (_allowReconnect &&
            !_disposed &&
            !_manualDisconnect &&
            _state != ImSocketConnectionState.invalidated &&
            _reconnectAttempts < AppConfig.socketMaxReconnectAttempts) {
          _reconnectFuture = null;
          if (!completer.isCompleted) {
            completer.complete();
          }
          unawaited(_scheduleReconnect());
        }
      }
    } finally {
      _reconnectFuture = null;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  static final math.Random _jitterRandom = math.Random();

  Duration _nextReconnectDelay(int attempt) {
    final base = AppConfig.socketReconnectBaseDelay.inMilliseconds;
    final max = AppConfig.socketReconnectMaxDelay.inMilliseconds;
    final exponent = attempt <= 1 ? 0 : attempt - 1;
    final next = base * (1 << exponent.clamp(0, 10));
    final capped = next > max ? max : next;
    // 添加 ±20% 随机抖动，防止服务端重启或网络恢复时海量客户端同时重连产生惊群效应
    final jitterFactor = 0.8 + (_jitterRandom.nextDouble() * 0.4);
    final millis = (capped * jitterFactor).round().clamp(100, max);
    return Duration(milliseconds: millis);
  }

  Future<void> _waitReconnectDelay(Duration delay) {
    final completer = Completer<void>();
    _reconnectDelayCompleter = completer;
    _cancelReconnectTimer();
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    return completer.future.whenComplete(() {
      if (identical(_reconnectDelayCompleter, completer)) {
        _reconnectDelayCompleter = null;
      }
    });
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    final completer = _reconnectDelayCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _reconnectDelayCompleter = null;
  }

  void _startHeartbeat({bool sendImmediately = false}) {
    _clearHeartbeatTimers();
    void sendPing() {
      if (_disposed || _channel == null) {
        _clearHeartbeatTimers();
        return;
      }
      try {
        _sendEnvelope(_authPayloadBuilder.buildHeartbeatEnvelope());
      } catch (_) {
        notifyHeartbeatTimeout();
        return;
      }
      _heartbeatTimeoutTimer?.cancel();
      _heartbeatTimeoutTimer = Timer(
        AppConfig.socketHeartbeatTimeout,
        notifyHeartbeatTimeout,
      );
    }

    if (sendImmediately) {
      sendPing();
    }
    _heartbeatTimer = Timer.periodic(
      AppConfig.socketHeartbeatInterval,
      (_) => sendPing(),
    );
  }

  void _clearHeartbeatTimers() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _clearHeartbeatTimeout();
  }

  void _clearHeartbeatTimeout() {
    _heartbeatTimeoutTimer?.cancel();
    _heartbeatTimeoutTimer = null;
  }

  Future<void> _closeChannel() async {
    final subscription = _channelSubscription;
    _channelSubscription = null;
    final channel = _channel;
    _channel = null;
    try {
      await subscription?.cancel();
    } catch (_) {}
    try {
      await channel?.sink.close();
    } catch (_) {}
  }

  void _sendEnvelope(Map<String, Object?> envelope) {
    final channel = _channel;
    if (channel == null) {
      throw StateError('Socket channel is not connected');
    }
    channel.sink.add(jsonEncode(envelope));
  }

  void _completeProbeSuccessfully() {
    final completer = _probeCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _probeCompleter = null;
  }

  void _completeProbeWithError(Object error) {
    final completer = _probeCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(error);
    }
    _probeCompleter = null;
  }

  void _completeAuthSuccessfully() {
    final completer = _authCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _authCompleter = null;
  }

  void _completeAuthWithError(Object error) {
    _completeProbeWithError(error);
    final completer = _authCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(error);
    }
    _authCompleter = null;
  }

  void _failAllPendingAcks(Object error) {
    final pending = Map<String, Completer<Map<String, dynamic>>>.from(_pendingAcks);
    _pendingAcks.clear();
    _pendingAckMessageIds.clear();
    for (final completer in pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
    }
  }
}
