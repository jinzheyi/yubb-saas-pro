import 'dart:convert';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_launch_route_engine.dart';

/// 对齐 Web 端 `center/index.vue` 的 5 大审批办理列表（待我认领已归纳于待我审批）
enum BpmTabKind {
  pending('待我审批'),
  myApplication('我发起的'),
  cc('抄送我的'),
  approved('我已审批'),
  draft('草稿箱');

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

  bool get hasMore => records.length < total;
}

class BpmProcessItem {
  const BpmProcessItem({
    required this.id,
    required this.name,
    this.processKey,
    this.icon,
    this.remark,
    this.processType,
    this.formId,
    this.formContent,
    this.modelContent,
  });

  final String id;
  final String name;
  final String? processKey;
  final String? icon;
  final String? remark;
  final String? processType;
  final String? formId;
  final String? formContent;
  final String? modelContent;

  factory BpmProcessItem.fromJson(Map<String, dynamic> json) {
    final formTemplate = json['formTemplate'] is Map
        ? Map<String, dynamic>.from(json['formTemplate'] as Map)
        : null;
    // 对齐后端 BpmProcessVO / BpmProcessDTO：main 流程取 processForm，business 取 formTemplate.formContent
    final schema = json['processForm']?.toString() ??
        formTemplate?['formContent']?.toString() ??
        json['formContent']?.toString() ??
        json['formJson']?.toString();
    return BpmProcessItem(
      id: (json['processId'] ?? json['id'] ?? '').toString(),
      name: (json['processName'] ?? json['name'] ?? '未命名流程').toString(),
      processKey: json['processKey']?.toString(),
      icon: json['processIcon']?.toString() ?? json['icon']?.toString(),
      remark: json['remark']?.toString() ?? json['description']?.toString(),
      processType: json['processType']?.toString(),
      formId: (formTemplate?['id'] ?? json['formId'])?.toString(),
      formContent: schema,
      modelContent: json['modelContent']?.toString(),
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
    final rawList =
        json['processList'] ?? json['processes'] ?? json['children'] ?? [];
    final items = rawList is List
        ? rawList
            .whereType<Map>()
            .map((e) => BpmProcessItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <BpmProcessItem>[];
    // 对齐后端 BpmProcessCategoryVO：categoryId / categoryName
    return BpmProcessCategory(
      id: (json['categoryId'] ?? json['id'] ?? json['groupId'] ?? '')
          .toString(),
      name: (json['categoryName'] ?? json['name'] ?? json['groupName'] ?? '默认分组')
          .toString(),
      items: items,
    );
  }
}

class BpmLaunchOverview {
  const BpmLaunchOverview({
    this.favoriteProcessIds = const [],
    this.recentProcessIds = const [],
  });

  final List<String> favoriteProcessIds;
  final List<String> recentProcessIds;

  factory BpmLaunchOverview.fromJson(Map<String, dynamic> json) {
    final favs = json['favoriteProcessIds'];
    final recents = json['recentProcessIds'];
    return BpmLaunchOverview(
      favoriteProcessIds:
          favs is List ? favs.map((e) => e.toString()).toList() : const [],
      recentProcessIds:
          recents is List ? recents.map((e) => e.toString()).toList() : const [],
    );
  }
}

class BpmTaskItem {
  const BpmTaskItem({
    required this.instanceId,
    this.taskId,
    this.hisTaskActorId,
    this.processId,
    required this.processName,
    this.processModeName,
    this.title,
    this.urgent = false,
    this.applicantName,
    this.currentNodeName,
    this.status,
    this.statusName,
    this.performType,
    this.createTime,
    this.finishTime,
    this.expireTime,
    this.assignor,
  });

  final String instanceId;
  final String? taskId;
  final String? hisTaskActorId;
  final String? processId;
  final String processName;
  final String? processModeName;
  final String? title;
  final bool urgent;
  final String? applicantName;
  final String? currentNodeName;
  final int? status;
  final String? statusName;
  final int? performType;
  final String? createTime;
  final String? finishTime;
  final String? expireTime;
  final String? assignor;

  String get displayTitle =>
      (title != null && title!.trim().isNotEmpty) ? title!.trim() : processName;

  bool get isTimeout {
    if (expireTime == null || expireTime!.trim().isEmpty) return false;
    final parsed = DateTime.tryParse(expireTime!.replaceFirst(' ', 'T'));
    if (parsed == null) return false;
    return parsed.isBefore(DateTime.now());
  }

  String? get performTypeLabel => switch (performType) {
        2 => '会签',
        3 => '或签',
        4 => '票签',
        _ => null,
      };

  factory BpmTaskItem.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['instanceState'] ?? json['status'] ?? json['state'];
    int? parsedStatus;
    if (rawStatus is num) {
      parsedStatus = rawStatus.toInt();
    } else if (rawStatus is String) {
      parsedStatus = int.tryParse(rawStatus);
    }

    // ProcessTaskVO.taskId 为 List<Long>，PendingApprovalTaskVO.taskId 为 Long
    String? resolvedTaskId;
    final rawTaskId = json['taskId'] ?? json['currentTaskId'];
    if (rawTaskId is List && rawTaskId.isNotEmpty) {
      resolvedTaskId = rawTaskId.first?.toString();
    } else if (rawTaskId != null && rawTaskId.toString().isNotEmpty) {
      resolvedTaskId = rawTaskId.toString();
    }

    return BpmTaskItem(
      instanceId: (json['instanceId'] ?? json['id'] ?? '').toString(),
      taskId: resolvedTaskId,
      hisTaskActorId: json['hisTaskActorId']?.toString(),
      processId: json['processId']?.toString(),
      processName:
          (json['processName'] ?? json['modelName'] ?? '审批流程').toString(),
      processModeName: json['processModeName']?.toString(),
      title: json['title']?.toString(),
      urgent: json['urgent'] == true,
      // 对齐 PendingApprovalTaskVO.launchBy 与 ProcessTaskVO.createBy
      applicantName: json['launchBy']?.toString() ??
          json['createBy']?.toString() ??
          json['creatorName']?.toString() ??
          json['applicantName']?.toString(),
      currentNodeName:
          json['taskName']?.toString() ?? json['currentNodeName']?.toString(),
      status: parsedStatus,
      statusName: json['instanceStateName']?.toString() ??
          json['statusName']?.toString(),
      performType: (json['performType'] as num?)?.toInt(),
      createTime: json['launchTime']?.toString() ??
          json['createTime']?.toString() ??
          json['startTime']?.toString(),
      finishTime:
          json['endTime']?.toString() ?? json['finishTime']?.toString(),
      expireTime: json['expireTime']?.toString(),
      assignor: json['assignor']?.toString(),
    );
  }
}

class BpmHistoryRecord {
  /// 格式化 BPM 时间戳（支持毫秒/秒级数字或字符串、ISO 字符串）
  static String? formatTimestamp(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty || str == 'null') return null;
    DateTime? dt;
    if (raw is num) {
      final ms = raw.toInt();
      dt = DateTime.fromMillisecondsSinceEpoch(ms < 100000000000 ? ms * 1000 : ms);
    } else if (RegExp(r'^\d{10,13}$').hasMatch(str)) {
      final ms = int.parse(str);
      dt = DateTime.fromMillisecondsSinceEpoch(str.length == 10 ? ms * 1000 : ms);
    } else {
      dt = DateTime.tryParse(str.replaceFirst(' ', 'T'));
    }
    if (dt == null) return str;
    final local = dt.toLocal();
    String p2(int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${p2(local.month)}-${p2(local.day)} '
        '${p2(local.hour)}:${p2(local.minute)}:${p2(local.second)}';
  }

  final String nodeName;
  final String? operatorName;
  final String? actionName;
  final int? type;
  /// 后端 shengyu-core ApprovalActionType 透出的唯一英文标识（如 START / APPROVE / REJECT / RESUBMIT）
  final String? typeKey;
  /// 后端 shengyu-core ApprovalActionType 透出的语义色板（primary / success / danger / warning / info）
  final String? typeTone;
  final String? opinion;
  final String? operateTime;
  final List<String> ccUsers;
  final List<Map<String, dynamic>> fileArgs;
  final String? subFormSnapshot;
  final String? operatorDeptName;
  final String? operatorAvatar;
  final String? signatureUrl;
  final List<String> receivers;

  const BpmHistoryRecord({
    required this.nodeName,
    this.operatorName,
    this.actionName,
    this.type,
    this.typeKey,
    this.typeTone,
    this.opinion,
    this.operateTime,
    this.ccUsers = const [],
    this.fileArgs = const [],
    this.subFormSnapshot,
    this.operatorDeptName,
    this.operatorAvatar,
    this.signatureUrl,
    this.receivers = const [],
  });

  /// 离线/旧数据兜底文案：线上优先消费后端自描述字段 `typeName`（来自 shengyu-core ApprovalActionType）
  static String actionLabelForType(int? type) {
    return switch (type) {
      -1 => '审批中',
      0 => '评论',
      1 => '发起申请',
      2 => '抄送',
      3 => '同意',
      4 || 504 => '驳回',
      12 => '加签',
      15 => '撤销',
      16 => '拒绝（终止）',
      509 => '重新提交',
      _ => '办理',
    };
  }

  factory BpmHistoryRecord.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] ?? json['taskState'];
    final parsedType =
        rawType is num ? rawType.toInt() : int.tryParse('${rawType ?? ''}');

    // 对齐后端 BpmProcessApproval：content 为 FlowApprovalContent 对象或 JSON 字符串
    Map<String, dynamic> contentMap = const {};
    final rawContent = json['content'];
    if (rawContent is Map) {
      contentMap = Map<String, dynamic>.from(rawContent);
    } else if (rawContent is String && rawContent.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(rawContent);
        if (decoded is Map) contentMap = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }

    final rawNodeUsers = contentMap['nodeUserList'];
    final nodeUserNames = rawNodeUsers is List
        ? rawNodeUsers
            .whereType<Map>()
            .map((e) => (e['name'] ?? e['nickname'] ?? e['userName'] ?? '')
                .toString()
                .trim())
            .where((s) => s.isNotEmpty)
            .toList()
        : const <String>[];

    final rawFiles = contentMap['fileArgs'] ?? json['fileArgs'];
    final files = rawFiles is List
        ? rawFiles
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    final nodeName =
        (json['taskName'] ?? json['nodeName'] ?? '审批节点').toString();
    String? operatorName = json['createBy']?.toString().trim();
    if (operatorName == null || operatorName.isEmpty) {
      if (parsedType == -1 && nodeUserNames.isNotEmpty) {
        operatorName = nodeUserNames.join('、');
      } else {
        operatorName = json['assignee']?.toString() ??
            json['operatorName']?.toString();
      }
    }

    String? opinion = contentMap['opinion']?.toString() ??
        json['opinion']?.toString() ??
        json['comment']?.toString();
    if ((opinion == null || opinion.trim().isEmpty) && nodeName == '发起人') {
      opinion = '提交申请';
    }

    final rawSubSnap = contentMap['subFormSnapshot'];
    String? subFormSnapshotStr;
    if (rawSubSnap is Map || rawSubSnap is List) {
      subFormSnapshotStr = jsonEncode(rawSubSnap);
    } else if (rawSubSnap != null && rawSubSnap.toString().trim().isNotEmpty) {
      subFormSnapshotStr = rawSubSnap.toString();
    }

    final rawReceivers = contentMap['receivers'];
    final receiverNames = rawReceivers is List
        ? rawReceivers
            .whereType<Map>()
            .map((e) => (e['name'] ?? e['nickname'] ?? e['userName'] ?? '')
                .toString()
                .trim())
            .where((s) => s.isNotEmpty)
            .toList()
        : const <String>[];

    final serverTypeName = json['typeName']?.toString().trim();
    return BpmHistoryRecord(
      nodeName: nodeName,
      operatorName: operatorName,
      type: parsedType,
      typeKey: json['typeKey']?.toString().trim(),
      typeTone: json['typeTone']?.toString().trim(),
      actionName: (serverTypeName != null && serverTypeName.isNotEmpty)
          ? serverTypeName
          : (json['performTypeName']?.toString() ??
              json['actionName']?.toString() ??
              actionLabelForType(parsedType)),
      opinion: opinion,
      operateTime: formatTimestamp(json['createTime'] ?? json['finishTime']),
      ccUsers: (parsedType == 2 || parsedType == 501)
          ? nodeUserNames
          : const [],
      fileArgs: files,
      subFormSnapshot: subFormSnapshotStr,
      operatorDeptName: contentMap['operatorDeptName']?.toString().trim(),
      operatorAvatar: contentMap['operatorAvatar']?.toString().trim() ??
          json['operatorAvatar']?.toString().trim(),
      signatureUrl: contentMap['signatureUrl']?.toString().trim(),
      receivers: receiverNames,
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
      nodeKey: (json['nodeKey'] ?? json['taskKey'] ?? json['key'] ?? '')
          .toString(),
      nodeName: (json['nodeName'] ?? json['taskName'] ?? json['name'] ?? '历史节点')
          .toString(),
    );
  }
}

class BpmTaskActorItem {
  const BpmTaskActorItem({
    required this.actorId,
    required this.actorName,
    this.actorType = 0,
  });

  final String actorId;
  final String actorName;
  final int actorType;

  factory BpmTaskActorItem.fromJson(Map<String, dynamic> json) {
    final id = (json['actorId'] ?? json['id'] ?? '').toString();
    return BpmTaskActorItem(
      actorId: id,
      actorName: (json['actorName'] ?? json['name'] ?? id).toString(),
      actorType: (json['actorType'] as num?)?.toInt() ?? 0,
    );
  }
}

class BpmSubInstanceBrief {
  const BpmSubInstanceBrief({
    required this.instanceId,
    required this.processName,
    this.processId,
    this.instanceState,
  });

  final String instanceId;
  final String processName;
  final String? processId;
  final int? instanceState;

  factory BpmSubInstanceBrief.fromJson(Map<String, dynamic> json) {
    return BpmSubInstanceBrief(
      instanceId: (json['instanceId'] ?? json['id'] ?? '').toString(),
      processName: (json['processName'] ?? '子流程').toString(),
      processId: json['processId']?.toString(),
      instanceState: (json['instanceState'] as num?)?.toInt(),
    );
  }
}

class BpmPendingTimerTask {
  const BpmPendingTimerTask({
    required this.taskId,
    this.taskKey,
    this.taskName,
    this.expireTime,
  });

  final String taskId;
  final String? taskKey;
  final String? taskName;
  final String? expireTime;

  factory BpmPendingTimerTask.fromJson(Map<String, dynamic> json) {
    return BpmPendingTimerTask(
      taskId: (json['taskId'] ?? json['id'] ?? '').toString(),
      taskKey: json['taskKey']?.toString(),
      taskName: json['taskName']?.toString(),
      expireTime: json['expireTime']?.toString(),
    );
  }
}

class BpmSubFormMount {
  const BpmSubFormMount({
    required this.id,
    required this.formTemplateId,
    required this.name,
    this.requiredOnAgree = false,
    this.fieldPermissions = const {},
  });

  final String id;
  final String formTemplateId;
  final String name;
  final bool requiredOnAgree;
  final Map<String, dynamic> fieldPermissions;

  factory BpmSubFormMount.fromJson(Map<String, dynamic> json, int index) {
    final tplId =
        (json['formTemplateId'] ?? json['formId'] ?? json['templateId'] ?? '')
            .toString();
    return BpmSubFormMount(
      id: (json['id'] ?? 'sub_$index').toString(),
      formTemplateId: tplId,
      name: (json['templateName'] ??
              json['name'] ??
              json['formName'] ??
              '节点补充表单 ${index + 1}')
          .toString(),
      requiredOnAgree: json['requiredOnAgree'] == true || json['required'] == true,
      fieldPermissions: json['fieldPermissions'] is Map
          ? Map<String, dynamic>.from(json['fieldPermissions'] as Map)
          : const {},
    );
  }
}

/// 100% 对齐后端 `TaskApprovalVO`
class BpmApprovalDetail {
  const BpmApprovalDetail({
    required this.instanceId,
    this.processId,
    this.taskId,
    required this.processName,
    this.title,
    this.urgent = false,
    this.processType,
    this.applicantId,
    this.applicantName,
    this.applicantAvatar,
    this.createTime,
    this.status,
    this.formTemplateId,
    this.formConfigJson,
    this.formData = const {},
    this.formPermissions,
    this.subFormMounts = const [],
    this.historyRecords = const [],
    this.modelContent,
    this.renderNodes = const {},
    this.currentHandler = false,
    this.sponsor = false,
    this.allowTransfer = false,
    this.allowAppendNode = false,
    this.allowRollback = false,
    this.allowCc = false,
    this.allowRejection = false,
    this.allowRefuse = false,
    this.allowReclaim = false,
    this.allowReSubmit = false,
    this.allowDelete = false,
    this.reclaimTaskId,
    this.rejectStart,
    this.rejectStrategy,
    this.rawFormContent,
    this.parentInstanceId,
    this.parentProcessName,
    this.subInstances = const [],
    this.pendingTimerTasks = const [],
    this.signatureMode = 'none',
    this.autoUseDefaultSignature = false,
  });

  final String instanceId;
  final String? processId;
  final String? taskId;
  final String processName;
  final String? title;
  final bool urgent;
  final String? processType;
  final String? applicantId;
  final String? applicantName;
  final String? applicantAvatar;
  final String? createTime;
  final int? status;
  final String? formTemplateId;
  final String? formConfigJson;
  final Map<String, dynamic> formData;
  final dynamic formPermissions;
  final List<BpmSubFormMount> subFormMounts;
  final List<BpmHistoryRecord> historyRecords;
  final String? modelContent;
  final Map<String, int> renderNodes;
  final bool currentHandler;
  final bool sponsor;
  final bool allowTransfer;
  final bool allowAppendNode;
  final bool allowRollback;
  final bool allowCc;
  final bool allowRejection;
  final bool allowRefuse;
  final bool allowReclaim;
  final bool allowReSubmit;
  final bool allowDelete;
  final String? reclaimTaskId;
  final int? rejectStart;
  final int? rejectStrategy;
  final String? rawFormContent;
  final String? parentInstanceId;
  final String? parentProcessName;
  final List<BpmSubInstanceBrief> subInstances;
  final List<BpmPendingTimerTask> pendingTimerTasks;
  final String signatureMode;
  final bool autoUseDefaultSignature;

  String get displayTitle =>
      (title != null && title!.trim().isNotEmpty) ? title!.trim() : processName;

  bool get isDraft => status == -1;
  bool get isRunning => status == 0;
  bool get isReturnedToInitiator => isRunning && (allowReSubmit || sponsor);
  bool get canApprove =>
      isRunning &&
      currentHandler &&
      !allowReSubmit &&
      !sponsor &&
      taskId != null &&
      taskId!.isNotEmpty;

  factory BpmApprovalDetail.fromJson(Map<String, dynamic> json) {
    final formTemplate = json['formTemplate'] is Map
        ? Map<String, dynamic>.from(json['formTemplate'] as Map)
        : null;

    // 1. 解析表单 Schema 与已填数据（1:1 对齐 Web `approvalDetailItem.vue`：
    //    优先使用发起时固化在 `formContent.formStructure` 中的 Schema 快照，
    //    不存在时再回退到 `formTemplate.formContent`）
    String? schemaJson;
    Map<String, dynamic> parsedFormData = <String, dynamic>{};

    final rawFormContent = json['formContent'];
    if (rawFormContent is Map) {
      final fcMap = Map<String, dynamic>.from(rawFormContent);
      if (fcMap['formStructure'] != null) {
        schemaJson = jsonEncode(fcMap['formStructure']);
      }
      if (fcMap['formData'] is Map) {
        parsedFormData = Map<String, dynamic>.from(fcMap['formData'] as Map);
      } else {
        parsedFormData = fcMap;
      }
    } else if (rawFormContent is String && rawFormContent.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawFormContent);
        if (decoded is Map) {
          final fcMap = Map<String, dynamic>.from(decoded);
          if (fcMap['formStructure'] != null) {
            schemaJson = jsonEncode(fcMap['formStructure']);
          }
          if (fcMap['formData'] is Map) {
            parsedFormData =
                Map<String, dynamic>.from(fcMap['formData'] as Map);
          } else if (fcMap['list'] is List && fcMap['fields'] is List) {
            // 某些旧数据把 Schema 存在 formContent 中
            schemaJson ??= rawFormContent;
          } else {
            parsedFormData = fcMap;
          }
        }
      } catch (_) {}
    }
    schemaJson ??= formTemplate?['formContent']?.toString();

    // 2. 审批历史（对齐 TaskApprovalVO.processApprovals）
    final rawApprovals = json['processApprovals'] ??
        json['hisTasks'] ??
        json['approvalRecords'] ??
        const [];
    final history = rawApprovals is List
        ? rawApprovals
            .whereType<Map>()
            .map((e) => BpmHistoryRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <BpmHistoryRecord>[];

    // 3. 节点附加子表单配置（支持多挂载 JSON 数组或旧单挂载 JSON 对象）
    final subMounts = <BpmSubFormMount>[];
    final rawSubConfigs = json['subFormConfigs']?.toString();
    if (rawSubConfigs != null && rawSubConfigs.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSubConfigs);
        if (decoded is List) {
          for (var i = 0; i < decoded.length; i++) {
            if (decoded[i] is Map) {
              subMounts.add(
                BpmSubFormMount.fromJson(
                  Map<String, dynamic>.from(decoded[i] as Map),
                  i,
                ),
              );
            }
          }
        } else if (decoded is Map) {
          subMounts.add(
            BpmSubFormMount.fromJson(Map<String, dynamic>.from(decoded), 0),
          );
        }
      } catch (_) {}
    }

    // 4. 渲染节点状态 Map
    final renderNodes = <String, int>{};
    if (json['renderNodes'] is Map) {
      (json['renderNodes'] as Map).forEach((k, v) {
        final val = v is num ? v.toInt() : int.tryParse('$v');
        if (val != null) renderNodes[k.toString()] = val;
      });
    }

    // 5. 子流程与延迟节点
    final rawSubs = json['subInstances'];
    final subInstances = rawSubs is List
        ? rawSubs
            .whereType<Map>()
            .map(
              (e) => BpmSubInstanceBrief.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList()
        : const <BpmSubInstanceBrief>[];

    final rawTimers = json['pendingTimerTasks'];
    final pendingTimers = rawTimers is List
        ? rawTimers
            .whereType<Map>()
            .map(
              (e) => BpmPendingTimerTask.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList()
        : const <BpmPendingTimerTask>[];

    String sigMode = (json['signatureMode'] ?? '').toString().trim();
    bool autoDefaultSig = json['autoUseDefaultSignature'] == true;
    final topExt = json['extendConfig'];
    if (topExt is Map) {
      if (sigMode.isEmpty && topExt['signatureMode'] != null) {
        sigMode = topExt['signatureMode'].toString().trim();
      }
      if (!autoDefaultSig && topExt['autoUseDefaultSignature'] == true) {
        autoDefaultSig = true;
      }
    }
    if (sigMode.isEmpty && json['modelContent'] != null) {
      try {
        dynamic mc = json['modelContent'];
        if (mc is String && mc.trim().isNotEmpty) mc = jsonDecode(mc);
        if (mc is Map && mc['nodeConfig'] != null) mc = mc['nodeConfig'];
        // 仅检查当前正在审批的节点（renderNodes 值 == 1），绝不纳入已执行节点（0），
        // 避免上游节点的 none 配置覆盖当前节点的 required 强制签章。
        final activeKeys = renderNodes.entries
            .where((e) => e.value == 1)
            .map((e) => e.key)
            .toSet();
        void walkNode(dynamic node) {
          if (node is! Map) return;
          final key = (node['nodeKey'] ?? '').toString();
          if (activeKeys.contains(key) && node['extendConfig'] is Map) {
            final ext = node['extendConfig'] as Map;
            if (ext['signatureMode'] != null && sigMode.isEmpty) {
              sigMode = ext['signatureMode'].toString().trim();
            }
            if (ext['autoUseDefaultSignature'] == true) {
              autoDefaultSig = true;
            }
          }
          for (final branchField in const [
            'conditionNodes',
            'parallelNodes',
            'inclusiveNodes',
            'routeNodes',
          ]) {
            if (node[branchField] is List) {
              for (final b in node[branchField] as List) {
                walkNode(b);
              }
            }
          }
          if (node['childNode'] != null) walkNode(node['childNode']);
        }
        walkNode(mc);
      } catch (_) {}
    }
    if (sigMode.isEmpty) sigMode = 'none';

    final rawState = json['instanceState'] ?? json['status'];
    return BpmApprovalDetail(
      instanceId: (json['instanceId'] ?? json['id'] ?? '').toString(),
      processId: json['processId']?.toString(),
      taskId: json['taskId']?.toString(),
      processName: (json['processName'] ?? '审批详情').toString(),
      title: json['title']?.toString(),
      urgent: json['urgent'] == true,
      processType: json['processType']?.toString(),
      applicantId: json['createId']?.toString(),
      applicantName: json['createBy']?.toString(),
      applicantAvatar: json['createAvatar']?.toString().trim() ??
          json['creatorAvatar']?.toString().trim() ??
          json['avatar']?.toString().trim(),
      createTime: BpmHistoryRecord.formatTimestamp(json['createTime']),
      status: rawState is num ? rawState.toInt() : int.tryParse('${rawState ?? ''}'),
      formTemplateId: formTemplate?['id']?.toString(),
      formConfigJson: schemaJson,
      formData: parsedFormData,
      formPermissions: json['formConfig'],
      subFormMounts: subMounts,
      historyRecords: history,
      modelContent: json['modelContent']?.toString(),
      renderNodes: renderNodes,
      currentHandler: json['currentHandler'] == true,
      sponsor: json['sponsor'] == true,
      allowTransfer: json['allowTransfer'] == true,
      allowAppendNode: json['allowAppendNode'] == true,
      allowRollback: json['allowRollback'] == true,
      allowCc: json['allowCc'] == true,
      allowRejection: json['allowRejection'] == true,
      allowRefuse: json['allowRefuse'] == true,
      allowReclaim: json['allowReclaim'] == true,
      allowReSubmit: json['allowReSubmit'] == true,
      allowDelete: json['allowDelete'] == true,
      reclaimTaskId: json['reclaimTaskId']?.toString(),
      rejectStart: (json['rejectStart'] as num?)?.toInt(),
      rejectStrategy: (json['rejectStrategy'] as num?)?.toInt(),
      rawFormContent: rawFormContent is String
          ? rawFormContent
          : (rawFormContent is Map ? jsonEncode(rawFormContent) : null),
      parentInstanceId: json['parentInstanceId']?.toString(),
      parentProcessName: json['parentProcessName']?.toString(),
      subInstances: subInstances,
      pendingTimerTasks: pendingTimers,
      signatureMode: sigMode,
      autoUseDefaultSignature: autoDefaultSig,
    );
  }
}

class BpmAiReviewResult {
  const BpmAiReviewResult({
    this.success = false,
    this.summary,
    this.riskLevel,
    this.suggestedAction,
    this.suggestedComment,
    this.riskPoints = const [],
    this.confidence,
    this.errorMessage,
  });

  final bool success;
  final String? summary;
  final String? riskLevel;
  final String? suggestedAction;
  final String? suggestedComment;
  final List<String> riskPoints;
  final double? confidence;
  final String? errorMessage;

  factory BpmAiReviewResult.fromJson(Map<String, dynamic> json) {
    final rawRisks = json['riskPoints'];
    return BpmAiReviewResult(
      success: json['success'] == true,
      summary: json['summary']?.toString(),
      riskLevel: json['riskLevel']?.toString(),
      suggestedAction: json['suggestedAction']?.toString(),
      suggestedComment: json['suggestedComment']?.toString(),
      riskPoints: rawRisks is List
          ? rawRisks.map((e) => e.toString()).toList()
          : const [],
      confidence: (json['confidence'] as num?)?.toDouble(),
      errorMessage: json['errorMessage']?.toString(),
    );
  }
}

class BpmPrintTemplateItem {
  const BpmPrintTemplateItem({
    required this.id,
    required this.name,
    required this.content,
    this.paper,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String content;
  final String? paper;
  final bool isDefault;

  factory BpmPrintTemplateItem.fromJson(Map<String, dynamic> json) {
    return BpmPrintTemplateItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '打印模板').toString(),
      content: (json['content'] ?? '').toString(),
      paper: json['paper']?.toString(),
      isDefault: json['isDefault'] == true,
    );
  }
}

class BpmBatchExecuteResult {
  const BpmBatchExecuteResult({
    this.successCount = 0,
    this.skippedCount = 0,
    this.skippedDetails = const [],
  });

  final int successCount;
  final int skippedCount;
  final List<String> skippedDetails;

  factory BpmBatchExecuteResult.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['skippedDetails'];
    final details = rawDetails is List
        ? rawDetails.map((e) {
            if (e is Map) {
              return '${e['taskName'] ?? e['taskId'] ?? ''}：${e['reason'] ?? ''}';
            }
            return '$e';
          }).toList()
        : const <String>[];
    return BpmBatchExecuteResult(
      successCount: (json['successCount'] as num?)?.toInt() ?? 0,
      skippedCount: (json['skippedCount'] as num?)?.toInt() ?? 0,
      skippedDetails: details,
    );
  }
}

class BpmNextNodePreview {
  const BpmNextNodePreview({
    required this.nodeKey,
    required this.nodeName,
    this.setType,
    this.selectMode,
    this.assigneeNames = const [],
    this.candidates = const [],
    this.needSelfSelect = false,
  });

  final String nodeKey;
  final String nodeName;
  final int? setType;
  final int? selectMode;
  final List<String> assigneeNames;
  final List<BpmLaunchPerson> candidates;
  final bool needSelfSelect;

  factory BpmNextNodePreview.fromJson(Map<String, dynamic> json) {
    final setType = (json['setType'] as num?)?.toInt();
    final selectMode = (json['selectMode'] as num?)?.toInt();
    final rawAssignees = json['nodeAssigneeList'] ?? json['assignees'];
    final names = <String>[];
    final candidates = <BpmLaunchPerson>[];
    if (rawAssignees is List) {
      for (final a in rawAssignees) {
        if (a is Map) {
          final id = (a['id'] ?? a['actorId'] ?? '').toString();
          final n = (a['name'] ?? a['actorName'] ?? a['id'] ?? '').toString();
          if (n.isNotEmpty) names.add(n);
          if (id.isNotEmpty) {
            candidates.add(BpmLaunchPerson(id: id, name: n.isEmpty ? id : n));
          }
        }
      }
    }
    // setType == 4 表示发起人/审批人自选
    return BpmNextNodePreview(
      nodeKey: (json['nodeKey'] ?? '').toString(),
      nodeName: (json['nodeName'] ?? '审批节点').toString(),
      setType: setType,
      selectMode: selectMode,
      assigneeNames: names,
      candidates: candidates,
      needSelfSelect: setType == 4,
    );
  }
}

/// 100% 对齐 Web 端 `TaskTransferConfigureDTO` & `TaskTransferConfigureVO`
class BpmTransferConfig {
  const BpmTransferConfig({
    this.id,
    this.enable = 1,
    this.transferId,
    this.transferName,
    this.beginTime,
    this.endTime,
    this.processScope = '',
    this.transferExisting = 0,
  });

  final String? id;
  final int enable;
  final String? transferId;
  final String? transferName;
  final String? beginTime;
  final String? endTime;
  final String processScope;
  final int transferExisting;

  bool get isEnabled => enable == 1;
  bool get shouldTransferExisting => transferExisting == 1;

  List<String> get processScopeList {
    final trimmed = processScope.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) {
          return decoded
              .map((e) => e.toString().trim())
              .where((s) => s.isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }
    return trimmed
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  factory BpmTransferConfig.fromJson(Map<String, dynamic> json) {
    final rawEnable = json['enable'] ?? json['status'] ?? 1;
    final enableVal = (rawEnable == true || rawEnable == 1 || rawEnable == '1')
        ? 1
        : 0;
    final rawExisting = json['transferExisting'] ?? 0;
    final existingVal =
        (rawExisting == true || rawExisting == 1 || rawExisting == '1') ? 1 : 0;
    return BpmTransferConfig(
      id: json['id']?.toString(),
      enable: enableVal,
      transferId:
          json['transferId']?.toString() ?? json['assigneeId']?.toString(),
      transferName:
          json['transferName']?.toString() ?? json['assignee']?.toString(),
      beginTime: json['beginTime']?.toString() ?? json['startTime']?.toString(),
      endTime: json['endTime']?.toString(),
      processScope: (json['processScope'] ?? '').toString(),
      transferExisting: existingVal,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null && id!.isNotEmpty) 'id': id,
        'enable': enable,
        if (transferId != null && transferId!.isNotEmpty)
          'transferId': transferId,
        if (beginTime != null && beginTime!.isNotEmpty) 'beginTime': beginTime,
        if (endTime != null && endTime!.isNotEmpty) 'endTime': endTime,
        'processScope': processScope,
        'transferExisting': transferExisting,
      };
}
