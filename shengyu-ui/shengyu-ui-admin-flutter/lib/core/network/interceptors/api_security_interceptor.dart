import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shengyu_ui_admin_im/core/security/api_security_service.dart';

/// 全链路 HTTP 接口加密、HMAC 防篡改与防重放拦截器
///
/// 对业务 Repository / DataSource 完全透明：
/// - 请求前自动完成 RSA-OAEP 握手并用 AES-256-GCM 加密请求体 + 添加 X-Sec-* 防重放签名头
/// - 响应时自动验签并解密 JSON 响应体；若服务端密钥过期返回 X-Sec-Rekey: 1，自动重握手重试一次
class ApiSecurityInterceptor extends Interceptor {
  ApiSecurityInterceptor(this._dio, {ApiSecurityService? securityService})
      : _securityService = securityService ?? ApiSecurityService.instance;

  final Dio _dio;
  final ApiSecurityService _securityService;

  static const String _headerKeyId = 'X-Sec-Key-Id';
  static const String _headerTimestamp = 'X-Sec-Timestamp';
  static const String _headerNonce = 'X-Sec-Nonce';
  static const String _headerSign = 'X-Sec-Sign';
  static const String _headerEncrypted = 'X-Sec-Encrypted';
  static const String _headerRekey = 'X-Sec-Rekey';
  static const String _extraSession = '_secSession';
  static const String _extraPlainData = '_secPlainData';
  static const String _extraRetried = '_secRetried';

  bool _shouldSkip(RequestOptions options) {
    final path = options.path;
    if (path.contains('/system/security/') || path.contains('/infra/file/')) {
      return true;
    }
    if (options.data is FormData) {
      return true;
    }
    return false;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_shouldSkip(options)) {
      handler.next(options);
      return;
    }

    try {
      final session = await _securityService.ensureSession();
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final nonce = _securityService.randomNonce();
      final method = options.method.toUpperCase();
      final uri = options.uri;
      final uriPath = uri.path;
      final query = uri.hasQuery ? uri.query : '';

      var rawBodyForSign = '';
      final hasBodyMethod = method == 'POST' ||
          method == 'PUT' ||
          method == 'PATCH' ||
          method == 'DELETE';

      if (hasBodyMethod && options.data != null) {
        // 保存原始请求体，用于密钥过期重握手重试
        options.extra[_extraPlainData] ??= options.data;
        final plainSource = options.extra[_extraPlainData];
        final plainJson = plainSource is String
            ? plainSource
            : jsonEncode(plainSource);

        final envelope = _securityService.encryptAesGcm(
          session: session,
          timestamp: timestamp,
          nonce: nonce,
          plainText: plainJson,
        );
        rawBodyForSign = '${envelope['iv']}.${envelope['data']}';
        options.data = envelope;
        options.contentType = Headers.jsonContentType;
      }

      final sign = _securityService.signPayload(
        aesKey: session.aesKey,
        method: method,
        uriPath: uriPath,
        query: query,
        timestamp: timestamp,
        nonce: nonce,
        body: rawBodyForSign,
      );

      options.headers[_headerKeyId] = session.keyId;
      options.headers[_headerTimestamp] = timestamp;
      options.headers[_headerNonce] = nonce;
      options.headers[_headerSign] = sign;
      options.extra[_extraSession] = session;
      handler.next(options);
    } catch (e) {
      // 握手或加密失败不静默放行，交由上层统一错误映射处理
      handler.reject(
        DioException(
          requestOptions: options,
          error: e,
          type: DioExceptionType.unknown,
          message: '传输安全初始化失败: $e',
        ),
      );
    }
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final options = response.requestOptions;
    if (_shouldSkip(options)) {
      handler.next(response);
      return;
    }

    final rekeyHeader = response.headers.value(_headerRekey);
    final respMap = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : null;
    final respCode = (respMap?['code'] as num?)?.toInt();

    if ((rekeyHeader == '1' || respCode == 499) &&
        options.extra[_extraRetried] != true) {
      final usedSession = options.extra[_extraSession] as ApiSecuritySession?;
      _securityService.invalidateSession(usedSession?.keyId);
      await _securityService.ensureSession(forceRefresh: true);

      final retryOptions = options.copyWith(
        data: options.extra[_extraPlainData] ?? options.data,
        extra: <String, dynamic>{
          ...options.extra,
          _extraRetried: true,
        },
      );
      try {
        final retried = await _dio.fetch<dynamic>(retryOptions);
        handler.resolve(retried);
      } catch (e) {
        handler.next(response);
      }
      return;
    }

    if (response.headers.value(_headerEncrypted) == '1' && respMap != null) {
      final session = options.extra[_extraSession] as ApiSecuritySession?;
      final ivB64 = respMap['iv']?.toString() ?? '';
      final dataB64 = respMap['data']?.toString() ?? '';
      final respTs = response.headers.value(_headerTimestamp) ?? '';
      final respNonce = response.headers.value(_headerNonce) ?? '';
      final respSign = response.headers.value(_headerSign) ?? '';

      if (session == null || ivB64.isEmpty || dataB64.isEmpty) {
        handler.reject(
          DioException(
            requestOptions: options,
            response: response,
            type: DioExceptionType.badResponse,
            message: '加密响应格式无效',
          ),
        );
        return;
      }

      final canonicalBody = '$ivB64.$dataB64';
      final signOk = _securityService.verifyResponseSign(
        aesKey: session.aesKey,
        uriPath: options.uri.path,
        timestamp: respTs,
        nonce: respNonce,
        body: canonicalBody,
        expectedBase64: respSign,
      );
      if (!signOk) {
        handler.reject(
          DioException(
            requestOptions: options,
            response: response,
            type: DioExceptionType.badResponse,
            message: '响应签名校验失败，可能存在中间人篡改',
          ),
        );
        return;
      }

      try {
        final plainText = _securityService.decryptAesGcm(
          session: session,
          timestamp: respTs,
          nonce: respNonce,
          ivBase64: ivB64,
          dataBase64: dataB64,
        );
        response.data = jsonDecode(plainText);
      } catch (e) {
        handler.reject(
          DioException(
            requestOptions: options,
            response: response,
            type: DioExceptionType.badResponse,
            message: '响应解密失败: $e',
          ),
        );
        return;
      }
    }

    handler.next(response);
  }
}
