import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_adapter_config_stub.dart'
    if (dart.library.html) 'package:shengyu_ui_admin_im/core/network/dio_adapter_config_web.dart'
    if (dart.library.io) 'package:shengyu_ui_admin_im/core/network/dio_adapter_config_io.dart';
import 'package:shengyu_ui_admin_im/core/network/interceptors/local_host_interceptor.dart';

class ApiSecuritySession {
  const ApiSecuritySession({
    required this.keyId,
    required this.aesKey,
    required this.expireAt,
  });

  final String keyId;
  final Uint8List aesKey;
  final int expireAt;

  bool get isExpired =>
      DateTime.now().millisecondsSinceEpoch >= expireAt - 30000;
}

/// 企业级传输安全核心引擎（零成本开源密码学全链路实现）
///
/// 1. RSA-2048-OAEP (SHA-256) 动态握手协商 256-bit 会话密钥（APK 无硬编码密钥）
/// 2. AES-256-GCM (12B IV + 128-bit Tag + AAD) 透明加解密请求与响应
/// 3. HMAC-SHA256 防篡改签名 + Timestamp/Nonce 防重放
class ApiSecurityService {
  ApiSecurityService._internal();

  static final ApiSecurityService instance = ApiSecurityService._internal();

  final Random _secureRandom = Random.secure();
  ApiSecuritySession? _session;
  Future<ApiSecuritySession>? _handshakeFuture;

  Dio? _handshakeDio;

  Dio _getHandshakeDio() {
    if (_handshakeDio != null) {
      return _handshakeDio!;
    }
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
      ),
    );
    configureDioAdapter(dio);
    if (AppConfig.isLocalEnv) {
      dio.interceptors.add(LocalHostInterceptor(dio));
    }
    _handshakeDio = dio;
    return dio;
  }

  /// 获取或刷新有效会话密钥（Single-Flight 防并发重复握手）
  Future<ApiSecuritySession> ensureSession({bool forceRefresh = false}) async {
    final current = _session;
    if (!forceRefresh && current != null && !current.isExpired) {
      return current;
    }
    if (forceRefresh) {
      _session = null;
    }
    final inflight = _handshakeFuture;
    if (inflight != null) {
      return inflight;
    }
    final future = _performHandshake();
    _handshakeFuture = future;
    try {
      final session = await future;
      _session = session;
      return session;
    } finally {
      _handshakeFuture = null;
    }
  }

  void invalidateSession([String? keyId]) {
    if (keyId == null || _session?.keyId == keyId) {
      _session = null;
    }
  }

  Future<ApiSecuritySession> _performHandshake() async {
    final dio = _getHandshakeDio();

    // 1. 拉取服务端 RSA-2048 SPKI 公钥
    final pubResp = await dio.get<Map<String, dynamic>>('/system/security/public-key');
    final pubBody = pubResp.data;
    final pubData = pubBody?['data'] as Map<String, dynamic>?;
    final publicKeyB64 = pubData?['publicKey']?.toString() ?? '';
    if (publicKeyB64.isEmpty) {
      throw StateError('服务端未返回有效的 RSA 公钥');
    }

    // 2. 生成 256-bit 随机 AES 会话密钥并用 RSA-OAEP-SHA256 加密
    final aesKey = randomBytes(32);
    final rsaPubKey = _parseSpkiRsaPublicKey(base64Decode(publicKeyB64));
    final encryptedKeyBytes = _rsaOaepEncrypt(rsaPubKey, aesKey);
    final clientNonce = randomNonce();

    // 3. 提交加密会话密钥完成握手
    final hsResp = await dio.post<Map<String, dynamic>>(
      '/system/security/handshake',
      data: <String, dynamic>{
        'encryptedKey': base64Encode(encryptedKeyBytes),
        'clientNonce': clientNonce,
      },
    );
    final hsData = hsResp.data?['data'] as Map<String, dynamic>?;
    final keyId = hsData?['keyId']?.toString() ?? '';
    final expireAt = (hsData?['expireAt'] as num?)?.toInt() ??
        (DateTime.now().millisecondsSinceEpoch + 3600000);
    if (keyId.isEmpty) {
      throw StateError('传输安全握手失败：未返回 keyId');
    }
    if (kDebugMode) {
      debugPrint('[ApiSecurity] RSA-OAEP 握手成功 keyId=$keyId');
    }
    return ApiSecuritySession(
      keyId: keyId,
      aesKey: aesKey,
      expireAt: expireAt,
    );
  }

  /// AES-256-GCM 加密 UTF-8 明文，返回 {"iv": "...", "data": "..."}
  Map<String, String> encryptAesGcm({
    required ApiSecuritySession session,
    required String timestamp,
    required String nonce,
    required String plainText,
  }) {
    final iv = randomBytes(12);
    final aad = Uint8List.fromList(utf8.encode('${session.keyId}|$timestamp|$nonce'));
    final plainBytes = Uint8List.fromList(utf8.encode(plainText));

    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(
          KeyParameter(session.aesKey),
          128,
          iv,
          aad,
        ),
      );

    final out = Uint8List(cipher.getOutputSize(plainBytes.length));
    final len = cipher.processBytes(plainBytes, 0, plainBytes.length, out, 0);
    final finalLen = cipher.doFinal(out, len);
    final cipherBytes = out.sublist(0, len + finalLen);

    return <String, String>{
      'iv': base64Encode(iv),
      'data': base64Encode(cipherBytes),
    };
  }

  /// AES-256-GCM 解密 {"iv": "...", "data": "..."} 为 UTF-8 明文
  String decryptAesGcm({
    required ApiSecuritySession session,
    required String timestamp,
    required String nonce,
    required String ivBase64,
    required String dataBase64,
  }) {
    final iv = base64Decode(ivBase64);
    final cipherBytes = base64Decode(dataBase64);
    final aad = Uint8List.fromList(utf8.encode('${session.keyId}|$timestamp|$nonce'));

    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(
          KeyParameter(session.aesKey),
          128,
          iv,
          aad,
        ),
      );

    final out = Uint8List(cipher.getOutputSize(cipherBytes.length));
    final len = cipher.processBytes(cipherBytes, 0, cipherBytes.length, out, 0);
    final finalLen = cipher.doFinal(out, len);
    return utf8.decode(out.sublist(0, len + finalLen));
  }

  String signPayload({
    required Uint8List aesKey,
    required String method,
    required String uriPath,
    required String query,
    required String timestamp,
    required String nonce,
    required String body,
  }) {
    final canonical = '$method\n$uriPath\n$query\n$timestamp\n$nonce\n$body';
    final hmac = crypto.Hmac(crypto.sha256, aesKey);
    final digest = hmac.convert(utf8.encode(canonical));
    return base64Encode(digest.bytes);
  }

  bool verifyResponseSign({
    required Uint8List aesKey,
    required String uriPath,
    required String timestamp,
    required String nonce,
    required String body,
    required String expectedBase64,
  }) {
    if (expectedBase64.isEmpty) {
      return false;
    }
    final computed = signPayload(
      aesKey: aesKey,
      method: 'RESP',
      uriPath: uriPath,
      query: '',
      timestamp: timestamp,
      nonce: nonce,
      body: body,
    );
    return _constantTimeEquals(utf8.encode(computed), utf8.encode(expectedBase64.trim()));
  }

  Uint8List randomBytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _secureRandom.nextInt(256);
    }
    return out;
  }

  String randomNonce() {
    return base64UrlEncode(randomBytes(16)).replaceAll('=', '');
  }

  RSAPublicKey _parseSpkiRsaPublicKey(Uint8List spkiDer) {
    final topLevel = ASN1Parser(spkiDer).nextObject() as ASN1Sequence;
    final bitString = topLevel.elements![1] as ASN1BitString;
    final rsaSeq = ASN1Parser(Uint8List.fromList(bitString.stringValues!)).nextObject() as ASN1Sequence;
    final modulus = (rsaSeq.elements![0] as ASN1Integer).integer!;
    final exponent = (rsaSeq.elements![1] as ASN1Integer).integer!;
    return RSAPublicKey(modulus, exponent);
  }

  Uint8List _rsaOaepEncrypt(RSAPublicKey publicKey, Uint8List plainBytes) {
    final oaep = OAEPEncoding.withSHA256(RSAEngine());
    final fortuna = FortunaRandom()
      ..seed(KeyParameter(randomBytes(32)));
    oaep.init(
      true,
      ParametersWithRandom(PublicKeyParameter<RSAPublicKey>(publicKey), fortuna),
    );
    return oaep.process(plainBytes);
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
