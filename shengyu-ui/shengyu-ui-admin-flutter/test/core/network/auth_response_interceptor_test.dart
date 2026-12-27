import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_refresh_service.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_remote_data_source.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/auth/refresh_token_coordinator.dart';
import 'package:shengyu_ui_admin_im/core/auth/session_cleanup_service.dart';
import 'package:shengyu_ui_admin_im/core/auth/token_storage.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/core/network/interceptors/auth_interceptor.dart';
import 'package:shengyu_ui_admin_im/core/platform/device_info_service.dart';

class _NoopTokenStorage extends TokenStorage {
  _NoopTokenStorage() : super(const FlutterSecureStorage());

  @override
  Future<void> clear() async {}

  @override
  Future<AuthSession?> readSession() async => null;

  @override
  Future<void> saveSession(AuthSession session) async {}
}

class _StubDeviceInfoService extends DeviceInfoService {
  _StubDeviceInfoService();

  @override
  Future<DeviceInfo> getOrCreate() async => const DeviceInfo(
        deviceId: 'test-device',
        deviceType: 1,
        deviceName: 'Test Phone',
        clientVersion: '1.0.0',
      );
}

class _FakeAuthSessionController extends AuthSessionController {
  _FakeAuthSessionController(AuthSession initial)
      : super(_NoopTokenStorage(), _StubDeviceInfoService()) {
    state = initial;
  }

  int clearCount = 0;

  @override
  Future<void> clearSession() async {
    clearCount++;
    state = AuthSession.anonymous();
  }
}

class _FakeAuthRefreshService extends AuthRefreshService {
  _FakeAuthRefreshService(Ref ref, this.onRefresh)
      : super(ref, _UnusedRemoteDataSource());

  final Future<AuthSession> Function() onRefresh;
  int calls = 0;

  @override
  Future<AuthSession> refreshCurrentSession() async {
    calls++;
    return onRefresh();
  }
}

class _UnusedRemoteDataSource extends AuthRemoteDataSource {
  _UnusedRemoteDataSource() : super(Dio());
}

class _NoopSessionCleanupService extends SessionCleanupService {
  _NoopSessionCleanupService(super.ref);

  int clearAllCalls = 0;

  @override
  void forceClearAllUserScopes() {
    clearAllCalls++;
  }
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'decrypted business code 401 refreshes token and retries with fresh header',
    () async {
      final sessionCtrl = _FakeAuthSessionController(
        AuthSession.anonymous().copyWith(
          userId: '1001',
          accessToken: 'expired-token',
          refreshToken: 'valid-refresh',
          tenantId: '1',
        ),
      );
      final coordinator = RefreshTokenCoordinator();
      late _FakeAuthRefreshService refreshService;

      var attempt = 0;
      final container = ProviderContainer(
        overrides: [
          authSessionProvider.overrideWith((_) => sessionCtrl),
          refreshTokenCoordinatorProvider.overrideWithValue(coordinator),
          authRefreshServiceProvider.overrideWith((ref) {
            refreshService = _FakeAuthRefreshService(ref, () async {
              final refreshed = AuthSession.anonymous().copyWith(
                userId: '1001',
                accessToken: 'fresh-token',
                refreshToken: 'fresh-refresh',
                tenantId: '1',
              );
              sessionCtrl.state = refreshed;
              return refreshed;
            });
            return refreshService;
          }),
          sessionCleanupServiceProvider.overrideWith(
            (ref) => _NoopSessionCleanupService(ref),
          ),
          dioProvider.overrideWith((ref) {
            final dio =
                Dio(BaseOptions(baseUrl: 'http://MacBook-Pro-3.local:48080'));
            dio.httpClientAdapter = _StubAdapter((options) {
              attempt++;
              if (attempt == 1) {
                return ResponseBody.fromString(
                  '{"code":401,"msg":"账号未登录"}',
                  200,
                  headers: {
                    Headers.contentTypeHeader: [Headers.jsonContentType],
                  },
                );
              }
              expect(options.headers['Authorization'], 'Bearer fresh-token');
              return ResponseBody.fromString(
                '{"code":0,"data":{"ok":true},"msg":""}',
                200,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            });
            final authInterceptor = AuthInterceptor(ref, coordinator, dio: dio);
            dio.interceptors.addAll([
              authInterceptor,
              authInterceptor.createResponseInterceptor(),
            ]);
            return dio;
          }),
        ],
      );
      addTearDown(container.dispose);

      final client = container.read(dioProvider);
      final response = await client.get<Map<String, dynamic>>('/admin-api/test');

      expect(refreshService.calls, 1);
      expect(attempt, 2);
      expect(response.data?['code'], 0);
      expect(sessionCtrl.clearCount, 0);
    },
  );

  test(
    'decrypted business code 401 clears session when refresh fails with StateError',
    () async {
      final sessionCtrl = _FakeAuthSessionController(
        AuthSession.anonymous().copyWith(
          userId: '1001',
          accessToken: 'expired-token',
          refreshToken: '',
          tenantId: '1',
        ),
      );
      final coordinator = RefreshTokenCoordinator();
      late _FakeAuthRefreshService refreshService;
      late _NoopSessionCleanupService cleanupService;

      final container = ProviderContainer(
        overrides: [
          authSessionProvider.overrideWith((_) => sessionCtrl),
          refreshTokenCoordinatorProvider.overrideWithValue(coordinator),
          authRefreshServiceProvider.overrideWith((ref) {
            refreshService = _FakeAuthRefreshService(
              ref,
              () async => throw StateError('Missing refresh token'),
            );
            return refreshService;
          }),
          sessionCleanupServiceProvider.overrideWith((ref) {
            cleanupService = _NoopSessionCleanupService(ref);
            return cleanupService;
          }),
          dioProvider.overrideWith((ref) {
            final dio =
                Dio(BaseOptions(baseUrl: 'http://MacBook-Pro-3.local:48080'));
            dio.httpClientAdapter = _StubAdapter(
              (_) => ResponseBody.fromString(
                '{"code":401,"msg":"账号未登录"}',
                200,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              ),
            );
            final authInterceptor = AuthInterceptor(ref, coordinator, dio: dio);
            dio.interceptors.addAll([
              authInterceptor,
              authInterceptor.createResponseInterceptor(),
            ]);
            return dio;
          }),
        ],
      );
      addTearDown(container.dispose);

      final client = container.read(dioProvider);
      final response = await client.get<Map<String, dynamic>>('/admin-api/test');
      // 等待异步会话清理微任务完成
      await Future<void>.delayed(Duration.zero);

      expect(response.data?['code'], 401);
      expect(refreshService.calls, 1);
      expect(sessionCtrl.clearCount, 1);
      expect(cleanupService.clearAllCalls, 1);
      expect(container.read(authSessionProvider).isAuthenticated, isFalse);
    },
  );
}
