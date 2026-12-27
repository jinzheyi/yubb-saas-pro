import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_card_payload.dart';

void main() {
  group('BpmCardPayload', () {
    const sampleJson = '''
{
  "type": "BPM_APPROVAL_CARD",
  "rev": 1,
  "instanceId": "9001",
  "taskId": "8001",
  "processName": "差旅报销",
  "title": "张三的差旅报销申请",
  "applicantName": "张三",
  "nodeName": "部门经理审批",
  "urgent": true,
  "fields": [
    {"label": "报销金额", "value": "3500元"}
  ],
  "cardState": "PENDING",
  "cardStateText": "待审批",
  "allowQuickApprove": true,
  "hasRequiredSubForm": false,
  "hasRequiredEditableField": false
}
''';

    test('parses BPM_APPROVAL_CARD and allows quick approve when safe', () {
      final card = BpmCardPayload.tryParse(sampleJson);
      expect(card, isNotNull);
      expect(card!.isApprovalCard, isTrue);
      expect(card.isPending, isTrue);
      expect(card.canQuickApprove, isTrue);
      expect(card.fields.length, 1);
      expect(card.fields.first.label, '报销金额');
    });

    test('enforces rev monotonicity and disables quick approve on update', () {
      final card = BpmCardPayload.tryParse(sampleJson)!;
      final updated = card.applyStateUpdate({
        'rev': 2,
        'cardState': 'APPROVED',
        'cardStateText': '已同意',
        'processedBy': '李四',
        'allowQuickApprove': false,
      });
      expect(updated.rev, 2);
      expect(updated.cardState, 'APPROVED');
      expect(updated.cardStateText, '已同意');
      expect(updated.canQuickApprove, isFalse);

      // 乱序旧版本 rev=1 不得覆盖新状态 rev=2
      final stale = updated.applyStateUpdate({
        'rev': 1,
        'cardState': 'PENDING',
        'cardStateText': '待审批',
        'allowQuickApprove': true,
      });
      expect(stale.rev, 2);
      expect(stale.cardState, 'APPROVED');
    });

    test('handles or-sign PROCESSED_BY_OTHER state and OA assistant detection', () {
      final card = BpmCardPayload.tryParse(sampleJson)!;
      final other = card.applyStateUpdate({
        'rev': 2,
        'cardState': 'PROCESSED_BY_OTHER',
        'cardStateText': '已由 王五 处理',
        'processedBy': '王五',
        'allowQuickApprove': false,
      });
      expect(other.cardState, 'PROCESSED_BY_OTHER');
      expect(other.cardStateText, '已由 王五 处理');
      expect(other.canQuickApprove, isFalse);

      expect(BpmCardPayload.isOaAssistant(targetId: '100001'), isTrue);
      expect(BpmCardPayload.isOaAssistant(title: '办公助手'), isTrue);
      expect(BpmCardPayload.isOaAssistant(targetId: '999', title: '张三'), isFalse);
    });
  });
}
