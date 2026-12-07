import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/core/network/interceptors/api_security_interceptor.dart';
import 'package:shengyu_ui_admin_im/core/security/api_security_service.dart';

void main() {
  test('Live E2E: RSA-OAEP handshake + AES-GCM request/response + anti-replay + anti-tamper', () async {
    HttpOverrides.global = null;

    // 1. Transparent Dio + ApiSecurityInterceptor test
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:48080/app-api'));
    dio.interceptors.add(ApiSecurityInterceptor(dio));

    final interceptorResp = await dio.post<Map<String, dynamic>>(
      '/system/captcha/get',
      data: <String, dynamic>{'captchaType': 'blockPuzzle'},
      options: Options(headers: <String, dynamic>{'tenant-id': '1'}),
    );
    expect(interceptorResp.headers.value('X-Sec-Encrypted'), equals('1'));
    expect(interceptorResp.data?['repCode'], equals('0000'));
    expect((interceptorResp.data?['repData'] as Map<String, dynamic>)['secretKey'], isNotEmpty);

    // 2. Manual encrypted call + replay & tamper checks
    final security = ApiSecurityService.instance;
    final session = await security.ensureSession();
    final rawDio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:48080/app-api'));

    final ts = DateTime.now().millisecondsSinceEpoch.toString();
    final nonce = security.randomNonce();
    final plainJson = jsonEncode(<String, dynamic>{'captchaType': 'blockPuzzle'});
    final envelope = security.encryptAesGcm(
      session: session,
      timestamp: ts,
      nonce: nonce,
      plainText: plainJson,
    );
    final sign = security.signPayload(
      aesKey: session.aesKey,
      method: 'POST',
      uriPath: '/app-api/system/captcha/get',
      query: '',
      timestamp: ts,
      nonce: nonce,
      body: '${envelope['iv']}.${envelope['data']}',
    );

    final encResp = await rawDio.post<Map<String, dynamic>>(
      '/system/captcha/get',
      data: envelope,
      options: Options(
        headers: <String, dynamic>{
          'tenant-id': '1',
          'X-Sec-Key-Id': session.keyId,
          'X-Sec-Timestamp': ts,
          'X-Sec-Nonce': nonce,
          'X-Sec-Sign': sign,
        },
      ),
    );
    expect(encResp.headers.value('X-Sec-Encrypted'), equals('1'));

    // 3. Replay attack: exact same nonce MUST be rejected with 403
    final replayResp = await rawDio.post<Map<String, dynamic>>(
      '/system/captcha/get',
      data: envelope,
      options: Options(
        headers: <String, dynamic>{
          'tenant-id': '1',
          'X-Sec-Key-Id': session.keyId,
          'X-Sec-Timestamp': ts,
          'X-Sec-Nonce': nonce,
          'X-Sec-Sign': sign,
        },
      ),
    );
    expect(replayResp.data?['code'], equals(403));

    // 4. Tamper attack: tampered signature MUST be rejected with 403
    final tamperResp = await rawDio.post<Map<String, dynamic>>(
      '/system/captcha/get',
      data: envelope,
      options: Options(
        headers: <String, dynamic>{
          'tenant-id': '1',
          'X-Sec-Key-Id': session.keyId,
          'X-Sec-Timestamp': ts,
          'X-Sec-Nonce': security.randomNonce(),
          'X-Sec-Sign': 'tampered_invalid_sign==',
        },
      ),
    );
    expect(tamperResp.data?['code'], equals(403));
  });
}
