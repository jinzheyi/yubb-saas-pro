import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shengyu_ui_admin_im/app/config/local_host_resolver.dart';
import 'package:shengyu_ui_admin_im/core/platform/video_compression_config.dart';

/// Flutter IM 统一配置文件
///
/// 重要约束：
/// 1. 后期需要人工修改的配置，统一放在本文件。
/// 2. 网络地址、WebSocket 地址、请求头键名、租户白名单，不允许散落硬编码。
/// 3. 修改配置时先改本文件，再改依赖代码。
/// 4. 本文件注释使用中文，降低后续维护成本。
///
/// 环境自适应规则：
/// - 默认直连线上环境（`prod`，默认域名 `apisaas.shengyukj.top`，可通过 `--dart-define=PROD_HOST=api.your-domain.com` 一键切换私有化域名）；
/// - 本地后端联调时显式传入 `--dart-define=IM_ENV=local --dart-define=LOCAL_HOST=192.168.x.x`（支持局域网 IP 或 `.local` 域名）；
/// - 也可通过 `--dart-define=API_BASE_URL=...` 与 `--dart-define=SOCKET_URL=...` 精确覆写完整地址。
///
/// 参考来源：
/// - `shengyu-ui/shengyu-ui-admin-uniappx/config/app.config.uts`
/// - `shengyu-ui/shengyu-ui-admin-uniappx/utils/request.uts`
/// - `shengyu-ui/shengyu-ui-admin-uniappx/utils/websocket.uts`
abstract final class AppConfig {
  /// 公司名称。
  static const String companyName = '圣钰科技';

  /// 应用展示名称。
  static const String appName = '钰信';

  /// 显式指定的环境（`local` / `prod`）；留空时默认连接线上 `prod`，避免开源拉取或打包误连本机地址。
  static const String _configuredEnv = String.fromEnvironment(
    'IM_ENV',
    defaultValue: 'prod',
  );

  /// 本地开发机主机名（默认 mDNS 固定域名 `MacBook-Pro-3.local`，切换局域网 IP 无需重编）。
  static const String localHost = String.fromEnvironment(
    'LOCAL_HOST',
    defaultValue: 'MacBook-Pro-3.local',
  );

  static String? _resolvedLocalHost;
  static Future<String>? _resolvingFuture;

  /// 当前实际生效的本地开发机主机（优先返回已解析的局域网 IP，未解析前返回 `localHost`）。
  static String get effectiveLocalHost =>
      (_resolvedLocalHost != null && _resolvedLocalHost!.isNotEmpty)
          ? _resolvedLocalHost!
          : localHost;

  /// 将本地联调环境返回 URL 中的 `.local` / `localhost` / `127.0.0.1` 替换为真实局域网 IP，
  /// 确保移动端图片/文件/媒体加载不依赖系统 mDNS 解析；生产环境原样返回。
  static String normalizeLocalUrl(String url) {
    final trimmed = url.trim();
    if (!isLocalEnv || trimmed.isEmpty) {
      return trimmed;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) {
      return trimmed;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return trimmed;
    }
    final host = uri.host.toLowerCase();
    final targetHost = effectiveLocalHost;
    if (host.isEmpty || host == targetHost.toLowerCase()) {
      return trimmed;
    }
    if (host == localHost.toLowerCase() ||
        host == 'localhost' ||
        host == '127.0.0.1') {
      return uri.replace(host: targetHost).toString();
    }
    return trimmed;
  }

  /// 确保本地开发机 `.local` 域名在启动阶段完成解析。
  static Future<String> ensureLocalHostResolved() {
    if (!isLocalEnv || !localHost.toLowerCase().endsWith('.local')) {
      return Future<String>.value(localHost);
    }
    final cached = _resolvedLocalHost;
    if (cached != null && cached.isNotEmpty) {
      return Future<String>.value(cached);
    }
    return refreshLocalHost();
  }

  /// 重新解析本地开发机 `.local` 域名（用于 Wi-Fi 切换或连接失败自动恢复）。
  static Future<String> refreshLocalHost() {
    if (!isLocalEnv || !localHost.toLowerCase().endsWith('.local')) {
      return Future<String>.value(localHost);
    }
    final inFlight = _resolvingFuture;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _doRefreshLocalHost();
    _resolvingFuture = future;
    return future;
  }

  static Future<String> _doRefreshLocalHost() async {
    try {
      final resolved = await resolveLocalHost(localHost);
      if (resolved != null && resolved.isNotEmpty) {
        _resolvedLocalHost = resolved;
        debugPrint('[AppConfig] resolved $localHost -> $resolved');
      }
    } finally {
      _resolvingFuture = null;
    }
    return effectiveLocalHost;
  }

  /// 本地 HTTP 服务端口（对应 `application-local.yaml` 中 `server.port`）。
  static const int localHttpPort = 48080;

  /// 本地 WebSocket 服务端口（对应 `application-local.yaml` 中 `shengyu.netty.port`）。
  static const int localWsPort = 9000;

  /// 生产环境域名（私有化交付时可通过 `--dart-define=PROD_HOST=api.example.com` 覆写，无需改源码）。
  static const String prodHost = String.fromEnvironment(
    'PROD_HOST',
    defaultValue: 'apisaas.shengyukj.top',
  );

  static const String _overrideApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );
  static const String _overrideWebBaseUrl = String.fromEnvironment(
    'WEB_BASE_URL',
    defaultValue: '',
  );
  static const String _overrideSocketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: '',
  );
  static const String prodWebHost = String.fromEnvironment(
    'PROD_WEB_HOST',
    defaultValue: 'saas.shengyukj.top',
  );
  static const int localWebPort = int.fromEnvironment(
    'LOCAL_WEB_PORT',
    defaultValue: 80,
  );
  static const String _overrideNetworkProbeUrl = String.fromEnvironment(
    'NETWORK_PROBE_URL',
    defaultValue: '',
  );
  static const String _overrideNetworkProbeHost = String.fromEnvironment(
    'NETWORK_PROBE_HOST',
    defaultValue: '',
  );
  static const int _overrideNetworkProbePort = int.fromEnvironment(
    'NETWORK_PROBE_PORT',
    defaultValue: 0,
  );

  /// 当前是否处于本地联调环境。
  ///
  /// Release 构建始终强制走生产环境；Debug / Profile 仅在显式传入 `--dart-define=IM_ENV=local` 时走本地。
  static bool get isLocalEnv {
    if (kReleaseMode) {
      return false;
    }
    return _configuredEnv.trim().toLowerCase() == 'local';
  }

  /// 当前生效的环境名称（`local` 或 `prod`）。
  static String get currentEnvName => isLocalEnv ? 'local' : 'prod';

  /// App 端 HTTP 地址。
  ///
  /// - `prod` 环境（默认）：`https://$prodHost/app-api`
  /// - `local` 环境：`http://$effectiveLocalHost:$localHttpPort/app-api`
  /// - 支持通过 `--dart-define=API_BASE_URL=...` 强制覆盖。
  static String get apiBaseUrl {
    if (_overrideApiBaseUrl.isNotEmpty) {
      return _overrideApiBaseUrl;
    }
    return isLocalEnv
        ? 'http://$effectiveLocalHost:$localHttpPort/app-api'
        : 'https://$prodHost/app-api';
  }

  /// IM WebSocket 地址。
  ///
  /// - `prod` 环境（默认）：`wss://$prodHost/ws`
  /// - `local` 环境：`ws://$effectiveLocalHost:$localWsPort/ws`
  /// - 支持通过 `--dart-define=SOCKET_URL=...` 强制覆盖。
  static String get socketUrl {
    if (_overrideSocketUrl.isNotEmpty) {
      return _overrideSocketUrl;
    }
    return isLocalEnv
        ? 'ws://$effectiveLocalHost:$localWsPort/ws'
        : 'wss://$prodHost/ws';
  }

  /// 同源 Web 表单渲染基址（供移动端混合表单容器加载 `/bpm-mobile-render`）。
  ///
  /// - `prod` 环境：`https://$prodWebHost`
  /// - `local` 环境：`http://$effectiveLocalHost(:$localWebPort)`
  /// - 支持 `--dart-define=WEB_BASE_URL=...` 强制覆盖。
  static String get webAppBaseUrl {
    if (_overrideWebBaseUrl.isNotEmpty) {
      return _overrideWebBaseUrl;
    }
    if (isLocalEnv) {
      return localWebPort == 80
          ? 'http://$effectiveLocalHost'
          : 'http://$effectiveLocalHost:$localWebPort';
    }
    return 'https://$prodWebHost';
  }

  /// 网络延迟探测目标地址（Web 平台使用 HTTP 请求）。
  ///
  /// 如果不需要网络探测，可通过 `--dart-define=NETWORK_PROBE_URL=` 置空。
  static String get networkProbeUrl {
    if (_overrideNetworkProbeUrl.isNotEmpty) {
      return _overrideNetworkProbeUrl;
    }
    return apiBaseUrl;
  }

  /// 网络延迟探测目标主机（非 Web 平台使用 Socket 连接）。
  static String get networkProbeHost {
    if (_overrideNetworkProbeHost.isNotEmpty) {
      return _overrideNetworkProbeHost;
    }
    return isLocalEnv ? effectiveLocalHost : prodHost;
  }

  /// 网络延迟探测目标端口（非 Web 平台使用 Socket 连接）。
  static int get networkProbePort {
    if (_overrideNetworkProbePort > 0) {
      return _overrideNetworkProbePort;
    }
    return isLocalEnv ? localHttpPort : 443;
  }

  /// 文件上传与预览相关接口路径。
  ///
  /// 统一收口到配置，避免业务代码散落硬编码。
  static const String fileUploadAndReturnIdPath =
      '/infra/file/upload-and-return-id';
  static const String fileOpenStrategyPath = '/infra/file/open-strategy';
  static const String filePresignedGetUrlPath = '/infra/file/presigned-get-url';
  static const String filePresignedUploadUrlPath = '/infra/file/presigned-url';
  static const String fileCreatePath = '/infra/file/create';
  static const String fileUploadFieldName = 'file';
  static const int filePreviewExpirationSeconds = 600;

  /// 文件上传大小限制（字节）。
  ///
  /// 对标企业微信/钉钉：
  /// - 图片：20MB
  /// - 视频：100MB
  /// - 文件：100MB
  /// 超过限制时，客户端直接拦截并提示友好错误信息，避免发送到后端后才报错。
  static const int maxImageUploadSize = 20 * 1024 * 1024; // 20MB
  static const int maxVideoUploadSize = 100 * 1024 * 1024; // 100MB
  static const int maxFileUploadSize = 100 * 1024 * 1024; // 100MB

  /// 自定义相机拍摄配置。
  ///
  /// 对标微信：
  /// - 拍摄视频最大时长 60 秒（长按录制）
  /// - 拍摄文件大小限制复用通用上传配置（maxImageUploadSize/maxVideoUploadSize）
  static const int cameraMaxVideoDurationSeconds = 60;

  /// 分片上传相关接口路径。
  static const String fileMultipartUploadInitPath = '/infra/file/upload-init';
  static const String fileMultipartUploadChunkPath = '/infra/file/upload-chunk';
  static const String fileMultipartUploadMergePath = '/infra/file/upload-merge';
  static const String fileMultipartUploadAbortPath = '/infra/file/upload-abort';
  static const String fileMultipartUploadStatusPath =
      '/infra/file/upload-status';

  /// 视频压缩配置。
  ///
  /// 对标微信/钉钉视频压缩策略：
  /// - 质量等级：medium（平衡画质和文件大小）
  /// - 分辨率：720p（1280x720，适合移动端观看）
  /// - 帧率：30fps（流畅度与文件大小平衡）
  /// - 比特率：2Mbps（720p 视频推荐值）
  /// - 压缩阈值：20MB（超过此大小的视频才进行压缩）
  static const VideoCompressionConfig videoCompressionConfig =
      VideoCompressionConfig(
    quality: VideoCompressionQuality.medium,
    resolution: VideoResolution.hd720,
    frameRate: 30,
    bitrate: 2000000, // 2Mbps
    compressionThreshold: 20 * 1024 * 1024, // 20MB
  );

  /// ===== 通话相关配置 =====

  /// 通话超时时间。
  ///
  /// 被叫方未在此时间内接听，则自动取消通话。
  /// 对标微信/钉钉：30 秒
  static const Duration callTimeout = Duration(seconds: 30);

  /// 通话最长时长。
  ///
  /// 超过此时长自动结束通话，避免资源占用。
  /// 企业级场景建议 24 小时
  static const Duration callMaxDuration = Duration(hours: 24);

  /// 通话铃声资源路径。
  ///
  /// 来电时播放的铃声，需要循环播放直到接听或拒绝。
  static const String callRingtoneAsset = 'assets/sounds/call_ringtone.mp3';

  /// 通话结束铃声资源路径。
  ///
  /// 通话结束时播放的提示音。
  static const String callEndSoundAsset = 'assets/sounds/call_end.mp3';

  /// 是否启用通话录制。
  ///
  /// 企业级场景可根据合规要求开启通话录制。
  /// 注意：开启录制需要告知用户并符合隐私政策。
  static const bool callRecordingEnabled = false;

  /// 通话录制质量。
  ///
  /// 取值范围 1-5，5 为最高质量。
  /// 建议企业场景使用 3（平衡质量和存储空间）。
  static const int callRecordingQuality = 3;

  /// 通话视频最小码率（bps）。
  ///
  /// 弱网环境下保证最低视频质量。
  static const int callVideoMinBitrate = 300 * 1000; // 300 kbps

  /// 通话视频起始码率（bps）。
  ///
  /// 正常网络环境下的初始视频码率。
  static const int callVideoStartBitrate = 1000 * 1000; // 1 Mbps

  /// 通话视频最大码率（bps）。
  ///
  /// 良好网络环境下的最高视频码率。
  static const int callVideoMaxBitrate = 2000 * 1000; // 2 Mbps

  /// 1v1 通话最大参与人数。
  static const int callMaxParticipantsOneOnOne = 2;

  /// 群组通话最大参与人数。
  ///
  /// 对标微信/钉钉群组通话上限。
  static const int callMaxParticipantsGroupCall = 9;

  /// 视频会议最大参与人数。
  ///
  /// 企业级视频会议场景，支持更多参与者。
  static const int callMaxParticipantsVideoMeeting = 20;

  /// 腾讯地图相关配置。
  ///
  /// 参考文档：
  /// - JavaScript API GL: https://lbs.qq.com/webApi/javascriptGL/glGuide/glBasic
  /// - Static Map API V2: https://lbs.qq.com/service/staticV2/staticGuide/staticDoc
  ///
  /// Key 在腾讯位置服务控制台创建：https://lbs.qq.com/dev/console/application/mine
  /// JavaScript API GL 不需要勾选任何产品，直接创建 Key 即可使用。
  static const String tencentLbsKey = 'AU3BZ-QTLHT-GGJXH-VT5Q3-WLGEZ-JRBTA';

  /// JavaScript API GL 加载地址（Web 端 iframe / 移动端 WebView）。
  static String get tencentJsApiUrl =>
      'https://map.qq.com/api/gljs?v=1.exp&key=$tencentLbsKey';

  /// 静态图 API V2 基础 URL。
  static const String tencentStaticMapBaseUrl =
      'https://apis.map.qq.com/ws/staticmap/v2/';

  /// 逆地理编码 API 基础 URL。
  static const String tencentGeocoderBaseUrl =
      'https://apis.map.qq.com/ws/geocoder/v1/';

  /// 地点搜索 API 基础 URL。
  static const String tencentPlaceSearchBaseUrl =
      'https://apis.map.qq.com/ws/place/v1/search';

  /// 默认地图缩放级别。
  static const int tencentMapDefaultZoom = 15;

  /// 默认静态图尺寸（宽 x 高）。
  static const String tencentMapDefaultStaticSize = '300x150';

  /// 消息气泡缩略图尺寸。
  static const String tencentMapThumbnailSize = '200x100';

  /// WebSocket 心跳与连接治理配置。
  ///
  /// 说明：
  /// 1. 15s 心跳 + 35s 超时（2 个心跳周期 + 5s 容忍），大幅缩短弱网/TCP 假死断线感知时间。
  /// 2. 重连采用指数退避，避免服务端故障时形成雪崩重试。
  static const Duration socketHeartbeatInterval = Duration(seconds: 15);
  static const Duration socketHeartbeatTimeout = Duration(seconds: 35);
  static const Duration socketAuthTimeout = Duration(seconds: 8);
  static const Duration socketReconnectBaseDelay = Duration(seconds: 2);
  static const Duration socketReconnectMaxDelay = Duration(seconds: 30);
  static const int socketMaxReconnectAttempts = 10;

  /// 是否启用租户头。
  static const bool tenantEnabled = true;

  /// HTTP 超时配置。
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  /// 统一请求头键名。
  static const String authorizationHeader = 'Authorization';
  static const String tenantIdHeader = 'tenant-id';
  static const String deviceIdHeader = 'device-id';
  static const String deviceTypeHeader = 'device-type';
  static const String localeHeader = 'Accept-Language';
  static const String requestIdHeader = 'X-Request-Id';

  /// 鉴权头白名单。
  ///
  /// 这些接口不拼接 `Authorization`。
  static const List<String> authorizationHeaderWhiteList = <String>[
    '/system/captcha/',
    '/system/auth/login',
    '/system/auth/login-config',
    '/system/auth/sms-login',
    '/system/auth/send-sms-code',
    '/system/auth/send-reset-email-code',
    '/system/auth/reset-password',
    '/system/auth/refresh-token',
    '/system/tenant/get-id-by-name',
    '/system/register/',
    '/system/app-release/check',
  ];

  /// 租户头白名单。
  ///
  /// 这些接口不拼接 `tenant-id`。
  static const List<String> tenantHeaderWhiteList = <String>[
    '/system/captcha/',
    '/system/auth/login',
    '/system/auth/login-config',
    '/system/auth/logout',
    '/system/auth/sms-login',
    '/system/auth/send-sms-code',
    '/system/auth/send-reset-email-code',
    '/system/auth/reset-password',
    '/system/auth/refresh-token',
    '/system/tenant/get-id-by-name',
    '/system/register/',
    '/system/app-release/check',
  ];

  /// Bearer Token 统一拼接方式。
  static String formatAuthorization(String token) {
    return 'Bearer $token';
  }

  /// 是否应该拼接鉴权头。
  static bool shouldAttachAuthorizationHeader(String? path) {
    if (path == null || path.isEmpty) {
      return false;
    }
    for (final item in authorizationHeaderWhiteList) {
      if (path.contains(item)) {
        return false;
      }
    }
    return true;
  }

  /// 是否应该拼接租户头。
  static bool shouldAttachTenantHeader(String? path) {
    if (!tenantEnabled || path == null || path.isEmpty) {
      return false;
    }
    for (final item in tenantHeaderWhiteList) {
      if (path.contains(item)) {
        return false;
      }
    }
    return true;
  }

  /// 统一判断请求头是否已存在。
  ///
  /// Dio 中 header key 可能出现大小写差异，这里做一次规范化判断。
  static bool containsHeader(Map<String, dynamic> headers, String headerName) {
    final expected = headerName.toLowerCase();
    for (final key in headers.keys) {
      if (key.toLowerCase() == expected) {
        return true;
      }
    }
    return false;
  }

  /// 统一写入请求头，避免出现大小写不同导致的重复键。
  static void putHeader(
    Map<String, dynamic> headers,
    String headerName,
    String value,
  ) {
    final expected = headerName.toLowerCase();
    final duplicatedKeys = headers.keys
        .where((key) => key.toLowerCase() == expected)
        .toList(growable: false);
    for (final key in duplicatedKeys) {
      headers.remove(key);
    }
    headers[headerName] = value;
  }
}
