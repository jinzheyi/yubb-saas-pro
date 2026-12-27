import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_card_payload.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_action_bar.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_card_message_bubble.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_timeline.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message_extra.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_status.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_type.dart';
import 'package:shengyu_ui_admin_im/shared/services/message_preview_formatter.dart';

void main() {
  group('BpmActionBar Permission Matrix', () {
    testWidgets('shows consent, refuse and full more menu when approver has permissions',
        (tester) async {
      var consentTapped = false;
      var refuseTapped = false;
      const detail = BpmApprovalDetail(
        instanceId: '9001',
        taskId: '8001',
        processName: '报销审批',
        status: 0,
        currentHandler: true,
        allowRefuse: true,
        allowTransfer: true,
        allowAppendNode: true,
        allowRollback: true,
        allowCc: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BpmActionBar(
              detail: detail,
              busy: false,
              onConsent: () => consentTapped = true,
              onResubmit: () {},
              onRefuse: () => refuseTapped = true,
              onRejection: () {},
              onTransfer: () {},
              onJump: () {},
              onAddSign: () {},
              onRemoveActor: () {},
              onCarbonCopy: () {},
              onComment: () {},
              onUrge: () {},
              onRevoke: () {},
              onReclaim: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('同意'), findsOneWidget);
      expect(find.text('拒绝'), findsOneWidget);
      expect(find.text('更多'), findsOneWidget);

      await tester.tap(find.text('同意'));
      await tester.tap(find.text('拒绝'));
      expect(consentTapped, isTrue);
      expect(refuseTapped, isTrue);

      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      expect(find.text('转办'), findsOneWidget);
      expect(find.text('退回指定节点'), findsOneWidget);
      expect(find.text('加签'), findsOneWidget);
      expect(find.text('减签'), findsOneWidget);
      expect(find.text('手动抄送'), findsOneWidget);
    });
  });

  group('BpmTimeline', () {
    testWidgets('renders records and opens subFormSnapshot dialog', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BpmTimeline(
              records: [
                BpmHistoryRecord(
                  nodeName: '法务审批',
                  operatorName: '李四',
                  actionName: '同意',
                  type: 3,
                  opinion: '条款无风险',
                  operateTime: '2026-12-25 18:00',
                  subFormSnapshot: '{"legalNote":"已核对"}',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('法务审批'), findsOneWidget);
      expect(find.text('条款无风险'), findsOneWidget);
      expect(find.text('查看补充表单 ›'), findsOneWidget);

      await tester.tap(find.text('查看补充表单 ›'));
      await tester.pumpAndSettle();
      expect(find.text('节点补充信息'), findsOneWidget);
      expect(find.textContaining('已核对'), findsOneWidget);
    });
  });

  group('BpmCardMessageBubble & Preview Formatter', () {
    Message buildCardMessage(BpmCardPayload card) {
      return Message(
        messageId: 'm1',
        chatId: 'c1',
        sequence: '1',
        senderId: '100001',
        senderName: '办公助手',
        isOutgoing: false,
        type: MessageType.custom,
        content: card.toJsonString(),
        extra: MessageExtra(customType: card.cardType),
        sentAt: DateTime(2026, 12, 25, 23, 0),
        status: MessageStatus.delivered,
      );
    }

    testWidgets('renders quick approve/refuse buttons for pending card and hides them when processed',
        (tester) async {
      const pendingCard = BpmCardPayload(
        cardType: BpmCardPayload.typeApprovalCard,
        instanceId: '9001',
        taskId: '8001',
        processName: '差旅报销',
        title: '张三的差旅报销',
        applicantName: '张三',
        nodeName: '部门经理',
        fields: [BpmCardField(label: '金额', value: '3500元')],
        cardState: 'PENDING',
        cardStateText: '待审批',
        allowQuickApprove: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: BpmCardMessageBubble(
                message: buildCardMessage(pendingCard),
                card: pendingCard,
                onRetryMessage: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('张三的差旅报销'), findsOneWidget);
      expect(find.text('同意'), findsOneWidget);
      expect(find.text('拒绝'), findsOneWidget);
      expect(find.text('详情'), findsOneWidget);

      final processedCard = pendingCard.applyStateUpdate({
        'rev': 2,
        'cardState': 'PROCESSED_BY_OTHER',
        'cardStateText': '已由 王五 处理',
        'processedBy': '王五',
        'allowQuickApprove': false,
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: BpmCardMessageBubble(
                message: buildCardMessage(processedCard),
                card: processedCard,
                onRetryMessage: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('同意'), findsNothing);
      expect(find.text('拒绝'), findsNothing);
      expect(find.text('已由 王五 处理'), findsOneWidget);
    });

    test('formatMessagePreview formats BPM card JSON and pre-formatted summary', () {
      final formatPreview = createMessagePreviewFormatter('zh');
      const card = BpmCardPayload(
        cardType: BpmCardPayload.typeApprovalCard,
        instanceId: '9001',
        taskId: '8001',
        processName: '差旅报销',
        title: '张三的差旅报销',
        cardState: 'PENDING',
        cardStateText: '待审批',
      );
      expect(
        formatPreview(
          type: MessageType.custom,
          content: card.toJsonString(),
          customType: 'BPM_APPROVAL_CARD',
        ),
        '[待审批] 张三的差旅报销',
      );
      expect(
        formatPreview(
          type: MessageType.custom,
          content: '[催办提醒] 合同审批',
        ),
        '[催办提醒] 合同审批',
      );
    });
  });
}
