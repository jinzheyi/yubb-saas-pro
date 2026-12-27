import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_refresh_service.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/auth/refresh_token_coordinator.dart';
import 'package:shengyu_ui_admin_im/core/auth/session_cleanup_service.dart';
import 'package:shengyu_ui_admin_im/core/network/api_exception.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/providers/livekit_call_session_coordinator.dart';

/// 请求阶段挂载 Authorization 请求头（位于 ApiSecurityInterceptor 之前）
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._ref, this._refreshTokenCoordinator, {Dio? dio})
      : _dio = dio;

  final Ref _ref;
  final RefreshTokenCoordinator _refreshTokenCoordinator;
  final Dio? _dio;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final session = _ref.read(authSessionProvider);
    if (AppConfig.shouldAttachAuthorizationHeader(options.path) &&
        session.accessToken.isNotEmpty &&
        !AppConfig.containsHeader(
          options.headers,
          AppConfig.authorizationHeader,
        )) {
      AppConfig.putHeader(
        options.headers,
        AppConfig.authorizationHeader,
        AppConfig.formatAuthorization(session.accessToken),
      );
    }
    handler.next(options);
  }

  /// 兼容未挂在 ApiSecurityInterceptor 后的调用方（如独立 Dio / 单测）
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (response.requestOptions.extra['_authResponseHandled'] == true) {
      handler.next(response);
      return;
    }
    handler.next(response);
  }

  AuthResponseInterceptor createResponseInterceptor() =>
      AuthResponseInterceptor(_ref, _refreshTokenCoordinator, dio: _dio);
}

/// 响应阶段 401 会话失效统一拦截器（严格注册在 ApiSecurityInterceptor 之后，
/// 确保此时 response.data 已被 AES-256-GCM 解密为明文 CommonResult JSON）
class AuthResponseInterceptor extends Interceptor {
  AuthResponseInterceptor(
    this._ref,
    this._refreshTokenCoordinator, {
    Dio? dio,
  }) : _dio = dio;

  final Ref _ref;
  final RefreshTokenCoordinator _refreshTokenCoordinator;
  final Dio? _dio;

  int? _extractBusinessCode(Object? data) {
    if (data is Map) {
      final raw = data['code'];
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw.trim());
    }
    return null;
  }

  String? _readAuthorizationHeader(Map<String, dynamic> headers) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() ==
          AppConfig.authorizationHeader.toLowerCase()) {
        return entry.value?.toString();
      }
    }
    return null;
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final requestOptions = response.requestOptions;
    requestOptions.extra['_authResponseHandled'] = true;

    final code = _extractBusinessCode(response.data);
    if (code != 401 ||
        !AppConfig.shouldAttachAuthorizationHeader(requestOptions.path) ||
        requestOptions.path.contains('/system/auth/refresh-token')) {
      handler.next(response);
      return;
    }

    // 已重试过一次但依然返回 401 -> 明确会话失效，直接清理会话并跳转登录页
    if (requestOptions.extra['retried'] == true) {
      final failedAuth = _readAuthorizationHeader(requestOptions.headers);
      unawaited(_clearInvalidSession(failedAuth));
      handler.next(response);
      return;
    }

    _retryWithRefreshedSession(requestOptions).then(handler.resolve).catchError(
      (Object error) {
        _handleRefreshFailure(error, requestOptions);
        handler.next(response);
      },
    );
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode;
    final bodyCode = _extractBusinessCode(err.response?.data);
    if (statusCode != 401 && bodyCode != 401) {
      handler.next(err);
      return;
    }
    final requestOptions = err.requestOptions;
    if (!AppConfig.shouldAttachAuthorizationHeader(requestOptions.path) ||
        requestOptions.path.contains('/system/auth/refresh-token')) {
      handler.next(err);
      return;
    }
    if (requestOptions.extra['retried'] == true) {
      final failedAuth = _readAuthorizationHeader(requestOptions.headers);
      unawaited(_clearInvalidSession(failedAuth));
      handler.next(err);
      return;
    }

    _retryWithRefreshedSession(requestOptions).then(handler.resolve).catchError(
      (Object error) {
        _handleRefreshFailure(error, requestOptions);
        handler.next(err);
      },
    );
  }

  void _handleRefreshFailure(Object error, RequestOptions requestOptions) {
    // 刷新令牌缺失、已过期或服务端明确拒绝（400/401）时清理会话；纯网络抖动不强退
    final isAuthInvalid = error is StateError ||
        (error is ApiException && (error.code == 400 || error.code == 401)) ||
        (error is DioException &&
            (error.response?.statusCode == 401 ||
                _extractBusinessCode(error.response?.data) == 401 ||
                _extractBusinessCode(error.response?.data) == 400));
    if (!isAuthInvalid) {
      return;
    }
    final failedAuthorization = _readAuthorizationHeader(requestOptions.headers);
    unawaited(_clearInvalidSession(failedAuthorization));
  }

  Future<void> _clearInvalidSession(String? failedAuthorization) async {
    final current = _ref.read(authSessionProvider);
    if (!current.isAuthenticated) {
      return;
    }
    if (failedAuthorization != null &&
        failedAuthorization.isNotEmpty &&
        failedAuthorization !=
            AppConfig.formatAuthorization(current.accessToken)) {
      return;
    }
    try {
      await _ref
          .read(liveKitCallSessionCoordinatorProvider)
          .forceEndOnSessionTerminated();
    } catch (_) {
      // 通话清理异常不得阻断会话退出
    }
    try {
      await _ref.read(imSocketClientProvider).disconnect();
    } catch (_) {
      // 长连断开异常不得阻断会话退出
    }
    await _ref.read(authSessionProvider.notifier).clearSession();
    try {
      _ref.read(sessionCleanupServiceProvider).forceClearAllUserScopes();
    } catch (_) {}
  }

  Future<Response<dynamic>> _retryWithRefreshedSession(
    RequestOptions requestOptions,
  ) async {
    final session = await _refreshTokenCoordinator.refresh(() {
      return _ref.read(authRefreshServiceProvider).refreshCurrentSession();
    });
    AppConfig.putHeader(
      requestOptions.headers,
      AppConfig.authorizationHeader,
      AppConfig.formatAuthorization(session.accessToken),
    );
    if (session.tenantId.isNotEmpty &&
        AppConfig.shouldAttachTenantHeader(requestOptions.path)) {
      AppConfig.putHeader(
        requestOptions.headers,
        AppConfig.tenantIdHeader,
        session.tenantId,
      );
    }
    // 还原明文 body 与重试标记，确保 ApiSecurityInterceptor 重新加密签名
    if (requestOptions.extra.containsKey('_secPlainData')) {
      requestOptions.data = requestOptions.extra['_secPlainData'];
    }
    requestOptions.extra.remove('_secRetried');
    requestOptions.extra['retried'] = true;
    final Dio targetDio = _dio ?? _ref.read(dioProvider);
    return targetDio.fetch<dynamic>(requestOptions);
  }
}
