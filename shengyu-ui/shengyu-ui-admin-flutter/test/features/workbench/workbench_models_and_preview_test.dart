import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/im/notification/domain/im_notification_event.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';

void main() {
  group('Workbench Entities & Notification Deep Link', () {
    test('round-trips WorkbenchHomeSnapshot JSON and preserves plugin/H5 metadata', () {
      final json = {
        'tenantId': '1',
        'tenantName': '圣钰科技',
        'layoutMode': 'GRID',
        'commonAppCodes': ['bpm_center', 'notice'],
        'summary': {
          'pendingApprovalCount': 5,
          'myApplicationCount': 3,
          'ccCount': 2,
          'draftCount': 1,
          'unreadNoticeCount': 2,
          'unreadNotifyCount': 4,
        },
        'quickProcesses': [
          {'processId': '101', 'processName': '差旅报销'},
        ],
        'groups': [
          {
            'groupCode': 'OFFICE',
            'groupName': '日常办公',
            'items': [
              {
                'code': 'bpm_center',
                'name': '审批中心',
                'appType': 'NATIVE',
                'sourceType': 'BUILTIN',
                'targetUri': 'shengyu://bpm/center',
                'badgeCount': 5,
                'authorized': true,
              },
              {
                'code': 'h5_erp',
                'name': '第三方 ERP',
                'appType': 'H5_THIRD_PARTY',
                'sourceType': 'ISV_MARKET',
                'targetUri': 'https://erp.example.com',
                'authorized': true,
                'extConfig': {
                  'authMode': 'OAUTH_CODE',
                  'domainWhitelist': ['https://erp.example.com'],
                  'jsApiList': ['getUserInfo', 'scanCode'],
                },
              },
            ],
          },
        ],
      };

      final snap = WorkbenchHomeSnapshot.fromJson(json);
      expect(snap.tenantName, '圣钰科技');
      expect(snap.summary.pendingApprovalCount, 5);
      expect(snap.summary.draftCount, 1);
      expect(snap.groups.single.items.length, 2);
      expect(snap.groups.single.items[1].extConfig?['authMode'], 'OAUTH_CODE');
      expect(
        snap.groups.single.items[1].extConfig?['jsApiList'],
        ['getUserInfo', 'scanCode'],
      );

      final reparsed = WorkbenchHomeSnapshot.fromJson(snap.toJson());
      expect(reparsed.tenantName, snap.tenantName);
      expect(reparsed.commonAppCodes, ['bpm_center', 'notice']);
    });

    test('parses FCM BPM deep-link payload fields', () {
      final event = ImNotificationEvent.fromPayload({
        'v': '1',
        'kind': 'im_message',
        'eventId': 'evt_1',
        'tenantId': '1',
        'chatId': '5001',
        'messageId': '7001',
        'bpmInstanceId': '9001',
        'bpmTaskId': '8001',
      });
      expect(event, isA<ImMessageNotificationEvent>());
      final msgEvent = event! as ImMessageNotificationEvent;
      expect(msgEvent.bpmInstanceId, '9001');
      expect(msgEvent.bpmTaskId, '8001');
    });
  });
}
