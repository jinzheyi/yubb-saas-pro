import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_token_dto.dart';
import 'package:shengyu_ui_admin_im/core/auth/permission_info_dto.dart';
import 'package:shengyu_ui_admin_im/core/auth/tenant_list_item_dto.dart';
import 'package:shengyu_ui_admin_im/core/network/api_result.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSource(ref.read(dioProvider));
});

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AuthTokenDto> login({
    required String username,
    required String password,
    required int deviceType,
    required String deviceId,
    required String clientVersion,
  }) async {
    final response = await _dio.post(
      '/system/auth/login',
      data: {
        'username': username,
        'password': password,
        'deviceType': deviceType,
        'deviceId': deviceId,
        'clientVersion': clientVersion,
      },
    );
    final result = ApiResult.fromJson<AuthTokenDto>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        return AuthTokenDto.fromJson(raw as Map<String, dynamic>? ?? const {});
      },
    );
    return result.requireData();
  }

  Future<void> sendRegisterEmailCode({required String email}) async {
    final response = await _dio.post(
      '/system/register/send-email-code',
      data: {'email': email},
    );
    final result = ApiResult.fromJson<bool>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => raw == true,
    );
    result.requireData();
  }

  Future<Map<String, dynamic>> registerTenant({
    required String username,
    required String emailCode,
    required String nickname,
    required String tenantName,
    String? mobile,
    required int deviceType,
    required String deviceId,
    required String clientVersion,
  }) async {
    final response = await _dio.post(
      '/system/register/tenant',
      data: {
        'username': username,
        'emailCode': emailCode,
        'nickname': nickname,
        'tenantName': tenantName,
        if (mobile != null && mobile.trim().isNotEmpty) 'mobile': mobile,
        'deviceType': deviceType,
        'deviceId': deviceId,
        'clientVersion': clientVersion,
      },
    );
    final result = ApiResult.fromJson<Map<String, dynamic>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => Map<String, dynamic>.from(raw as Map? ?? const {}),
    );
    return result.requireData();
  }

  Future<Map<String, dynamic>> joinTenantByInvite({
    required String email,
    required String emailCode,
    required String inviteCode,
    String? nickname,
  }) async {
    final response = await _dio.post(
      '/system/register/join-by-invite',
      data: {
        'email': email,
        'emailCode': emailCode,
        'inviteCode': inviteCode,
        if (nickname != null && nickname.trim().isNotEmpty)
          'nickname': nickname.trim(),
      },
    );
    final result = ApiResult.fromJson<Map<String, dynamic>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => Map<String, dynamic>.from(raw as Map? ?? const {}),
    );
    return result.requireData();
  }

  Future<AuthTokenDto> refreshToken({
    required String refreshToken,
    String? tenantId,
  }) async {
    final response = await _dio.post(
      '/system/auth/refresh-token',
      queryParameters: {'refreshToken': refreshToken},
      options: Options(
        headers: _buildPermissionHeaders(
          path: '/system/auth/refresh-token',
          tenantId: tenantId,
        ),
      ),
    );
    final result = ApiResult.fromJson<AuthTokenDto>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        return AuthTokenDto.fromJson(raw as Map<String, dynamic>? ?? const {});
      },
    );
    return result.requireData();
  }

  Future<PermissionInfoDto> getPermissionInfo() async {
    return getPermissionInfoWithSession();
  }

  Future<PermissionInfoDto> getPermissionInfoWithSession({
    String? accessToken,
    String? tenantId,
  }) async {
    final response = await _dio.get(
      '/system/auth/get-permission-info',
      options: Options(
        headers: _buildPermissionHeaders(
          path: '/system/auth/get-permission-info',
          accessToken: accessToken,
          tenantId: tenantId,
        ),
      ),
    );
    final result = ApiResult.fromJson<PermissionInfoDto>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        return PermissionInfoDto.fromJson(
          raw as Map<String, dynamic>? ?? const {},
        );
      },
    );
    return result.requireData();
  }

  Map<String, dynamic> _buildPermissionHeaders({
    required String path,
    String? accessToken,
    String? tenantId,
  }) {
    final headers = <String, dynamic>{};
    if (accessToken != null &&
        accessToken.isNotEmpty &&
        AppConfig.shouldAttachAuthorizationHeader(path)) {
      AppConfig.putHeader(
        headers,
        AppConfig.authorizationHeader,
        AppConfig.formatAuthorization(accessToken),
      );
    }
    if (tenantId != null &&
        tenantId.isNotEmpty &&
        AppConfig.shouldAttachTenantHeader(path)) {
      AppConfig.putHeader(headers, AppConfig.tenantIdHeader, tenantId);
    }
    return headers;
  }

  /// 获取租户列表
  Future<List<TenantListItemDto>> getMyTenantList() async {
    final response = await _dio.get('/system/user/get-my-tenant-list');
    final result = ApiResult.fromJson<List<TenantListItemDto>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        if (raw is! List) return [];
        return raw
            .whereType<Map>()
            .map(
              (e) => TenantListItemDto.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      },
    );
    return result.requireData();
  }

  /// 获取平台端动态配置的租户登录方式
  Future<Map<String, dynamic>> getLoginConfig() async {
    final response = await _dio.get('/system/auth/login-config');
    final result = ApiResult.fromJson<Map<String, dynamic>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => Map<String, dynamic>.from(raw as Map? ?? const {}),
    );
    return result.requireData();
  }

  /// 发送短信登录验证码
  Future<void> sendSmsCode({
    required String mobile,
    int scene = 21,
  }) async {
    final response = await _dio.post(
      '/system/auth/send-sms-code',
      data: {'mobile': mobile, 'scene': scene},
    );
    ApiResult.fromJson<bool>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => raw == true,
    ).requireData();
  }

  /// 发送忘记密码邮箱验证码
  Future<void> sendResetEmailCode({required String email}) async {
    final response = await _dio.post(
      '/system/auth/send-reset-email-code',
      data: {'email': email},
    );
    ApiResult.fromJson<bool>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => raw == true,
    ).requireData();
  }

  /// 忘记密码重置（支持邮箱或短信验证码）
  Future<void> resetPassword({
    String? email,
    String? mobile,
    required String code,
    required String password,
  }) async {
    final response = await _dio.post(
      '/system/auth/reset-password',
      data: {
        if (email != null && email.isNotEmpty) 'email': email,
        if (mobile != null && mobile.isNotEmpty) 'mobile': mobile,
        'code': code,
        'password': password,
      },
    );
    ApiResult.fromJson<bool>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => raw == true,
    ).requireData();
  }

  /// 短信验证码登录
  Future<AuthTokenDto> smsLogin({
    required String mobile,
    required String code,
    required int deviceType,
    required String deviceId,
    required String clientVersion,
  }) async {
    final response = await _dio.post(
      '/system/auth/sms-login',
      data: {
        'mobile': mobile,
        'code': code,
        'deviceType': deviceType,
        'deviceId': deviceId,
        'clientVersion': clientVersion,
      },
    );
    final result = ApiResult.fromJson<AuthTokenDto>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        return AuthTokenDto.fromJson(raw as Map<String, dynamic>? ?? const {});
      },
    );
    return result.requireData();
  }

  /// 扫码登录：App 端扫描 Web 二维码并标记为已扫码
  Future<Map<String, dynamic>> scanQrCode({required String qrId}) async {
    final response = await _dio.post(
      '/system/auth/qr/scan',
      data: {'qrId': qrId},
    );
    final result = ApiResult.fromJson<Map<String, dynamic>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => Map<String, dynamic>.from(raw as Map? ?? const {}),
    );
    return result.requireData();
  }

  /// 扫码登录：App 端确认登录（tenantId 保持 String 避免 Web 端 64 位雪花 ID 精度丢失）
  Future<void> confirmQrLogin({
    required String qrId,
    String? tenantId,
  }) async {
    final response = await _dio.post(
      '/system/auth/qr/confirm',
      data: {
        'qrId': qrId,
        if (tenantId != null && tenantId.isNotEmpty) 'tenantId': tenantId,
      },
    );
    ApiResult.fromJson<bool>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => raw == true,
    ).requireData();
  }

  /// 扫码登录：App 端取消登录
  Future<void> cancelQrLogin({required String qrId}) async {
    await _dio.post(
      '/system/auth/qr/cancel',
      data: {'qrId': qrId},
    );
  }

  /// 退出登录（吊销当前访问令牌）
  Future<void> logout() async {
    await _dio.post(
      '/system/auth/logout',
      options: Options(
        sendTimeout: const Duration(seconds: 2),
        receiveTimeout: const Duration(seconds: 2),
      ),
    );
  }

  /// 切换租户
  Future<AuthTokenDto> toTenant({required String tenantId}) async {
    final response = await _dio.post(
      '/system/auth/to-tenant',
      data: {'id': tenantId},
    );
    final result = ApiResult.fromJson<AuthTokenDto>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        return AuthTokenDto.fromJson(raw as Map<String, dynamic>? ?? const {});
      },
    );
    return result.requireData();
  }

  Future<Map<String, dynamic>> joinByInviteCode(String inviteCode) async {
    final response = await _dio.post(
      '/system/tenant-join/by-invite',
      data: {'inviteCode': inviteCode},
    );
    final result = ApiResult.fromJson<Map<String, dynamic>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => Map<String, dynamic>.from(raw as Map? ?? const {}),
    );
    return result.requireData();
  }

  Future<void> updatePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await _dio.put(
      '/system/user/profile/update-password',
      data: {'oldPassword': oldPassword, 'newPassword': newPassword},
    );
    final result = ApiResult.fromJson<bool>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) => raw == true,
    );
    result.requireData();
  }
}
