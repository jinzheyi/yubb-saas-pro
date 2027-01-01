import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_card_payload.dart';

void main() {
  group('Phase 1D BPM P0 Regression', () {
    test('signatureMode from current active node is not overridden by completed upstream node', () {
      final json = <String, dynamic>{
        'instanceId': '1001',
        'taskId': '2001',
        'processName': '报销审批',
        'renderNodes': {
          'start': 0,
          'node_1': 0,
          'node_2': 1,
        },
        'modelContent': {
          'nodeConfig': {
            'nodeKey': 'start',
            'extendConfig': {'signatureMode': 'none'},
            'childNode': {
              'nodeKey': 'node_1',
              'extendConfig': {'signatureMode': 'none'},
              'childNode': {
                'nodeKey': 'node_2',
                'extendConfig': {
                  'signatureMode': 'required',
                  'autoUseDefaultSignature': true,
                },
              },
            },
          },
        },
      };

      final detail = BpmApprovalDetail.fromJson(json);
      expect(detail.signatureMode, 'required');
      expect(detail.autoUseDefaultSignature, isTrue);
    });

    test('signatureMode prefers top-level backend field when provided', () {
      final json = <String, dynamic>{
        'instanceId': '1002',
        'taskId': '2002',
        'signatureMode': 'optional',
        'autoUseDefaultSignature': true,
        'renderNodes': {'node_1': 1},
        'modelContent': {
          'nodeConfig': {
            'nodeKey': 'node_1',
            'extendConfig': {'signatureMode': 'none'},
          },
        },
      };

      final detail = BpmApprovalDetail.fromJson(json);
      expect(detail.signatureMode, 'optional');
      expect(detail.autoUseDefaultSignature, isTrue);
    });

    test('BpmCardPayload.applyStateUpdate ignores missing/stale rev when rev > 0', () {
      const card = BpmCardPayload(
        cardType: 'BPM_APPROVAL_CARD',
        instanceId: '100',
        taskId: '200',
        processName: '请假',
        title: '张三的请假',
        applicantName: '张三',
        nodeName: '部门审批',
        cardState: 'APPROVED',
        cardStateText: '已同意',
        allowQuickApprove: false,
        rev: 3,
      );

      // 无 rev（或 rev == 0）的迟到乱序推送绝不能回退覆盖高版本状态
      final staleNoRev = card.applyStateUpdate({
        'cardState': 'PENDING',
        'cardStateText': '待审批',
        'allowQuickApprove': true,
      });
      expect(staleNoRev.cardState, 'APPROVED');
      expect(staleNoRev.rev, 3);

      // 更高 rev 的推送正常合入
      final newer = card.applyStateUpdate({
        'rev': 4,
        'cardState': 'REVOKED',
        'cardStateText': '已撤销',
      });
      expect(newer.cardState, 'REVOKED');
      expect(newer.rev, 4);
    });
  });
}
