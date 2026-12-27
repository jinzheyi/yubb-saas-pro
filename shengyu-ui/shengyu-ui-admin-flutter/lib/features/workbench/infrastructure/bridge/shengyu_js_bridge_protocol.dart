/// [H5 / 第三方微应用扩展骨架预留] 圣钰标准 JSBridge 协议与安全守卫契约。
///
/// 首期不启用第三方 H5 业务调用；后期接入租户自建 H5 或 ISV 微应用时，
/// 仅需将此注册表挂载至 WebView 的 JavaScriptChannel('ShengyuBridge') 并注册具体 Handler 即可。
abstract final class ShengyuJsBridgeMethods {
  static const authGetAuthCode = 'auth.getAuthCode';
  static const bizContactPick = 'biz.contact.pick';
  static const deviceScanQrCode = 'device.scanQrCode';
  static const bizFilePreview = 'biz.file.preview';
  static const bizChatOpen = 'biz.chat.open';
  static const uiSetTitle = 'ui.setTitle';
  static const uiClose = 'ui.close';
}

class JsBridgeRequest {
  const JsBridgeRequest({
    required this.callId,
    required this.method,
    this.params = const {},
    this.origin,
  });

  final String callId;
  final String method;
  final Map<String, dynamic> params;
  final String? origin;

  factory JsBridgeRequest.fromJson(Map<String, dynamic> json, {String? origin}) {
    return JsBridgeRequest(
      callId: (json['callId'] ?? '').toString(),
      method: (json['method'] ?? '').toString(),
      params: json['params'] is Map
          ? Map<String, dynamic>.from(json['params'] as Map)
          : const {},
      origin: origin,
    );
  }
}

class JsBridgeResponse {
  const JsBridgeResponse({
    required this.callId,
    required this.code,
    this.data,
    this.msg = 'ok',
  });

  final String callId;
  final int code;
  final Object? data;
  final String msg;

  factory JsBridgeResponse.ok(String callId, [Object? data]) =>
      JsBridgeResponse(callId: callId, code: 0, data: data);

  factory JsBridgeResponse.denied(String callId, String msg) =>
      JsBridgeResponse(callId: callId, code: 403, msg: msg);

  factory JsBridgeResponse.unsupported(String callId, String method) =>
      JsBridgeResponse(
        callId: callId,
        code: 501,
        msg: 'Method not enabled: $method',
      );

  Map<String, dynamic> toJson() => {
        'callId': callId,
        'code': code,
        'data': data,
        'msg': msg,
      };
}

/// 域名白名单与 JSAPI 授权守卫接口（骨架预留）
abstract class JsBridgeSecurityGuard {
  bool isOriginAllowed(String? origin, List<String> domainWhitelist);
  bool isMethodAllowed(String method, List<String> authorizedMethods);
}

class DefaultJsBridgeSecurityGuard implements JsBridgeSecurityGuard {
  const DefaultJsBridgeSecurityGuard();

  @override
  bool isOriginAllowed(String? origin, List<String> domainWhitelist) {
    if (origin == null || origin.trim().isEmpty || domainWhitelist.isEmpty) {
      return false;
    }
    final host = Uri.tryParse(origin)?.host.toLowerCase();
    if (host == null || host.isEmpty) return false;
    return domainWhitelist.any((allowed) {
      final normalized = allowed.trim().toLowerCase();
      if (normalized.isEmpty) return false;
      if (normalized.startsWith('*.')) {
        final suffix = normalized.substring(1);
        return host.endsWith(suffix);
      }
      return host == normalized;
    });
  }

  @override
  bool isMethodAllowed(String method, List<String> authorizedMethods) {
    return authorizedMethods.contains(method);
  }
}

typedef JsBridgeMethodHandler = Future<JsBridgeResponse> Function(
  JsBridgeRequest request,
);

/// JSBridge 方法注册中心（骨架预留）
class ShengyuJsBridgeRegistry {
  ShengyuJsBridgeRegistry({
    this.securityGuard = const DefaultJsBridgeSecurityGuard(),
  });

  final JsBridgeSecurityGuard securityGuard;
  final Map<String, JsBridgeMethodHandler> _handlers = {};

  void register(String method, JsBridgeMethodHandler handler) {
    _handlers[method] = handler;
  }

  Future<JsBridgeResponse> dispatch(
    JsBridgeRequest request, {
    required List<String> domainWhitelist,
    required List<String> authorizedMethods,
  }) async {
    if (!securityGuard.isOriginAllowed(request.origin, domainWhitelist)) {
      return JsBridgeResponse.denied(request.callId, 'Origin not in whitelist');
    }
    if (!securityGuard.isMethodAllowed(request.method, authorizedMethods)) {
      return JsBridgeResponse.denied(request.callId, 'Method not authorized');
    }
    final handler = _handlers[request.method];
    if (handler == null) {
      return JsBridgeResponse.unsupported(request.callId, request.method);
    }
    return handler(request);
  }
}
