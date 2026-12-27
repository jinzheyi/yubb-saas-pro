import 'package:dio/dio.dart';
import 'package:shengyu_ui_admin_im/core/network/api_result.dart';
import 'package:shengyu_ui_admin_im/features/im/device/domain/device_info.dart';

class DeviceRemoteDataSource {
  const DeviceRemoteDataSource({required this.dio});

  final Dio dio;

  Future<List<DeviceInfo>> getDeviceList() async {
    final response = await dio.get('/system/im/device/list');
    final result = ApiResult.fromJson<List<DeviceInfo>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        if (raw is List) {
          return raw
              .whereType<Map<String, dynamic>>()
              .map((json) => DeviceInfo.fromJson(json))
              .toList(growable: false);
        }
        return <DeviceInfo>[];
      },
    );
    return result.requireData();
  }

  Future<void> kickDevice(int deviceType, {String? deviceId}) async {
    final queryParameters = <String, dynamic>{'deviceType': deviceType};
    if (deviceId != null) {
      queryParameters['deviceId'] = deviceId;
    }
    await dio.post(
      '/system/im/device/kick',
      queryParameters: queryParameters,
    );
  }

  /// 批量查询用户在线状态（对齐后端 AppImDeviceController.getOnlineStatus）
  Future<Map<String, bool>> getOnlineStatus(List<String> userIds) async {
    if (userIds.isEmpty) return const {};
    final response = await dio.get(
      '/system/im/device/online-status',
      queryParameters: {'userIds': userIds.join(',')},
    );
    final result = ApiResult.fromJson<Map<String, bool>>(
      response.data as Map<String, dynamic>,
      dataParser: (raw) {
        if (raw is! List) return const {};
        final map = <String, bool>{};
        for (final item in raw) {
          if (item is Map) {
            final uid = item['userId']?.toString() ?? '';
            if (uid.isNotEmpty) {
              map[uid] = item['online'] == true;
            }
          }
        }
        return map;
      },
    );
    return result.requireData();
  }
}
