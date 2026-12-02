import 'package:shengyu_ui_admin_im/app/config/local_host_resolver_stub.dart'
    if (dart.library.io) 'package:shengyu_ui_admin_im/app/config/local_host_resolver_io.dart';

/// 解析本地局域网开发机主机名（如 `MacBook-Pro-3.local` -> `192.168.5.35`）。
Future<String?> resolveLocalHost(
  String host, {
  Duration timeout = const Duration(milliseconds: 1500),
}) {
  return resolveLocalHostPlatform(host, timeout: timeout);
}
