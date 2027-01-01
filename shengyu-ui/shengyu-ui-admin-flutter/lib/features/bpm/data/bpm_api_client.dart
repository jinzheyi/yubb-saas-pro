import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:shengyu_ui_admin_im/core/network/api_result.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_launch_route_engine.dart';

final bpmApiClientProvider = Provider<BpmApiClient>((ref) {
  return BpmApiClient(ref.watch(dioProvider));
});

class BpmApiClient {
  BpmApiClient(this._dio);

  final Dio _dio;
  static const _uuid = Uuid();

  Options _idempotentOptions() =>
      Options(headers: {'X-Idempotency-Key': _uuid.v4()});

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
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/category-launch-list',
      data: const {},
    );
    final result = ApiResult.fromJson<List<BpmProcessCategory>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (e) => BpmProcessCategory.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      },
    );
    return result.requireData();
  }

  Future<BpmProcessItem> fetchLaunchDetail(String processId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/launch-detail',
      queryParameters: {'id': processId},
    );
    final result = ApiResult.fromJson<BpmProcessItem>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        return BpmProcessItem.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<BpmLaunchOverview> fetchLaunchOverview() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/launch-favorite/overview',
    );
    final result = ApiResult.fromJson<BpmLaunchOverview>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        return BpmLaunchOverview.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<bool> toggleLaunchFavorite(String processId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/launch-favorite/toggle',
      queryParameters: {'processId': processId},
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<List<BpmLaunchPerson>> fetchSimpleRoles() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/role/simple-list',
    );
    final result = ApiResult.fromJson<List<BpmLaunchPerson>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (e) => BpmLaunchPerson(
                id: '${e['id'] ?? ''}',
                name: '${e['name'] ?? e['code'] ?? ''}',
              ),
            )
            .where((p) => p.id.isNotEmpty)
            .toList();
      },
    );
    return result.requireData();
  }

  Future<List<BpmNextNodePreview>> fetchNextNodes({
    String? processId,
    String? instanceId,
    required Map<String, dynamic> formData,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/next-nodes',
      data: {
        if (processId != null && processId.isNotEmpty)
          'processId': int.tryParse(processId) ?? processId,
        if (instanceId != null && instanceId.isNotEmpty)
          'instanceId': int.tryParse(instanceId) ?? instanceId,
        'args': formData,
        if (processId != null && processId.isNotEmpty)
          'processForm': jsonEncode({'formData': formData}),
      },
    );
    final result = ApiResult.fromJson<List<BpmNextNodePreview>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! Map) return const [];
        final nodes = raw['nodeModels'];
        if (nodes is! List) return const [];
        return nodes
            .whereType<Map>()
            .map(
              (e) => BpmNextNodePreview.fromJson(Map<String, dynamic>.from(e)),
            )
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
    String? createBy,
    int? instanceState,
    String? processCategoryId,
    String? beginTime,
    String? endTime,
    bool timeoutOnly = false,
  }) async {
    final path = switch (tab) {
      BpmTabKind.pending => '/bpm/pending-approval/page',
      BpmTabKind.approved => '/bpm/approved/page',
      BpmTabKind.myApplication => '/bpm/my-application/page',
      BpmTabKind.cc => '/bpm/cc/page',
      BpmTabKind.draft => '/bpm/my-application/page',
    };
    final effectiveState = tab == BpmTabKind.draft ? -1 : instanceState;
    final response = await _dio.post<Map<String, dynamic>>(
      path,
      data: {
        'page': pageNum,
        'pageSize': pageSize,
        'data': {
          if (keyword != null && keyword.trim().isNotEmpty)
            'processName': keyword.trim(),
          if (createBy != null && createBy.trim().isNotEmpty)
            'createBy': createBy.trim(),
          'instanceState': ?effectiveState,
          if (processCategoryId != null && processCategoryId.trim().isNotEmpty)
            'processCategoryId':
                int.tryParse(processCategoryId.trim()) ?? processCategoryId.trim(),
          if (beginTime != null && beginTime.trim().isNotEmpty)
            'beginTime': beginTime.trim(),
          if (endTime != null && endTime.trim().isNotEmpty)
            'endTime': endTime.trim(),
          if (timeoutOnly) 'timeout': true,
        },
      },
    );
    final result = ApiResult.fromJson<BpmPageResult<BpmTaskItem>>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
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
        'instanceId': int.tryParse(instanceId) ?? instanceId,
        if (taskId != null && taskId.isNotEmpty)
          'taskId': int.tryParse(taskId) ?? taskId,
      },
    );
    final result = ApiResult.fromJson<BpmApprovalDetail>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        return BpmApprovalDetail.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<String?> fetchFormTemplateSchema(String formTemplateId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/form-template/get',
      queryParameters: {'id': formTemplateId},
    );
    final result = ApiResult.fromJson<String?>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is Map) {
          return raw['formContent']?.toString();
        }
        return null;
      },
    );
    return result.requireData();
  }

  Future<List<BpmRollbackNode>> fetchPreviousNodes(String taskId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/previous-nodes/$taskId',
    );
    final result = ApiResult.fromJson<List<BpmRollbackNode>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((e) => BpmRollbackNode.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      },
    );
    return result.requireData();
  }

  /// 对齐后端 ProcessStartDTO：保留原 formStructure 并合入 formData（1:1 对齐 Web ItemDrawer.vue）
  Future<String> launchProcess({
    required String processId,
    required Map<String, dynamic> formData,
    String? originalProcessFormJson,
    String? instanceId,
    String? processName,
    String? title,
    bool urgent = false,
    bool saveAsDraft = false,
    Map<String, dynamic>? assigneeMap,
  }) async {
    Map<String, dynamic> wrappedForm = <String, dynamic>{};
    if (originalProcessFormJson != null &&
        originalProcessFormJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(originalProcessFormJson);
        if (decoded is Map) {
          wrappedForm = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    wrappedForm['formData'] = formData;

    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/launch',
      options: _idempotentOptions(),
      data: {
        'processId': int.tryParse(processId) ?? processId,
        if (instanceId != null && instanceId.isNotEmpty)
          'instanceId': int.tryParse(instanceId) ?? instanceId,
        if (processName != null && processName.isNotEmpty)
          'processName': processName,
        'processForm': jsonEncode(wrappedForm),
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'urgent': urgent,
        'saveAsDraft': saveAsDraft,
        if (assigneeMap != null && assigneeMap.isNotEmpty)
          'assigneeMap': assigneeMap,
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
    String? content,
    Map<String, dynamic>? formData,
    String? originalProcessFormJson,
    String? nodeSubFormData,
    String? signatureUrl,
    Map<String, dynamic>? assigneeMap,
    List<Map<String, dynamic>>? fileArgs,
    bool resubmit = false,
  }) async {
    String? encodedProcessForm;
    if (formData != null && formData.isNotEmpty) {
      Map<String, dynamic> wrapped = <String, dynamic>{};
      if (originalProcessFormJson != null &&
          originalProcessFormJson.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(originalProcessFormJson);
          if (decoded is Map) {
            wrapped = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}
      }
      wrapped['formData'] = formData;
      encodedProcessForm = jsonEncode(wrapped);
    }

    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/consent',
      options: _idempotentOptions(),
      data: {
        'taskId': int.tryParse(taskId) ?? taskId,
        if (content != null && content.isNotEmpty) 'content': content,
        'processForm': ?encodedProcessForm,
        if (nodeSubFormData != null && nodeSubFormData.isNotEmpty)
          'nodeSubFormData': nodeSubFormData,
        if (signatureUrl != null && signatureUrl.isNotEmpty)
          'signatureUrl': signatureUrl,
        if (assigneeMap != null && assigneeMap.isNotEmpty)
          'assigneeMap': assigneeMap,
        if (fileArgs != null && fileArgs.isNotEmpty) 'fileArgs': fileArgs,
        'resubmit': resubmit,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> rejectionTask({
    required String taskId,
    required String content,
    int? customRejectStart,
    String? nodeKey,
    List<Map<String, dynamic>>? fileArgs,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/rejection',
      options: _idempotentOptions(),
      data: {
        'taskId': int.tryParse(taskId) ?? taskId,
        'content': content,
        'customRejectStart': ?customRejectStart,
        if (nodeKey != null && nodeKey.isNotEmpty) 'nodeKey': nodeKey,
        if (fileArgs != null && fileArgs.isNotEmpty) 'fileArgs': fileArgs,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> refuseTask({
    required String taskId,
    required String content,
    List<Map<String, dynamic>>? fileArgs,
    String? signatureUrl,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/refuse',
      options: _idempotentOptions(),
      data: {
        'taskId': int.tryParse(taskId) ?? taskId,
        'content': content,
        if (fileArgs != null && fileArgs.isNotEmpty) 'fileArgs': fileArgs,
        if (signatureUrl != null && signatureUrl.isNotEmpty)
          'signatureUrl': signatureUrl,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> jumpTask({
    required String taskId,
    required String nodeKey,
    String? content,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/jump',
      options: _idempotentOptions(),
      data: {
        'taskId': int.tryParse(taskId) ?? taskId,
        'nodeKey': nodeKey,
        if (content != null && content.isNotEmpty) 'content': content,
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
    int type = 0,
    String? content,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/transfer',
      options: _idempotentOptions(),
      data: {
        'taskId': int.tryParse(taskId) ?? taskId,
        'type': type,
        'assigneeList': [
          {'userId': assigneeId, 'username': assigneeName},
        ],
        if (content != null && content.isNotEmpty) 'content': content,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> addSignTask({
    required String taskId,
    required String userId,
    required String username,
    required int type,
    required String nodeName,
    String? content,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/add-sign',
      options: _idempotentOptions(),
      data: {
        'taskId': int.tryParse(taskId) ?? taskId,
        'userId': int.tryParse(userId) ?? userId,
        'username': username,
        'type': type,
        'nodeName': nodeName,
        if (content != null && content.isNotEmpty) 'content': content,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<List<BpmTaskActorItem>> fetchTaskActors(String taskId) async {
    final response = await _dio.get<Map<String, dynamic>>('/bpm/actors/$taskId');
    final result = ApiResult.fromJson<List<BpmTaskActorItem>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((e) => BpmTaskActorItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      },
    );
    return result.requireData();
  }

  Future<bool> removeTaskActor({
    required String taskId,
    required List<String> actorIds,
    String? content,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/remove-actor',
      options: _idempotentOptions(),
      data: {
        'taskId': int.tryParse(taskId) ?? taskId,
        'actorIds': actorIds,
        if (content != null && content.isNotEmpty) 'content': content,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> carbonCopyTask({
    required String instanceId,
    String? taskId,
    required List<String> userIds,
    String? content,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/carbon-copy',
      data: {
        'instanceId': int.tryParse(instanceId) ?? instanceId,
        if (taskId != null && taskId.isNotEmpty)
          'taskId': int.tryParse(taskId) ?? taskId,
        'userIds': userIds,
        if (content != null && content.isNotEmpty) 'content': content,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> markCcViewed(String hisTaskActorId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/cc-viewed',
      data: {
        'hisTaskActorId': int.tryParse(hisTaskActorId) ?? hisTaskActorId,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> commentInstance({
    required String instanceId,
    required String content,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/comment',
      data: {
        'instanceId': int.tryParse(instanceId) ?? instanceId,
        'content': content,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> urgeInstance(String instanceId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/urge/$instanceId',
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> revokeInstance({
    required String instanceId,
    String? content,
  }) async {
    final effectiveContent =
        (content != null && content.trim().isNotEmpty) ? content.trim() : '发起人撤销';
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/revoke',
      data: {
        'instanceId': int.tryParse(instanceId) ?? instanceId,
        'content': effectiveContent,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> reclaimTask({
    required String instanceId,
    required String taskId,
    String? opinion,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/reclaim',
      data: {
        'instanceId': int.tryParse(instanceId) ?? instanceId,
        'taskId': int.tryParse(taskId) ?? taskId,
        if (opinion != null && opinion.isNotEmpty) 'opinion': opinion,
      },
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> removeInstances(List<String> instanceIds) async {
    final ids = instanceIds.map((e) => int.tryParse(e) ?? e).toList();
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/process-instance/remove',
      data: ids,
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<bool> earlyReleaseTimer(String taskId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/timer/early-release/$taskId',
    );
    final result = ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    );
    return result.requireData();
  }

  Future<BpmBatchExecuteResult> batchExecuteTasks({
    required List<String> taskIds,
    required String action,
    String? opinion,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/batch-execute',
      options: _idempotentOptions(),
      data: {
        'taskIds': taskIds.map((e) => int.tryParse(e) ?? e).toList(),
        'action': action,
        if (opinion != null && opinion.isNotEmpty) 'opinion': opinion,
      },
    );
    final result = ApiResult.fromJson<BpmBatchExecuteResult>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        return BpmBatchExecuteResult.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<Map<String, dynamic>> fetchBpmUserContext() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/signature/user-context',
    );
    final result = ApiResult.fromJson<Map<String, dynamic>>(
      response.data ?? const {},
      dataParser: (raw) => raw is Map
          ? Map<String, dynamic>.from(raw)
          : const <String, dynamic>{},
    );
    return result.requireData();
  }

  Future<Map<String, dynamic>?> fetchDefaultSignature() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/signature/my-default',
    );
    final result = ApiResult.fromJson<Map<String, dynamic>?>(
      response.data ?? const {},
      dataParser: (raw) =>
          raw is Map ? Map<String, dynamic>.from(raw) : null,
    );
    return result.data;
  }

  Future<List<Map<String, dynamic>>> fetchMySignatures() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/signature/my-list',
    );
    final result = ApiResult.fromJson<List<Map<String, dynamic>>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      },
    );
    return result.requireData();
  }

  Future<int> saveUserSignature({
    required String name,
    required String imageUrl,
    bool isDefault = true,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/signature/save',
      data: {
        'name': name,
        'signType': 1,
        'imageUrl': imageUrl,
        'isDefault': isDefault,
      },
    );
    final result = ApiResult.fromJson<int>(
      response.data ?? const {},
      dataParser: (raw) =>
          raw is num ? raw.toInt() : int.tryParse(raw?.toString() ?? '') ?? 0,
    );
    return result.requireData();
  }

  Future<List<Map<String, dynamic>>> fetchPublicWorkCalendar(int year) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/work-calendar/public-list',
      queryParameters: {'year': year},
    );
    final result = ApiResult.fromJson<List<Map<String, dynamic>>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      },
    );
    return result.requireData();
  }

  Future<dynamic> executeDataSource({
    required String dsCode,
    Map<String, dynamic>? params,
    String? processInstanceId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/datasource/execute',
      data: {
        'dsCode': dsCode,
        'params': params ?? const {},
        if (processInstanceId != null && processInstanceId.isNotEmpty)
          'processInstanceId': processInstanceId,
      },
    );
    final result = ApiResult.fromJson<dynamic>(
      response.data ?? const {},
      dataParser: (raw) => raw,
    );
    return result.requireData();
  }

  Future<BpmAiReviewResult> fetchAiReviewSummary({
    required String instanceId,
    String? taskId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/bpm/ai/review-summary',
      data: {
        'instanceId': int.tryParse(instanceId) ?? instanceId,
        if (taskId != null && taskId.isNotEmpty)
          'taskId': int.tryParse(taskId) ?? taskId,
      },
    );
    final result = ApiResult.fromJson<BpmAiReviewResult>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        return BpmAiReviewResult.fromJson(map);
      },
    );
    return result.requireData();
  }

  Future<List<BpmPrintTemplateItem>> fetchPrintTemplates(
    String? formTemplateId,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/bpm/print-template/list-by-form',
      queryParameters: {
        if (formTemplateId != null && formTemplateId.isNotEmpty)
          'formTemplateId': formTemplateId,
      },
    );
    final result = ApiResult.fromJson<List<BpmPrintTemplateItem>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (e) =>
                  BpmPrintTemplateItem.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      },
    );
    return result.requireData();
  }

  Future<BpmTransferConfig?> fetchMyTransferConfig() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/bpm/transfer-configure/my');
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

  // ==================== 表单运行态基础辅助接口 ====================

  Future<List<Map<String, String>>> fetchDictOptions(String dictType) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/system/dict-data/type',
      queryParameters: {'type': dictType},
    );
    final result = ApiResult.fromJson<List<Map<String, String>>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (e) => {
                'label': (e['label'] ?? e['value'] ?? '').toString(),
                'value': (e['value'] ?? '').toString(),
              },
            )
            .toList();
      },
    );
    return result.requireData();
  }

  Future<List<Map<String, dynamic>>> fetchAreaTree() async {
    final response = await _dio.get<Map<String, dynamic>>('/system/area/tree');
    final result = ApiResult.fromJson<List<Map<String, dynamic>>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      },
    );
    return result.requireData();
  }

  Future<List<Map<String, dynamic>>> fetchDeptTree() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/system/dept/org-tree');
    final result = ApiResult.fromJson<List<Map<String, dynamic>>>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      },
    );
    return result.requireData();
  }

  Future<String> uploadFileBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    final response = await _dio.post<Map<String, dynamic>>(
      '/infra/file/upload',
      data: formData,
    );
    final result = ApiResult.fromJson<String>(
      response.data ?? const {},
      dataParser: (raw) => '${raw ?? ''}',
    );
    return result.requireData();
  }
}
