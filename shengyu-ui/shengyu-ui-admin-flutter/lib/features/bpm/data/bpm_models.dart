enum BpmTabKind {
  pending('待我审批'),
  approved('我已审批'),
  myApplication('我发起的'),
  cc('抄送我的');

  const BpmTabKind(this.label);
  final String label;
}

class BpmPageResult<T> {
  const BpmPageResult({
    required this.records,
    required this.total,
    required this.current,
    required this.size,
  });

  final List<T> records;
  final int total;
  final int current;
  final int size;
}

class BpmProcessItem {
  const BpmProcessItem({
    required this.id,
    required this.name,
    this.icon,
    this.remark,
    this.formId,
    this.formContent,
  });

  final String id;
  final String name;
  final String? icon;
  final String? remark;
  final String? formId;
  final String? formContent;

  factory BpmProcessItem.fromJson(Map<String, dynamic> json) {
    return BpmProcessItem(
      id: (json['id'] ?? json['processId'] ?? '').toString(),
      name: (json['name'] ?? json['processName'] ?? '未命名流程').toString(),
      icon: json['icon']?.toString(),
      remark: json['remark']?.toString() ?? json['description']?.toString(),
      formId: json['formId']?.toString(),
      formContent: json['formContent']?.toString() ?? json['formJson']?.toString(),
    );
  }
}

class BpmProcessCategory {
  const BpmProcessCategory({
    required this.id,
    required this.name,
    required this.items,
  });

  final String id;
  final String name;
  final List<BpmProcessItem> items;

  factory BpmProcessCategory.fromJson(Map<String, dynamic> json) {
    final rawList = json['processList'] ?? json['processes'] ?? json['children'] ?? [];
    final items = rawList is List
        ? rawList
            .whereType<Map>()
            .map((e) => BpmProcessItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <BpmProcessItem>[];
    return BpmProcessCategory(
      id: (json['id'] ?? json['groupId'] ?? '').toString(),
      name: (json['name'] ?? json['groupName'] ?? '默认分组').toString(),
      items: items,
    );
  }
}

class BpmTaskItem {
  const BpmTaskItem({
    required this.instanceId,
    this.taskId,
    required this.processName,
    this.title,
    this.applicantName,
    this.currentNodeName,
    this.status,
    this.statusName,
    this.createTime,
    this.finishTime,
    this.summary,
  });

  final String instanceId;
  final String? taskId;
  final String processName;
  final String? title;
  final String? applicantName;
  final String? currentNodeName;
  final int? status;
  final String? statusName;
  final String? createTime;
  final String? finishTime;
  final String? summary;

  String get displayTitle =>
      (title != null && title!.trim().isNotEmpty) ? title! : processName;

  factory BpmTaskItem.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['instanceState'] ?? json['status'] ?? json['state'];
    int? parsedStatus;
    if (rawStatus is num) {
      parsedStatus = rawStatus.toInt();
    } else if (rawStatus is String) {
      parsedStatus = int.tryParse(rawStatus);
    }
    return BpmTaskItem(
      instanceId: (json['instanceId'] ?? json['id'] ?? '').toString(),
      taskId: json['taskId']?.toString(),
      processName: (json['processName'] ?? json['modelName'] ?? '审批流程').toString(),
      title: json['title']?.toString() ?? json['businessKey']?.toString(),
      applicantName: json['createBy']?.toString() ??
          json['creatorName']?.toString() ??
          json['applicantName']?.toString() ??
          json['startUserName']?.toString(),
      currentNodeName: json['taskName']?.toString() ?? json['currentNodeName']?.toString(),
      status: parsedStatus,
      statusName: json['instanceStateName']?.toString() ?? json['statusName']?.toString(),
      createTime: json['createTime']?.toString() ?? json['startTime']?.toString(),
      finishTime: json['endTime']?.toString() ?? json['finishTime']?.toString(),
      summary: json['summary']?.toString(),
    );
  }
}

class BpmHistoryRecord {
  const BpmHistoryRecord({
    required this.nodeName,
    this.operatorName,
    this.actionName,
    this.opinion,
    this.operateTime,
    this.status,
  });

  final String nodeName;
  final String? operatorName;
  final String? actionName;
  final String? opinion;
  final String? operateTime;
  final int? status;

  factory BpmHistoryRecord.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['taskState'] ?? json['status'];
    return BpmHistoryRecord(
      nodeName: (json['taskName'] ?? json['nodeName'] ?? '审批节点').toString(),
      operatorName: json['createBy']?.toString() ??
          json['assignee']?.toString() ??
          json['operatorName']?.toString(),
      actionName: json['performTypeName']?.toString() ??
          json['actionName']?.toString() ??
          json['statusName']?.toString(),
      opinion: json['opinion']?.toString() ?? json['comment']?.toString(),
      operateTime: json['finishTime']?.toString() ?? json['createTime']?.toString(),
      status: rawStatus is num ? rawStatus.toInt() : int.tryParse('${rawStatus ?? ''}'),
    );
  }
}

class BpmRollbackNode {
  const BpmRollbackNode({
    required this.nodeKey,
    required this.nodeName,
  });

  final String nodeKey;
  final String nodeName;

  factory BpmRollbackNode.fromJson(Map<String, dynamic> json) {
    return BpmRollbackNode(
      nodeKey: (json['nodeKey'] ?? json['taskKey'] ?? '').toString(),
      nodeName: (json['nodeName'] ?? json['taskName'] ?? '历史节点').toString(),
    );
  }
}

class BpmApprovalDetail {
  const BpmApprovalDetail({
    required this.instanceId,
    this.taskId,
    required this.processName,
    this.applicantName,
    this.createTime,
    this.status,
    this.statusName,
    this.formConfigJson,
    this.formData = const {},
    this.historyRecords = const [],
    this.rollbackNodes = const [],
    this.canApprove = false,
    this.canRevoke = false,
  });

  final String instanceId;
  final String? taskId;
  final String processName;
  final String? applicantName;
  final String? createTime;
  final int? status;
  final String? statusName;
  final String? formConfigJson;
  final Map<String, dynamic> formData;
  final List<BpmHistoryRecord> historyRecords;
  final List<BpmRollbackNode> rollbackNodes;
  final bool canApprove;
  final bool canRevoke;

  factory BpmApprovalDetail.fromJson(Map<String, dynamic> json) {
    final instance = json['instance'] is Map
        ? Map<String, dynamic>.from(json['instance'] as Map)
        : json;
    final task = json['task'] is Map
        ? Map<String, dynamic>.from(json['task'] as Map)
        : null;

    final rawRecords = json['hisTasks'] ??
        json['historyTasks'] ??
        json['approvalRecords'] ??
        json['records'] ??
        [];
    final history = rawRecords is List
        ? rawRecords
            .whereType<Map>()
            .map((e) => BpmHistoryRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <BpmHistoryRecord>[];

    final rawRollback = json['rollbackNodes'] ?? json['backNodes'] ?? [];
    final rollbackNodes = rawRollback is List
        ? rawRollback
            .whereType<Map>()
            .map((e) => BpmRollbackNode.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <BpmRollbackNode>[];

    final rawFormData = json['formData'] ?? instance['variableMap'] ?? json['variables'];
    final formData = rawFormData is Map
        ? Map<String, dynamic>.from(rawFormData)
        : <String, dynamic>{};

    final resolvedTaskId = (task?['id'] ?? json['taskId'])?.toString();
    final rawStatus = instance['instanceState'] ?? json['instanceState'] ?? json['status'];

    return BpmApprovalDetail(
      instanceId: (instance['id'] ?? json['instanceId'] ?? '').toString(),
      taskId: resolvedTaskId,
      processName: (instance['processName'] ?? json['processName'] ?? '审批详情').toString(),
      applicantName: instance['createBy']?.toString() ?? json['applicantName']?.toString(),
      createTime: instance['createTime']?.toString() ?? json['createTime']?.toString(),
      status: rawStatus is num ? rawStatus.toInt() : int.tryParse('${rawStatus ?? ''}'),
      statusName: instance['instanceStateName']?.toString() ?? json['statusName']?.toString(),
      formConfigJson: json['formContent']?.toString() ?? json['formJson']?.toString(),
      formData: formData,
      historyRecords: history,
      rollbackNodes: rollbackNodes,
      canApprove: (json['canApprove'] == true) ||
          (resolvedTaskId != null && resolvedTaskId.isNotEmpty && task?['taskState'] == 0),
      canRevoke: json['canRevoke'] == true || json['allowRevocation'] == true,
    );
  }
}

class BpmTransferConfig {
  const BpmTransferConfig({
    this.id,
    this.enabled = false,
    this.assigneeId,
    this.assigneeName,
    this.startTime,
    this.endTime,
    this.remark,
  });

  final String? id;
  final bool enabled;
  final String? assigneeId;
  final String? assigneeName;
  final String? startTime;
  final String? endTime;
  final String? remark;

  factory BpmTransferConfig.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] ?? json['enabled'];
    final enabled = rawStatus == true || rawStatus == 1 || rawStatus == '1';
    return BpmTransferConfig(
      id: json['id']?.toString(),
      enabled: enabled,
      assigneeId: json['assigneeId']?.toString() ?? json['targetUserId']?.toString(),
      assigneeName: json['assignee']?.toString() ?? json['targetUserName']?.toString(),
      startTime: json['startTime']?.toString(),
      endTime: json['endTime']?.toString(),
      remark: json['remark']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null && id!.isNotEmpty) 'id': id,
        'status': enabled ? 1 : 0,
        if (assigneeId != null) 'assigneeId': assigneeId,
        if (assigneeName != null) 'assignee': assigneeName,
        if (startTime != null) 'startTime': startTime,
        if (endTime != null) 'endTime': endTime,
        if (remark != null) 'remark': remark,
      };
}
