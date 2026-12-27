class WorkbenchSummary {
  const WorkbenchSummary({
    this.pendingApprovalCount = 0,
    this.myApplicationCount = 0,
    this.ccCount = 0,
    this.draftCount = 0,
    this.unreadNoticeCount = 0,
    this.unreadNotifyCount = 0,
  });

  final int pendingApprovalCount;
  final int myApplicationCount;
  final int ccCount;
  final int draftCount;
  final int unreadNoticeCount;
  final int unreadNotifyCount;

  factory WorkbenchSummary.fromJson(Map<String, dynamic> json) {
    return WorkbenchSummary(
      pendingApprovalCount: (json['pendingApprovalCount'] as num?)?.toInt() ?? 0,
      myApplicationCount: (json['myApplicationCount'] as num?)?.toInt() ?? 0,
      ccCount: (json['ccCount'] as num?)?.toInt() ?? 0,
      draftCount: (json['draftCount'] as num?)?.toInt() ?? 0,
      unreadNoticeCount: (json['unreadNoticeCount'] as num?)?.toInt() ?? 0,
      unreadNotifyCount: (json['unreadNotifyCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'pendingApprovalCount': pendingApprovalCount,
        'myApplicationCount': myApplicationCount,
        'ccCount': ccCount,
        'draftCount': draftCount,
        'unreadNoticeCount': unreadNoticeCount,
        'unreadNotifyCount': unreadNotifyCount,
      };
}

class WorkbenchNoticeBrief {
  const WorkbenchNoticeBrief({
    required this.id,
    required this.title,
    this.type = 1,
    this.readFlag = false,
    this.createTime,
  });

  final String id;
  final String title;
  final int type;
  final bool readFlag;
  final String? createTime;

  factory WorkbenchNoticeBrief.fromJson(Map<String, dynamic> json) {
    return WorkbenchNoticeBrief(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      type: (json['type'] as num?)?.toInt() ?? 1,
      readFlag: json['readFlag'] == true,
      createTime: _formatNoticeTime(json['createTime']),
    );
  }

  static String? _formatNoticeTime(dynamic raw) {
    if (raw == null) return null;
    DateTime? dt;
    if (raw is num) {
      dt = DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    } else {
      final str = raw.toString().trim();
      if (str.isEmpty) return null;
      final ms = int.tryParse(str);
      dt = ms != null
          ? DateTime.fromMillisecondsSinceEpoch(ms)
          : DateTime.tryParse(str.replaceFirst(' ', 'T'));
    }
    if (dt == null) return raw.toString();
    final now = DateTime.now();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '$hh:$mm';
    }
    final mo = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    return '$mo-$dd $hh:$mm';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type,
        'readFlag': readFlag,
        'createTime': createTime,
      };
}

class WorkbenchQuickProcess {
  const WorkbenchQuickProcess({
    required this.processId,
    required this.processName,
    this.processKey,
    this.processIcon,
    this.remark,
    this.favorite = false,
  });

  final String processId;
  final String processName;
  final String? processKey;
  final String? processIcon;
  final String? remark;
  final bool favorite;

  factory WorkbenchQuickProcess.fromJson(Map<String, dynamic> json) {
    return WorkbenchQuickProcess(
      processId: (json['processId'] ?? '').toString(),
      processName: (json['processName'] ?? '未命名流程').toString(),
      processKey: json['processKey']?.toString(),
      processIcon: json['processIcon']?.toString(),
      remark: json['remark']?.toString(),
      favorite: json['favorite'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'processId': processId,
        'processName': processName,
        'processKey': processKey,
        'processIcon': processIcon,
        'remark': remark,
        'favorite': favorite,
      };
}

class WorkbenchAppItem {
  const WorkbenchAppItem({
    required this.appCode,
    required this.groupCode,
    required this.name,
    this.nameEn,
    this.description,
    this.iconKey,
    this.iconUrl,
    this.iconColor,
    required this.appType,
    required this.sourceType,
    required this.targetUri,
    this.badgeKey,
    this.badgeCount = 0,
    this.plugAppSn,
    this.plugStatusTag,
    this.sort = 0,
    this.extConfig,
  });

  final String appCode;
  final String groupCode;
  final String name;
  final String? nameEn;
  final String? description;
  final String? iconKey;
  final String? iconUrl;
  final String? iconColor;
  final String appType;
  final String sourceType;
  final String targetUri;
  final String? badgeKey;
  final int badgeCount;
  final String? plugAppSn;
  final String? plugStatusTag;
  final int sort;
  final Map<String, dynamic>? extConfig;

  String localizedName(String languageCode) {
    if (languageCode != 'zh' && nameEn != null && nameEn!.trim().isNotEmpty) {
      return nameEn!.trim();
    }
    return name;
  }

  factory WorkbenchAppItem.fromJson(Map<String, dynamic> json) {
    return WorkbenchAppItem(
      appCode: (json['appCode'] ?? '').toString(),
      groupCode: (json['groupCode'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      nameEn: json['nameEn']?.toString(),
      description: json['description']?.toString(),
      iconKey: json['iconKey']?.toString(),
      iconUrl: json['iconUrl']?.toString(),
      iconColor: json['iconColor']?.toString(),
      appType: (json['appType'] ?? 'NATIVE').toString(),
      sourceType: (json['sourceType'] ?? 'BUILTIN').toString(),
      targetUri: (json['targetUri'] ?? '').toString(),
      badgeKey: json['badgeKey']?.toString(),
      badgeCount: (json['badgeCount'] as num?)?.toInt() ?? 0,
      plugAppSn: json['plugAppSn']?.toString(),
      plugStatusTag: json['plugStatusTag']?.toString(),
      sort: (json['sort'] as num?)?.toInt() ?? 0,
      extConfig: json['extConfig'] is Map
          ? Map<String, dynamic>.from(json['extConfig'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'appCode': appCode,
        'groupCode': groupCode,
        'name': name,
        'nameEn': nameEn,
        'description': description,
        'iconKey': iconKey,
        'iconUrl': iconUrl,
        'iconColor': iconColor,
        'appType': appType,
        'sourceType': sourceType,
        'targetUri': targetUri,
        'badgeKey': badgeKey,
        'badgeCount': badgeCount,
        'plugAppSn': plugAppSn,
        'plugStatusTag': plugStatusTag,
        'sort': sort,
        if (extConfig != null) 'extConfig': extConfig,
      };
}

class WorkbenchAppGroup {
  const WorkbenchAppGroup({
    required this.groupCode,
    required this.groupName,
    this.groupNameEn,
    this.items = const [],
  });

  final String groupCode;
  final String groupName;
  final String? groupNameEn;
  final List<WorkbenchAppItem> items;

  String localizedName(String languageCode) {
    if (languageCode != 'zh' &&
        groupNameEn != null &&
        groupNameEn!.trim().isNotEmpty) {
      return groupNameEn!.trim();
    }
    return groupName;
  }

  factory WorkbenchAppGroup.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((e) => WorkbenchAppItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <WorkbenchAppItem>[];
    return WorkbenchAppGroup(
      groupCode: (json['groupCode'] ?? '').toString(),
      groupName: (json['groupName'] ?? '').toString(),
      groupNameEn: json['groupNameEn']?.toString(),
      items: items,
    );
  }

  Map<String, dynamic> toJson() => {
        'groupCode': groupCode,
        'groupName': groupName,
        'groupNameEn': groupNameEn,
        'items': items.map((e) => e.toJson()).toList(),
      };
}

class WorkbenchHomeSnapshot {
  const WorkbenchHomeSnapshot({
    this.tenantId,
    this.tenantName = '',
    this.summary = const WorkbenchSummary(),
    this.recentNotices = const [],
    this.quickProcesses = const [],
    this.commonAppCodes = const [],
    this.layoutMode = 'GRID',
    this.groups = const [],
    this.configVersion = 0,
  });

  final String? tenantId;
  final String tenantName;
  final WorkbenchSummary summary;
  final List<WorkbenchNoticeBrief> recentNotices;
  final List<WorkbenchQuickProcess> quickProcesses;
  final List<String> commonAppCodes;
  final String layoutMode;
  final List<WorkbenchAppGroup> groups;
  final int configVersion;

  List<WorkbenchAppItem> get allApps =>
      groups.expand((group) => group.items).toList(growable: false);

  List<WorkbenchAppItem> get commonApps {
    final map = {for (final app in allApps) app.appCode: app};
    return commonAppCodes
        .map((code) => map[code])
        .whereType<WorkbenchAppItem>()
        .toList(growable: false);
  }

  WorkbenchHomeSnapshot copyWith({
    List<String>? commonAppCodes,
    String? layoutMode,
  }) {
    return WorkbenchHomeSnapshot(
      tenantId: tenantId,
      tenantName: tenantName,
      summary: summary,
      recentNotices: recentNotices,
      quickProcesses: quickProcesses,
      commonAppCodes: commonAppCodes ?? this.commonAppCodes,
      layoutMode: layoutMode ?? this.layoutMode,
      groups: groups,
      configVersion: configVersion,
    );
  }

  factory WorkbenchHomeSnapshot.fromJson(Map<String, dynamic> json) {
    final rawNotices = json['recentNotices'];
    final rawQuick = json['quickProcesses'];
    final rawCommon = json['commonAppCodes'];
    final rawGroups = json['groups'];

    return WorkbenchHomeSnapshot(
      tenantId: json['tenantId']?.toString(),
      tenantName: (json['tenantName'] ?? '').toString(),
      summary: json['summary'] is Map
          ? WorkbenchSummary.fromJson(
              Map<String, dynamic>.from(json['summary'] as Map),
            )
          : const WorkbenchSummary(),
      recentNotices: rawNotices is List
          ? rawNotices
              .whereType<Map>()
              .map(
                (e) => WorkbenchNoticeBrief.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      quickProcesses: rawQuick is List
          ? rawQuick
              .whereType<Map>()
              .map(
                (e) => WorkbenchQuickProcess.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      commonAppCodes: rawCommon is List
          ? rawCommon.map((e) => e.toString()).toList()
          : const [],
      layoutMode: (json['layoutMode'] ?? 'GRID').toString(),
      groups: rawGroups is List
          ? rawGroups
              .whereType<Map>()
              .map(
                (e) =>
                    WorkbenchAppGroup.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
      configVersion: (json['configVersion'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'tenantId': tenantId,
        'tenantName': tenantName,
        'summary': summary.toJson(),
        'recentNotices': recentNotices.map((e) => e.toJson()).toList(),
        'quickProcesses': quickProcesses.map((e) => e.toJson()).toList(),
        'commonAppCodes': commonAppCodes,
        'layoutMode': layoutMode,
        'groups': groups.map((e) => e.toJson()).toList(),
        'configVersion': configVersion,
      };
}

class WorkbenchTaskHit {
  const WorkbenchTaskHit({
    required this.instanceId,
    this.taskId,
    required this.processName,
    this.title,
    this.instanceState,
    this.applicantName,
    this.taskName,
    this.createTime,
    this.urgent = false,
  });

  final String instanceId;
  final String? taskId;
  final String processName;
  final String? title;
  final int? instanceState;
  final String? applicantName;
  final String? taskName;
  final String? createTime;
  final bool urgent;

  String get displayTitle =>
      (title != null && title!.trim().isNotEmpty) ? title!.trim() : processName;

  factory WorkbenchTaskHit.fromJson(Map<String, dynamic> json) {
    return WorkbenchTaskHit(
      instanceId: (json['instanceId'] ?? '').toString(),
      taskId: json['taskId']?.toString(),
      processName: (json['processName'] ?? '审批单').toString(),
      title: json['title']?.toString(),
      instanceState: (json['instanceState'] as num?)?.toInt(),
      applicantName: json['applicantName']?.toString(),
      taskName: json['taskName']?.toString(),
      createTime: json['createTime']?.toString(),
      urgent: json['urgent'] == true,
    );
  }
}

class WorkbenchSearchResult {
  const WorkbenchSearchResult({
    this.apps = const [],
    this.processes = const [],
    this.tasks = const [],
    this.notices = const [],
  });

  final List<WorkbenchAppItem> apps;
  final List<WorkbenchQuickProcess> processes;
  final List<WorkbenchTaskHit> tasks;
  final List<WorkbenchNoticeBrief> notices;

  bool get isEmpty =>
      apps.isEmpty && processes.isEmpty && tasks.isEmpty && notices.isEmpty;

  factory WorkbenchSearchResult.fromJson(Map<String, dynamic> json) {
    final rawApps = json['apps'];
    final rawProcs = json['processes'];
    final rawTasks = json['tasks'];
    final rawNotices = json['notices'];
    return WorkbenchSearchResult(
      apps: rawApps is List
          ? rawApps
              .whereType<Map>()
              .map(
                (e) => WorkbenchAppItem.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
      processes: rawProcs is List
          ? rawProcs
              .whereType<Map>()
              .map(
                (e) => WorkbenchQuickProcess.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
      tasks: rawTasks is List
          ? rawTasks
              .whereType<Map>()
              .map(
                (e) => WorkbenchTaskHit.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
      notices: rawNotices is List
          ? rawNotices
              .whereType<Map>()
              .map(
                (e) => WorkbenchNoticeBrief.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
          : const [],
    );
  }
}

class EnterpriseFileItem {
  const EnterpriseFileItem({
    required this.id,
    required this.groupId,
    required this.fileId,
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    this.fileSize = 0,
    this.uploaderName,
    this.downloadCount = 0,
    this.createTime,
  });

  final String id;
  final String groupId;
  final String fileId;
  final String fileName;
  final String fileUrl;
  final String fileType;
  final int fileSize;
  final String? uploaderName;
  final int downloadCount;
  final String? createTime;

  static String? _formatCreateTime(dynamic raw) {
    if (raw == null) return null;
    DateTime? dt;
    if (raw is int) {
      dt = DateTime.fromMillisecondsSinceEpoch(
        raw < 100000000000 ? raw * 1000 : raw,
      );
    } else if (raw is String) {
      final str = raw.trim();
      if (str.isEmpty) return null;
      final ms = int.tryParse(str);
      if (ms != null) {
        dt = DateTime.fromMillisecondsSinceEpoch(
          str.length <= 10 ? ms * 1000 : ms,
        );
      } else {
        dt = DateTime.tryParse(str);
      }
      if (dt == null) return str;
    }
    if (dt == null) return null;
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  factory EnterpriseFileItem.fromJson(Map<String, dynamic> json) {
    return EnterpriseFileItem(
      id: (json['id'] ?? '').toString(),
      groupId: (json['groupId'] ?? '').toString(),
      fileId: (json['fileId'] ?? '').toString(),
      fileName: (json['fileName'] ?? '未命名文件').toString(),
      fileUrl: (json['fileUrl'] ?? '').toString(),
      fileType: (json['fileType'] ?? 'application/octet-stream').toString(),
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      uploaderName: json['uploaderName']?.toString(),
      downloadCount: (json['downloadCount'] as num?)?.toInt() ?? 0,
      createTime: _formatCreateTime(json['createTime']),
    );
  }
}
