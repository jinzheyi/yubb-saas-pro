import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/core/security/api_security_service.dart';

void main() {
  test('AES-256-GCM encrypt/decrypt and HMAC-SHA256 sign/verify roundtrip', () {
    final service = ApiSecurityService.instance;
    final key = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    final session = ApiSecuritySession(
      keyId: 'test-key-001',
      aesKey: key,
      expireAt: DateTime.now().millisecondsSinceEpoch + 60000,
    );

    const ts = '1733530000000';
    const nonce = 'nonce_12345678';
    final plain = jsonEncode(<String, dynamic>{
      'username': 'admin',
      'password': 'secret_password',
      'msg': '你好，圣钰IM',
    });

    final encrypted = service.encryptAesGcm(
      session: session,
      timestamp: ts,
      nonce: nonce,
      plainText: plain,
    );

    expect(encrypted['iv'], isNotEmpty);
    expect(encrypted['data'], isNotEmpty);
    expect(encrypted['data'], isNot(contains('secret_password')));

    final decrypted = service.decryptAesGcm(
      session: session,
      timestamp: ts,
      nonce: nonce,
      ivBase64: encrypted['iv']!,
      dataBase64: encrypted['data']!,
    );
    expect(decrypted, equals(plain));

    final sign = service.signPayload(
      aesKey: key,
      method: 'RESP',
      uriPath: '/admin-api/system/auth/login',
      query: '',
      timestamp: ts,
      nonce: nonce,
      body: '${encrypted['iv']}.${encrypted['data']}',
    );
    expect(
      service.verifyResponseSign(
        aesKey: key,
        uriPath: '/admin-api/system/auth/login',
        timestamp: ts,
        nonce: nonce,
        body: '${encrypted['iv']}.${encrypted['data']}',
        expectedBase64: sign,
      ),
      isTrue,
    );

    // Tampering with body must fail verification
    expect(
      service.verifyResponseSign(
        aesKey: key,
        uriPath: '/admin-api/system/auth/login',
        timestamp: ts,
        nonce: nonce,
        body: '${encrypted['iv']}.tampered',
        expectedBase64: sign,
      ),
      isFalse,
    );
  });
}
