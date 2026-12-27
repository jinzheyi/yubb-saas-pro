import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  Object? Function(RequestOptions options)? responseBuilder;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final data = responseBuilder?.call(options) ?? {'code': 0, 'data': true};
    final bytes = utf8.encode(jsonEncode(data));
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  group('BPM Models Full Contract', () {
    test('parses BpmProcessCategory, BpmProcessItem & BpmLaunchOverview', () {
      final cat = BpmProcessCategory.fromJson({
        'categoryId': 10,
        'categoryName': '财务审批',
        'processList': [
          {
            'processId': 101,
            'processName': '差旅报销',
            'processKey': 'travel_reimburse',
            'remark': '出差报销申请',
            'formTemplate': {'id': 501, 'formContent': '{"list":[]}'},
          },
        ],
      });
      expect(cat.id, '10');
      expect(cat.name, '财务审批');
      expect(cat.items.single.id, '101');
      expect(cat.items.single.formId, '501');
      expect(cat.items.single.formContent, '{"list":[]}');

      final overview = BpmLaunchOverview.fromJson({
        'favoriteProcessIds': [101, '102'],
        'recentProcessIds': [103],
      });
      expect(overview.favoriteProcessIds, ['101', '102']);
      expect(overview.recentProcessIds, ['103']);
    });

    test('parses BpmTaskItem with Long and List<Long> taskId, timeout, performType', () {
      final pending = BpmTaskItem.fromJson({
        'instanceId': 9001,
        'taskId': 8001,
        'processName': '采购审批',
        'title': '服务器采购',
        'urgent': true,
        'launchBy': '张三',
        'taskName': '财务审核',
        'instanceState': 0,
        'instanceStateName': '审批中',
        'performType': 2,
        'expireTime': '2020-01-01 00:00:00',
      });
      expect(pending.taskId, '8001');
      expect(pending.displayTitle, '服务器采购');
      expect(pending.applicantName, '张三');
      expect(pending.performTypeLabel, '会签');
      expect(pending.isTimeout, isTrue);

      final myApp = BpmTaskItem.fromJson({
        'instanceId': 9002,
        'taskId': [8002, 8003],
        'processName': '请假审批',
        'createBy': '李四',
        'performType': 3,
      });
      expect(myApp.taskId, '8002');
      expect(myApp.applicantName, '李四');
      expect(myApp.performTypeLabel, '或签');
      expect(myApp.isTimeout, isFalse);
    });

    test('parses BpmApprovalDetail with subFormMounts, timers, subInstances & permissions', () {
      final detail = BpmApprovalDetail.fromJson({
        'instanceId': 9001,
        'taskId': 8001,
        'processName': '合同审批',
        'title': '年度框架合同',
        'urgent': true,
        'createBy': '张三',
        'instanceState': 0,
        'formTemplate': {'id': 301, 'formContent': '{"list":[]}'},
        'formContent': '{"amount": 88000}',
        'subFormConfigs': '[{"id":"sf1","formTemplateId":401,"name":"法务补充","requiredOnAgree":true}]',
        'renderNodes': {'start': 1, 'approve_1': 0},
        'currentHandler': true,
        'allowTransfer': true,
        'allowAppendNode': true,
        'allowRollback': true,
        'allowCc': true,
        'allowRejection': true,
        'allowRefuse': true,
        'allowReclaim': true,
        'reclaimTaskId': 7999,
        'parentInstanceId': 8999,
        'parentProcessName': '立项主流程',
        'subInstances': [
          {'instanceId': 9100, 'processName': '用印子流程', 'instanceState': 0},
        ],
        'pendingTimerTasks': [
          {'taskId': 8100, 'taskName': '冷静期等待', 'expireTime': '2026-12-30 10:00'},
        ],
        'processApprovals': [
          {
            'taskName': '会签节点',
            'createBy': '王五',
            'type': 508,
            'typeKey': 'REMOVE_ACTOR',
            'typeName': '减签',
            'typeTone': 'warning',
            'content': '{"opinion":"减签移除审批人：赵六","subFormSnapshot":"{\\"note\\":\\"ok\\"}"}',
          },
        ],
      });

      expect(detail.canApprove, isTrue);
      expect(detail.formData['amount'], 88000);
      expect(detail.subFormMounts.single.formTemplateId, '401');
      expect(detail.subFormMounts.single.requiredOnAgree, isTrue);
      expect(detail.renderNodes['start'], 1);
      expect(detail.renderNodes['approve_1'], 0);
      expect(detail.parentInstanceId, '8999');
      expect(detail.subInstances.single.processName, '用印子流程');
      expect(detail.pendingTimerTasks.single.taskId, '8100');
      expect(detail.historyRecords.single.actionName, '减签');
      expect(detail.historyRecords.single.typeKey, 'REMOVE_ACTOR');
      expect(detail.historyRecords.single.typeTone, 'warning');
      expect(detail.historyRecords.single.subFormSnapshot, contains('ok'));
    });

    test('parses BpmTransferConfig, BpmNextNodePreview, BpmBatchExecuteResult & BpmAiReviewResult', () {
      final cfg = BpmTransferConfig.fromJson({
        'id': 1,
        'enable': 1,
        'transferId': 200,
        'transferName': '李四',
        'beginTime': '2026-12-25 00:00:00',
        'endTime': '2026-12-31 23:59:59',
        'processScope': 'leave,reimburse',
        'transferExisting': 1,
      });
      expect(cfg.isEnabled, isTrue);
      expect(cfg.shouldTransferExisting, isTrue);
      expect(cfg.processScopeList, ['leave', 'reimburse']);
      final json = cfg.toJson();
      expect(json['transferId'], '200');
      expect(json['transferExisting'], 1);

      final nextNode = BpmNextNodePreview.fromJson({
        'nodeKey': 'n2',
        'nodeName': '自选审批节点',
        'setType': 4,
      });
      expect(nextNode.needSelfSelect, isTrue);

      final batch = BpmBatchExecuteResult.fromJson({
        'successCount': 3,
        'skippedCount': 1,
        'skippedDetails': [
          {'taskName': '财务审批', 'reason': '存在必填子表单'},
        ],
      });
      expect(batch.successCount, 3);
      expect(batch.skippedCount, 1);
      expect(batch.skippedDetails.single, contains('存在必填子表单'));

      final ai = BpmAiReviewResult.fromJson({
        'success': true,
        'summary': '报销单据完整',
        'riskLevel': 'LOW',
        'riskPoints': ['住宿费略高'],
        'suggestedComment': '同意报销',
      });
      expect(ai.success, isTrue);
      expect(ai.riskPoints, ['住宿费略高']);
    });
  });

  group('BpmApiClient HTTP Contract & Idempotency', () {
    late Dio dio;
    late _RecordingAdapter adapter;
    late BpmApiClient client;

    setUp(() {
      adapter = _RecordingAdapter();
      dio = Dio(BaseOptions(baseUrl: 'http://localhost'))..httpClientAdapter = adapter;
      client = BpmApiClient(dio);
    });

    test('attaches X-Idempotency-Key on write operations and calls exact paths', () async {
      await client.launchProcess(
        processId: '101',
        formData: {'reason': '出差'},
        title: '出差申请',
        urgent: true,
        saveAsDraft: false,
      );
      await client.consentTask(taskId: '8001', content: '同意');
      await client.addSignTask(
        taskId: '8001',
        userId: '201',
        username: '赵六',
        type: 9,
        nodeName: '前加签',
      );
      await client.removeTaskActor(taskId: '8001', actorIds: ['202']);
      await client.markCcViewed('8002');

      expect(adapter.requests.length, 5);
      expect(adapter.requests[0].path, '/bpm/launch');
      expect(adapter.requests[0].headers['X-Idempotency-Key'], isNotEmpty);
      expect(adapter.requests[1].path, '/bpm/consent');
      expect(adapter.requests[1].headers['X-Idempotency-Key'], isNotEmpty);
      expect(adapter.requests[2].path, '/bpm/add-sign');
      expect(adapter.requests[2].headers['X-Idempotency-Key'], isNotEmpty);
      expect(adapter.requests[3].path, '/bpm/remove-actor');
      expect(adapter.requests[3].headers['X-Idempotency-Key'], isNotEmpty);
      expect(adapter.requests[4].path, '/bpm/cc-viewed');
    });
  });
}
