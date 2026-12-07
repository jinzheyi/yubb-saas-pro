import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

/// 可选的 TLS 证书 SHA-256 指纹固定（通过 `--dart-define=TLS_CERT_PINS=pin1,pin2` 注入，逗号分隔）
const String _tlsCertPinsEnv = String.fromEnvironment(
  'TLS_CERT_PINS',
  defaultValue: '',
);

/// 非 Web 平台：配置 IOHttpClientAdapter 连接池 + 防代理抓包 + 可选证书固定
void configureDioAdapter(Dio dio) {
  const maxConnectionsPerHost = 10;
  const idleTimeout = Duration(seconds: 30);

  final pinnedSha256s = _tlsCertPinsEnv
      .split(',')
      .map((s) => s.trim().toLowerCase())
      .where((s) => s.isNotEmpty)
      .toSet();

  final adapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient();
      client.maxConnectionsPerHost = maxConnectionsPerHost;
      client.idleTimeout = idleTimeout;

      // Release 生产包禁止走系统 HTTP 代理（防 Charles / Fiddler / mitmproxy 代理抓包）
      if (kReleaseMode) {
        client.findProxy = (_) => 'DIRECT';
      }

      if (pinnedSha256s.isNotEmpty) {
        client.badCertificateCallback =
            (X509Certificate cert, String host, int port) {
          final certSha256Hex = sha256.convert(cert.der).toString().toLowerCase();
          final certSha256B64 = base64Encode(sha256.convert(cert.der).bytes).toLowerCase();
          return pinnedSha256s.contains(certSha256Hex) ||
              pinnedSha256s.contains(certSha256B64);
        };
      }
      return client;
    },
  );
  dio.httpClientAdapter = adapter;
}
