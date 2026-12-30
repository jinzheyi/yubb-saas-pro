import 'dart:convert';

class BpmCardField {
  const BpmCardField({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  Map<String, String> toJson() => {'label': label, 'value': value};
}

/// 办公助手服务号（chat_type=3）与群聊转发承载的 CUSTOM(9) BPM 交互卡片协议模型
class BpmCardPayload {
  const BpmCardPayload({
    required this.cardType,
    required this.instanceId,
    this.taskId,
    required this.processName,
    required this.title,
    this.applicantName = '',
    this.nodeName = '',
    this.urgent = false,
    this.fields = const [],
    this.cardState = 'PENDING',
    this.cardStateText = '待审批',
    this.processedBy,
    this.processedTime,
    this.allowQuickApprove = false,
    this.hasRequiredSubForm = false,
    this.hasRequiredEditableField = false,
    this.expireTime,
    this.remark,
    this.rev = 1,
  });

  static const String oaAssistantVirtualId = '100001';
  static const String typeApprovalCard = 'BPM_APPROVAL_CARD';
  static const String typeNoticeCard = 'BPM_NOTICE_CARD';
  static const String typeShareCard = 'BPM_SHARE_CARD';

  final String cardType;
  final String instanceId;
  final String? taskId;
  final String processName;
  final String title;
  final String applicantName;
  final String nodeName;
  final bool urgent;
  final List<BpmCardField> fields;
  final String cardState;
  final String cardStateText;
  final String? processedBy;
  final String? processedTime;
  final bool allowQuickApprove;
  final bool hasRequiredSubForm;
  final bool hasRequiredEditableField;
  final String? expireTime;
  final String? remark;
  final int rev;

  bool get isApprovalCard => cardType == typeApprovalCard;
  bool get isPending => cardState.toUpperCase() == 'PENDING';
  bool get canQuickApprove =>
      isApprovalCard &&
      isPending &&
      allowQuickApprove &&
      !hasRequiredSubForm &&
      !hasRequiredEditableField &&
      taskId != null &&
      taskId!.isNotEmpty;

  static bool isOaAssistant({String? targetId, String? title}) {
    if (targetId != null && targetId.trim() == oaAssistantVirtualId) {
      return true;
    }
    if (title != null && title.trim() == '办公助手') {
      return true;
    }
    return false;
  }

  static bool isBpmCustomType(String? rawType) {
    final normalized = rawType?.trim().toUpperCase() ?? '';
    return normalized == typeApprovalCard ||
        normalized == typeNoticeCard ||
        normalized == typeShareCard;
  }

  static BpmCardPayload? tryParse(
    String rawContent, {
    String? customType,
  }) {
    final trimmed = rawContent.trim();
    if (!trimmed.startsWith('{')) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final detectedType = (map['type'] ?? map['cardType'] ?? customType ?? '')
          .toString()
          .trim()
          .toUpperCase();
      if (!isBpmCustomType(detectedType)) {
        return null;
      }

      final rawFields = map['fields'];
      final parsedFields = <BpmCardField>[];
      if (rawFields is List) {
        for (final item in rawFields) {
          if (item is Map) {
            final label = (item['label'] ?? '').toString().trim();
            final value = (item['value'] ?? '').toString().trim();
            if (label.isNotEmpty || value.isNotEmpty) {
              parsedFields.add(BpmCardField(label: label, value: value));
            }
          }
        }
      }

      final rawTaskId = map['taskId']?.toString().trim();
      final rawRev = map['rev'];
      final parsedRev = rawRev is num
          ? rawRev.toInt()
          : int.tryParse('${rawRev ?? 1}') ?? 1;

      return BpmCardPayload(
        cardType: detectedType,
        instanceId: (map['instanceId'] ?? '').toString().trim(),
        taskId: (rawTaskId != null && rawTaskId.isNotEmpty) ? rawTaskId : null,
        processName: (map['processName'] ?? '审批流程').toString(),
        title: (map['title'] ?? map['processName'] ?? '审批任务').toString(),
        applicantName: (map['applicantName'] ?? '').toString(),
        nodeName: (map['nodeName'] ?? '').toString(),
        urgent: map['urgent'] == true,
        fields: parsedFields,
        cardState: (map['cardState'] ?? 'PENDING').toString().toUpperCase(),
        cardStateText: (map['cardStateText'] ?? '待审批').toString(),
        processedBy: map['processedBy']?.toString(),
        processedTime: map['processedTime']?.toString(),
        allowQuickApprove: map['allowQuickApprove'] == true,
        hasRequiredSubForm: map['hasRequiredSubForm'] == true,
        hasRequiredEditableField: map['hasRequiredEditableField'] == true,
        expireTime: map['expireTime']?.toString(),
        remark: map['remark']?.toString(),
        rev: parsedRev,
      );
    } catch (_) {
      return null;
    }
  }

  /// 严格按 `rev` 单调递增合入 `SYSTEM_NOTIFY(200, action="bpm_card_updated")` 状态更新，防止乱序回退
  BpmCardPayload applyStateUpdate(Map<String, Object?> payload) {
    final incomingRevRaw = payload['rev'];
    final incomingRev = incomingRevRaw is num
        ? incomingRevRaw.toInt()
        : int.tryParse('${incomingRevRaw ?? 0}') ?? 0;
    if (incomingRev > 0 && incomingRev <= rev) {
      return this;
    }
    final nextCardState =
        (payload['cardState']?.toString().trim().isNotEmpty == true)
            ? payload['cardState']!.toString().trim().toUpperCase()
            : cardState;
    final nextAllowQuickApprove = payload.containsKey('allowQuickApprove')
        ? payload['allowQuickApprove'] == true
        : (nextCardState == 'PENDING' ? allowQuickApprove : false);
    return BpmCardPayload(
      cardType: cardType,
      instanceId: instanceId,
      taskId: taskId,
      processName: processName,
      title: title,
      applicantName: applicantName,
      nodeName: nodeName,
      urgent: urgent,
      fields: fields,
      cardState: nextCardState,
      cardStateText:
          (payload['cardStateText']?.toString().trim().isNotEmpty == true)
              ? payload['cardStateText']!.toString().trim()
              : cardStateText,
      processedBy: payload['processedBy']?.toString() ?? processedBy,
      processedTime: payload['processedTime']?.toString() ?? processedTime,
      allowQuickApprove: nextAllowQuickApprove,
      hasRequiredSubForm: hasRequiredSubForm,
      hasRequiredEditableField: hasRequiredEditableField,
      expireTime: expireTime,
      remark: remark,
      rev: incomingRev > rev ? incomingRev : rev + 1,
    );
  }

  String toJsonString() => jsonEncode({
        'type': cardType,
        'cardType': cardType,
        'rev': rev,
        'instanceId': instanceId,
        'taskId': taskId ?? '',
        'processName': processName,
        'title': title,
        'applicantName': applicantName,
        'nodeName': nodeName,
        'urgent': urgent,
        'fields': fields.map((f) => f.toJson()).toList(),
        'cardState': cardState,
        'cardStateText': cardStateText,
        'processedBy': processedBy ?? '',
        'processedTime': processedTime ?? '',
        'allowQuickApprove': allowQuickApprove,
        'hasRequiredSubForm': hasRequiredSubForm,
        'hasRequiredEditableField': hasRequiredEditableField,
        'expireTime': expireTime ?? '',
        'remark': remark ?? '',
      });
}
