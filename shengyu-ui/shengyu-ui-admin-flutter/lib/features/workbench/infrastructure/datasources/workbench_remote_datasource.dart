import 'package:dio/dio.dart';
import 'package:shengyu_ui_admin_im/core/network/api_result.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';

class WorkbenchRemoteDataSource {
  WorkbenchRemoteDataSource(this._dio);

  final Dio _dio;

  Future<WorkbenchHomeSnapshot> fetchHome() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/system/workbench/home',
    );
    final result = ApiResult.fromJson<WorkbenchHomeSnapshot>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        return WorkbenchHomeSnapshot.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<void> savePreference({
    required List<String> commonAppCodes,
    String layoutMode = 'GRID',
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/system/workbench/preference',
      data: {
        'commonAppCodes': commonAppCodes,
        'layoutMode': layoutMode,
      },
    );
    ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    ).requireData();
  }

  Future<WorkbenchSearchResult> search(String keyword) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/system/workbench/search',
      queryParameters: {'keyword': keyword},
    );
    final result = ApiResult.fromJson<WorkbenchSearchResult>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        return WorkbenchSearchResult.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<({List<EnterpriseFileItem> list, int total})> fetchEnterpriseFiles({
    int pageNo = 1,
    int pageSize = 20,
    String? fileName,
    String? fileType,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/system/im/group/file/my-enterprise-files',
      queryParameters: {
        'pageNo': pageNo,
        'pageSize': pageSize,
        if (fileName != null && fileName.trim().isNotEmpty)
          'fileName': fileName.trim(),
        if (fileType != null && fileType.trim().isNotEmpty)
          'fileType': fileType.trim(),
      },
    );
    final result = ApiResult.fromJson<({List<EnterpriseFileItem> list, int total})>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        final rawList = map['list'] ?? const [];
        final items = rawList is List
            ? rawList
                .whereType<Map>()
                .map(
                  (e) => EnterpriseFileItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
            : <EnterpriseFileItem>[];
        return (
          list: items,
          total: (map['total'] as num?)?.toInt() ?? items.length,
        );
      },
    );
    return result.requireData();
  }
}
