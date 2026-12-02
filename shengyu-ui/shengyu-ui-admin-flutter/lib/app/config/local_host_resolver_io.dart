import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// 本地局域网主机解析器（IO 平台实现）。
///
/// 策略：
/// 1. 优先尝试系统 DNS (`InternetAddress.lookup`)，耗时上限 700ms；
/// 2. 若系统 DNS 无法解析 `.local`（如部分 Android / HyperOS 机型），
///    使用纯 Dart UDP Socket 向标准 mDNS (`224.0.0.251:5353`) 发送单播响应查询 (`QU=1`)，
///    直接获取同局域网开发机的真实 IPv4 地址，无需硬编码 IP 且不依赖第三方原生插件。
Future<String?> resolveLocalHostPlatform(
  String host, {
  Duration timeout = const Duration(milliseconds: 1500),
}) async {
  final trimmed = host.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  // 如果本身已经是合法 IPv4/IPv6 字面量，直接返回
  if (InternetAddress.tryParse(trimmed) != null) {
    return trimmed;
  }

  // 1. 优先尝试系统 DNS 解析
  final sysIp = await _lookupViaSystemDns(
    trimmed,
    timeout: const Duration(milliseconds: 700),
  );
  if (sysIp != null) {
    return sysIp;
  }

  // 2. 如果是 .local 域名，兜底使用纯 Dart mDNS UDP 查询
  if (trimmed.toLowerCase().endsWith('.local')) {
    final mdnsIp = await _lookupViaMdns(
      trimmed,
      timeout: timeout,
    );
    if (mdnsIp != null) {
      return mdnsIp;
    }
  }

  return null;
}

Future<String?> _lookupViaSystemDns(
  String host, {
  required Duration timeout,
}) async {
  try {
    final addresses = await InternetAddress.lookup(
      host,
      type: InternetAddressType.IPv4,
    ).timeout(timeout);
    for (final addr in addresses) {
      if (_isUsableLanIpv4(addr.address)) {
        return addr.address;
      }
    }
  } catch (e) {
    debugPrint('[LocalHostResolver] system lookup($host) failed: $e');
  }
  return null;
}

Future<String?> _lookupViaMdns(
  String host, {
  required Duration timeout,
}) async {
  RawDatagramSocket? socket;
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    final mdnsAddress = InternetAddress('224.0.0.251');
    const mdnsPort = 5353;

    // 构造 QU=1（单播回复）和 QM=0（组播回复）两个查询包，兼容不同路由器/设备策略
    final quPacket = _buildMdnsQueryPacket(host, unicastResponse: true);
    final qmPacket = _buildMdnsQueryPacket(host, unicastResponse: false);

    final completer = Completer<String?>();
    late final StreamSubscription<RawSocketEvent> sub;
    sub = socket.listen((event) {
      if (event != RawSocketEvent.read || completer.isCompleted) {
        return;
      }
      final datagram = socket?.receive();
      if (datagram == null) {
        return;
      }
      final ip = _extractIpv4FromMdnsResponse(datagram.data, targetHost: host);
      if (ip != null && _isUsableLanIpv4(ip) && !completer.isCompleted) {
        completer.complete(ip);
      }
    });

    socket.send(quPacket, mdnsAddress, mdnsPort);
    socket.send(qmPacket, mdnsAddress, mdnsPort);

    final result = await completer.future.timeout(
      timeout,
      onTimeout: () => null,
    );
    await sub.cancel();
    return result;
  } catch (e) {
    debugPrint('[LocalHostResolver] mDNS lookup($host) failed: $e');
    return null;
  } finally {
    socket?.close();
  }
}

bool _isUsableLanIpv4(String ip) {
  if (ip.isEmpty || ip == '0.0.0.0') {
    return false;
  }
  // 排除回环和链路本地地址 (169.254.x.x)
  if (ip.startsWith('127.') || ip.startsWith('169.254.')) {
    return false;
  }
  return InternetAddress.tryParse(ip)?.type == InternetAddressType.IPv4;
}

Uint8List _buildMdnsQueryPacket(String host, {required bool unicastResponse}) {
  final builder = BytesBuilder(copy: false);
  // Header: ID=0, Flags=0, QDCOUNT=1, ANCOUNT=0, NSCOUNT=0, ARCOUNT=0
  builder.add(const [0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);

  final labels = host.split('.').where((s) => s.isNotEmpty);
  for (final label in labels) {
    final bytes = utf8.encode(label);
    builder.addByte(bytes.length & 0x3F);
    builder.add(bytes);
  }
  builder.addByte(0); // Root label

  // QTYPE = 1 (A record)
  builder.add(const [0x00, 0x01]);
  // QCLASS = 0x8001 (IN + QU unicast bit) or 0x0001 (IN)
  builder.add(unicastResponse ? const [0x80, 0x01] : const [0x00, 0x01]);

  return builder.toBytes();
}

String? _extractIpv4FromMdnsResponse(
  Uint8List data, {
  required String targetHost,
}) {
  if (data.length < 12) {
    return null;
  }
  final qdCount = (data[4] << 8) | data[5];
  final anCount = (data[6] << 8) | data[7];
  final nsCount = (data[8] << 8) | data[9];
  final arCount = (data[10] << 8) | data[11];

  var offset = 12;
  // 跳过 Questions
  for (var i = 0; i < qdCount; i++) {
    final nameResult = _readDnsName(data, offset);
    if (nameResult == null) {
      return null;
    }
    offset = nameResult.nextOffset + 4; // QTYPE(2) + QCLASS(2)
    if (offset > data.length) {
      return null;
    }
  }

  final normalizedTarget = targetHost.toLowerCase().replaceAll(RegExp(r'\.+$'), '');
  String? fallbackIp;

  final totalRecords = anCount + nsCount + arCount;
  for (var i = 0; i < totalRecords; i++) {
    final nameResult = _readDnsName(data, offset);
    if (nameResult == null) {
      break;
    }
    offset = nameResult.nextOffset;
    if (offset + 10 > data.length) {
      break;
    }
    final type = (data[offset] << 8) | data[offset + 1];
    final rdLength = (data[offset + 8] << 8) | data[offset + 9];
    offset += 10;
    if (offset + rdLength > data.length) {
      break;
    }

    if (type == 1 && rdLength == 4) {
      final ip =
          '${data[offset]}.${data[offset + 1]}.${data[offset + 2]}.${data[offset + 3]}';
      if (_isUsableLanIpv4(ip)) {
        final rrName =
            nameResult.name.toLowerCase().replaceAll(RegExp(r'\.+$'), '');
        if (rrName == normalizedTarget) {
          return ip;
        }
        fallbackIp ??= ip;
      }
    }
    offset += rdLength;
  }

  return fallbackIp;
}

class _DnsNameResult {
  const _DnsNameResult(this.name, this.nextOffset);

  final String name;
  final int nextOffset;
}

_DnsNameResult? _readDnsName(Uint8List data, int startOffset) {
  final labels = <String>[];
  var offset = startOffset;
  var jumped = false;
  var nextOffset = startOffset;
  var guard = 0;

  while (offset < data.length && guard < 64) {
    guard++;
    final len = data[offset];
    if (len == 0) {
      if (!jumped) {
        nextOffset = offset + 1;
      }
      return _DnsNameResult(labels.join('.'), nextOffset);
    }
    if ((len & 0xC0) == 0xC0) {
      if (offset + 1 >= data.length) {
        return null;
      }
      final pointer = ((len & 0x3F) << 8) | data[offset + 1];
      if (!jumped) {
        nextOffset = offset + 2;
        jumped = true;
      }
      offset = pointer;
      continue;
    }
    offset++;
    if (offset + len > data.length) {
      return null;
    }
    labels.add(utf8.decode(data.sublist(offset, offset + len), allowMalformed: true));
    offset += len;
  }
  return null;
}
