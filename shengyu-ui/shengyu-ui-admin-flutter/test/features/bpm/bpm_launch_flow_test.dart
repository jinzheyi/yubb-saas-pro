import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_form_engine.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_launch_route_engine.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_dynamic_form.dart';

void main() {
  group('BpmLaunchRouteEngine & formStructure', () {
    test('parses modelContent condition branches, CC, subProcess & opera permissions', () {
      const modelJson = '''
      {
        "nodeConfig": {
          "nodeKey": "root",
          "type": 0,
          "extendConfig": {
            "formConfig": [
              {"id": "f_reason", "opera": "1"},
              {"id": "f_hidden", "opera": "2"},
              {"id": "f_readonly", "opera": "0"}
            ]
          },
          "childNode": {
            "nodeKey": "cond_group",
            "nodeName": "条件路由",
            "conditionNodes": [
              {
                "nodeKey": "c1",
                "nodeName": "金额 <= 5000",
                "childNode": {
                  "nodeKey": "u1",
                  "nodeName": "直属主管审批",
                  "type": 1,
                  "setType": 2,
                  "examineLevel": 1,
                  "childNode": {
                    "nodeKey": "cc1",
                    "nodeName": "抄送财务",
                    "type": 2,
                    "allowSelection": true,
                    "nodeAssigneeList": [{"id": "101", "name": "张会计"}]
                  }
                }
              },
              {
                "nodeKey": "c2",
                "nodeName": "金额 > 5000",
                "childNode": {
                  "nodeKey": "u2",
                  "nodeName": "自选审批人",
                  "type": 1,
                  "setType": 4,
                  "selectMode": 1,
                  "childNode": {
                    "nodeKey": "sub1",
                    "nodeName": "合同归档",
                    "type": 5,
                    "callProcess": "archive:合同归档子流程"
                  }
                }
              }
            ]
          }
        }
      }
      ''';

      final parsed = BpmLaunchRouteEngine.parseModelContent(modelJson);
      expect(parsed.startFormPermissions.length, 3);

      final perms = BpmFieldPermissionResolver.parse(parsed.startFormPermissions);
      expect(perms['f_reason'], BpmFieldAccess.editable);
      expect(perms['f_hidden'], BpmFieldAccess.hidden);
      expect(perms['f_readonly'], BpmFieldAccess.readonly);

      // Default condition branch c1
      final timeline1 = BpmLaunchRouteEngine.buildTimeline(
        rootNode: parsed.rootNode,
        selectedConditionKeys: const {},
        userPickedAssignees: const {},
      );
      expect(timeline1.map((e) => e.nodeKey), ['cond_group', 'u1', 'cc1']);
      expect(timeline1[1].assigneeDesc, '直接主管');
      expect(timeline1[2].nodeType, 2);
      expect(timeline1[2].assigneeConfig?.disabled, isFalse);

      // Switch to branch c2
      final timeline2 = BpmLaunchRouteEngine.buildTimeline(
        rootNode: parsed.rootNode,
        selectedConditionKeys: const {'cond_group': 'c2'},
        userPickedAssignees: const {},
      );
      expect(timeline2.map((e) => e.nodeKey), ['cond_group', 'u2', 'sub1']);
      expect(timeline2[1].assigneeConfig?.maxSelected, 1);
      expect(timeline2[2].callProcessName, '合同归档子流程');

      // Validate required self-select node fails when empty
      final err = BpmLaunchRouteEngine.validateBeforeSubmit(
        processFormJson: '{"formStructure":{"fields":[{"id":"f_reason","key":"reason","type":"input","label":"事由","options":{"required":true}}]}}',
        formData: const {'reason': '出差报销'},
        startFormPermissions: parsed.startFormPermissions,
        timeline: timeline2,
      );
      expect(err, contains('自选审批人'));
    });

    testWidgets('BpmDynamicForm unwraps Web formStructure.layout.mobile and renders fields', (tester) async {
      const processFormJson = '''
      {
        "formStructure": {
          "fields": [
            {"id": "id_1", "key": "reason", "type": "input", "label": "申请事由", "options": {"required": true}},
            {"id": "id_2", "key": "amount", "type": "number", "label": "报销金额", "options": {"required": true}}
          ],
          "layout": {
            "mobile": ["id_1", "id_2"]
          }
        }
      }
      ''';

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BpmDynamicForm(
                  formConfigJson: processFormJson,
                  formData: {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('申请事由 *'), findsOneWidget);
      expect(find.text('报销金额 *'), findsOneWidget);
      expect(find.text('暂无表单数据'), findsNothing);
    });
  });
}
