import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/network/api_result.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';

final bpmApiClientProvider = Provider<BpmApiClient>((ref) {
  return BpmApiClient(ref.watch(dioProvider));
});

class BpmApiClient {
  BpmApiClient(this._dio);

  final Dio _dio;

  Future<int> fetchPendingCount() async {
    final response = await _dio.get<Map<String, dynamic>>('/bpm/pending-count');
    final result = ApiResult.fromJson<int>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is num) return raw.toInt();
        return int.tryParse('${raw ?? 0}') ?? 0;
      },
    );
    return result.requireData();
  }

  Future<List<BpmProcessCategory>> fetchCategoryLaunchList() async {
    final response =
        await _dio.post<Map<String, dynamic>>('/bpm/category-launch-list', data: const {});
    final result = ApiResult.fromJson<List<BpmProcessCategory>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((e) => BpmProcessCategory.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      },
    );
    return result.requireData();
  }

  Future<BpmPageResult<BpmTaskItem>> fetchTaskPage(
    BpmTabKind tab, {
    int pageNum = 1,
    int pageSize = 20,
    String? keyword,
  }) async {
    final path = switch (tab) {
      BpmTabKind.pending => '/bpm/pending-approval/page',
      BpmTabKind.approved => '/bpm/approved/page',
      BpmTabKind.myApplication => '/bpm/my-application/page',
      BpmTabKind.cc => '/bpm/cc/page',
    };
    final response = await _dio.post<Map<String, dynamic>>(
      path,
      data: {
        'pageNum': pageNum,
        'pageSize': pageSize,
        'data': {
          if (keyword != null && keyword.trim().isNotEmpty) 'processName': keyword.trim(),
        },
      },
    );
    final result = ApiResult.fromJson<BpmPageResult<BpmTaskItem>>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
        final rawList = map['records'] ?? map['list'] ?? const [];
        final records = rawList is List
            ? rawList
                .whereType<Map>()
                .map((e) => BpmTaskItem.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : <BpmTaskItem>[];
        return BpmPageResult<BpmTaskItem>(
          records: records,
          total: (map['total'] as num?)?.toInt() ?? records.length,
          current: (map['current'] as num?)?.toInt() ?? pageNum,
          size: (map['size'] as num?)?.toInt() ?? pageSize,
        );
      },
    );
    return result.requireData();
  }

  Future<BpmApprovalDetail> fetchApprovalInfo({
    required String instanceId,
    String? taskId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/approval-info',
      data: {
        'instanceId': instanceId,
        if (taskId != null && taskId.isNotEmpty) 'taskId': taskId,
      },
    );
    final result = ApiResult.fromJson<BpmApprovalDetail>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
        return BpmApprovalDetail.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<String> launchProcess({
    required String processId,
    required Map<String, dynamic> formData,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/launch',
      data: {
        'processId': processId,
        'formData': formData,
      },
    );
    final result = ApiResult.fromJson<String>(
      response.data ?? const {},
      dataParser: (raw) => '${raw ?? ''}',
    );
    return result.requireData();
  }

  Future<bool> consentTask({
    required String taskId,
    String? opinion,
    Map<String, dynamic>? formData,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/consent',
      data: {
        'taskId': taskId,
        if (opinion != null && opinion.isNotEmpty) 'opinion': opinion,
        if (formData != null && formData.isNotEmpty) 'formData': formData,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> rejectTask({
    required String taskId,
    required String opinion,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/rejection',
      data: {
        'taskId': taskId,
        'opinion': opinion,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> rollbackTask({
    required String taskId,
    required String nodeKey,
    String? opinion,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/rollback',
      data: {
        'taskId': taskId,
        'nodeKey': nodeKey,
        if (opinion != null && opinion.isNotEmpty) 'opinion': opinion,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> transferTask({
    required String taskId,
    required String assigneeId,
    required String assigneeName,
    String? opinion,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/transfer',
      data: {
        'taskId': taskId,
        'assigneeId': assigneeId,
        'assignee': assigneeName,
        if (opinion != null && opinion.isNotEmpty) 'opinion': opinion,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> revokeInstance({
    required String instanceId,
    String? opinion,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/revoke',
      data: {
        'instanceId': instanceId,
        if (opinion != null && opinion.isNotEmpty) 'opinion': opinion,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<BpmTransferConfig?> fetchMyTransferConfig() async {
    final response = await _dio.get<Map<String, dynamic>>('/bpm/transfer-configure/my');
    final result = ApiResult.fromJson<BpmTransferConfig?>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! Map) return null;
        return BpmTransferConfig.fromJson(Map<String, dynamic>.from(raw));
      },
    );
    return result.requireData();
  }

  Future<bool> saveMyTransferConfig(BpmTransferConfig config) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/transfer-configure/save-my',
      data: config.toJson(),
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }
}
