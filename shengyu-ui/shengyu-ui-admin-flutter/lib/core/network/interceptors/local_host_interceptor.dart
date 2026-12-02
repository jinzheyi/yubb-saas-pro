import 'package:dio/dio.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';

/// 本地局域网环境自动发现与 Wi-Fi 切换自愈拦截器。
///
/// 1. 请求前同步最新的 `AppConfig.apiBaseUrl` 到 `dio.options.baseUrl` 与 `options.baseUrl`；
/// 2. 当发生连接超时/连接失败（如切换 Wi-Fi 导致开发机 IP 变更）时，
///    自动重新通过 mDNS 解析开发机当前 IP 并重试一次请求。
class LocalHostInterceptor extends Interceptor {
  LocalHostInterceptor(this._dio);

  static const String _retriedKey = '_retriedLocalHost';
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (AppConfig.isLocalEnv) {
      await AppConfig.ensureLocalHostResolved();
      final latestBaseUrl = AppConfig.apiBaseUrl;
      if (_dio.options.baseUrl != latestBaseUrl) {
        _dio.options.baseUrl = latestBaseUrl;
      }
      if (options.baseUrl != latestBaseUrl) {
        options.baseUrl = latestBaseUrl;
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!AppConfig.isLocalEnv ||
        err.requestOptions.extra[_retriedKey] == true ||
        !_isNetworkConnectionError(err)) {
      handler.next(err);
      return;
    }

    final previousBaseUrl = err.requestOptions.baseUrl;
    await AppConfig.refreshLocalHost();
    final latestBaseUrl = AppConfig.apiBaseUrl;
    _dio.options.baseUrl = latestBaseUrl;

    if (latestBaseUrl != previousBaseUrl) {
      final retryOptions = err.requestOptions.copyWith(
        baseUrl: latestBaseUrl,
        extra: <String, dynamic>{
          ...err.requestOptions.extra,
          _retriedKey: true,
        },
      );
      try {
        final response = await _dio.fetch<dynamic>(retryOptions);
        handler.resolve(response);
        return;
      } catch (retryError) {
        if (retryError is DioException) {
          handler.next(retryError);
          return;
        }
      }
    }

    handler.next(err);
  }

  bool _isNetworkConnectionError(DioException err) {
    return err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.unknown;
  }
}
