import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_action_bar.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_dynamic_form.dart';

class _FakeBpmApiClient extends BpmApiClient {
  _FakeBpmApiClient() : super(Dio());

  @override
  Future<List<Map<String, dynamic>>> fetchDeptTree() async {
    return [
      {'id': 100, 'parentId': 0, 'name': '总部'},
      {'id': 101, 'parentId': 100, 'name': '研发部'},
    ];
  }
}

void main() {
  group('BpmHistoryRecord 1:1 Web TypeMap & fields', () {
    test('maps Web TypeMap codes, pending nodeUserList, ccUsers, and epoch ms', () {
      final startRec = BpmHistoryRecord.fromJson({
        'taskName': '发起人',
        'createBy': '张三',
        'type': 1,
        'createTime': 1735200000000,
        'content': {},
      });
      expect(startRec.actionName, '发起申请');
      expect(startRec.opinion, '提交申请');
      expect(startRec.operateTime, isNotNull);
      expect(startRec.operateTime, isNot('1735200000000'));

      final agreeRec = BpmHistoryRecord.fromJson({
        'taskName': '部门主管',
        'createBy': '李四',
        'type': 3,
        'createTime': '2026-12-26 10:00:00',
        'content': {
          'opinion': '同意办理',
          'fileArgs': [
            {'fileName': '说明.pdf', 'url': 'https://example.com/a.pdf'},
          ],
        },
      });
      expect(agreeRec.actionName, '同意');
      expect(agreeRec.opinion, '同意办理');
      expect(agreeRec.fileArgs.length, 1);

      final pendingRec = BpmHistoryRecord.fromJson({
        'taskName': '财务审批',
        'type': -1,
        'content': {
          'nodeUserList': [
            {'id': '1', 'name': '王五'},
            {'id': '2', 'name': '赵六'},
          ],
        },
      });
      expect(pendingRec.actionName, '审批中');
      expect(pendingRec.operatorName, '王五、赵六');

      final ccRec = BpmHistoryRecord.fromJson({
        'taskName': '抄送节点',
        'createBy': '李四',
        'type': 2,
        'content': {
          'nodeUserList': [
            {'id': '3', 'name': '周七'},
          ],
        },
      });
      expect(ccRec.actionName, '抄送');
      expect(ccRec.ccUsers, ['周七']);
    });

    test('BpmApprovalDetail prefers formContent.formStructure snapshot', () {
      final detail = BpmApprovalDetail.fromJson({
        'instanceId': 'inst-1',
        'processName': '请假流程',
        'instanceState': 0,
        'formTemplate': {
          'id': 'tpl-1',
          'formContent': jsonEncode({
            'list': [
              {'id': 'old_field', 'type': 'input', 'label': '旧模板字段'},
            ],
          }),
        },
        'formContent': jsonEncode({
          'formStructure': {
            'list': [
              {'id': 'snap_field', 'type': 'input', 'label': '快照字段'},
            ],
          },
          'formData': {'snap_field': 'hello'},
        }),
        'renderNodes': {'node_1': 0, 'node_2': 1},
      });

      expect(detail.formConfigJson, contains('snap_field'));
      expect(detail.formData['snap_field'], 'hello');
      expect(detail.renderNodes['node_1'], 0);
      expect(detail.renderNodes['node_2'], 1);
    });
  });

  group('BpmDynamicForm read-only dept & option resolution', () {
    testWidgets('resolves selectDepart cascader IDs to department names',
        (tester) async {
      final schema = jsonEncode({
        'list': [
          {
            'id': 'deptField',
            'key': 'deptField',
            'type': 'selectDepart',
            'label': '所属部门',
          },
          {
            'id': 'leaveType',
            'key': 'leaveType',
            'type': 'select',
            'label': '请假类型',
            'options': {
              'options': [
                {'label': '年假', 'value': 'annual'},
                {'label': '事假', 'value': 'personal'},
              ],
            },
          },
        ],
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bpmApiClientProvider.overrideWithValue(_FakeBpmApiClient()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BpmDynamicForm(
                  formConfigJson: schema,
                  formData: const {
                    'deptField': ['100', '101'],
                    'leaveType': 'annual',
                  },
                  readOnly: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('总部 / 研发部'), findsOneWidget);
      expect(find.text('年假'), findsOneWidget);
      expect(find.text('100 / 101'), findsNothing);
    });
  });

  group('BpmActionBar 1:1 Web visibility rules', () {
    testWidgets('shows 驳回, 拒绝, 同意 simultaneously when both flags are true',
        (tester) async {
      const detail = BpmApprovalDetail(
        instanceId: 'inst-2',
        taskId: 'task-2',
        processName: '请假审批',
        status: 0,
        currentHandler: true,
        allowRefuse: true,
        allowRejection: true,
        allowTransfer: true,
        allowAppendNode: true,
        allowRollback: true,
        allowCc: true,
      );
      void noop() {}
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BpmActionBar(
              detail: detail,
              busy: false,
              onConsent: noop,
              onResubmit: noop,
              onRefuse: noop,
              onRejection: noop,
              onTransfer: noop,
              onJump: noop,
              onAddSign: noop,
              onRemoveActor: noop,
              onCarbonCopy: noop,
              onComment: noop,
              onUrge: noop,
              onRevoke: noop,
              onReclaim: noop,
              onDelete: noop,
            ),
          ),
        ),
      );

      expect(find.text('同意'), findsOneWidget);
      expect(find.text('拒绝'), findsOneWidget);
      expect(find.text('驳回'), findsOneWidget);
      expect(find.text('更多'), findsOneWidget);
    });
  });
}
