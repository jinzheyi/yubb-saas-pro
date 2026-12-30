import 'dart:convert';

import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_form_engine.dart';

class BpmLaunchPerson {
  const BpmLaunchPerson({
    required this.id,
    required this.name,
    this.avatar,
  });

  final String id;
  final String name;
  final String? avatar;

  factory BpmLaunchPerson.fromJson(Map<String, dynamic> json) {
    return BpmLaunchPerson(
      id: (json['id'] ?? json['userId'] ?? json['actorId'] ?? '').toString(),
      name: (json['name'] ?? json['nickname'] ?? json['actorName'] ?? json['id'] ?? '')
          .toString(),
      avatar: json['avatar']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (avatar != null && avatar!.isNotEmpty) 'avatar': avatar,
      };
}

class BpmLaunchConditionBranch {
  const BpmLaunchConditionBranch({
    required this.nodeKey,
    required this.nodeName,
    required this.rawNode,
  });

  final String nodeKey;
  final String nodeName;
  final Map<String, dynamic> rawNode;
}

class BpmLaunchNodeAssigneeConfig {
  const BpmLaunchNodeAssigneeConfig({
    required this.assigneeType,
    required this.assignees,
    required this.disabled,
    this.maxSelected,
    this.candidateAssignees = const [],
    this.allowPassWhenEmpty = false,
  });

  /// 1: 用户, 3: 角色
  final int assigneeType;
  final List<BpmLaunchPerson> assignees;
  final bool disabled;
  final int? maxSelected;
  final List<BpmLaunchPerson> candidateAssignees;
  final bool allowPassWhenEmpty;

  BpmLaunchNodeAssigneeConfig copyWith({
    List<BpmLaunchPerson>? assignees,
  }) {
    return BpmLaunchNodeAssigneeConfig(
      assigneeType: assigneeType,
      assignees: assignees ?? this.assignees,
      disabled: disabled,
      maxSelected: maxSelected,
      candidateAssignees: candidateAssignees,
      allowPassWhenEmpty: allowPassWhenEmpty,
    );
  }
}

class BpmLaunchTimelineNode {
  const BpmLaunchTimelineNode({
    required this.nodeKey,
    required this.nodeName,
    required this.nodeType,
    this.setType,
    this.callProcessName,
    this.conditionBranches,
    this.selectedConditionKey,
    this.assigneeConfig,
    this.assigneeDesc,
  });

  final String nodeKey;
  final String nodeName;
  /// 1: 审批人, 2: 抄送人, 4: 条件分支, 5: 子流程, 6: 延迟节点, 7: 触发器
  final int nodeType;
  final int? setType;
  final String? callProcessName;
  final List<BpmLaunchConditionBranch>? conditionBranches;
  final String? selectedConditionKey;
  final BpmLaunchNodeAssigneeConfig? assigneeConfig;
  final String? assigneeDesc;

  bool get isConditionBranch =>
      conditionBranches != null && conditionBranches!.isNotEmpty;
}

class BpmParsedLaunchModel {
  const BpmParsedLaunchModel({
    required this.rootNode,
    required this.startFormPermissions,
  });

  final Map<String, dynamic>? rootNode;
  final List<Map<String, dynamic>> startFormPermissions;
}

/// 1:1 复刻 Web 端 `ItemDrawer.vue` 的流程模型解析、条件分支展开、节点人员配置与提交校验引擎
abstract final class BpmLaunchRouteEngine {
  static BpmParsedLaunchModel parseModelContent(String? modelContentJson) {
    if (modelContentJson == null || modelContentJson.trim().isEmpty) {
      return const BpmParsedLaunchModel(
        rootNode: null,
        startFormPermissions: [],
      );
    }
    try {
      final decoded = jsonDecode(modelContentJson);
      if (decoded is! Map) {
        return const BpmParsedLaunchModel(
          rootNode: null,
          startFormPermissions: [],
        );
      }
      final rawRoot = decoded['nodeConfig'] ?? decoded['childNode'];
      if (rawRoot is! Map) {
        return const BpmParsedLaunchModel(
          rootNode: null,
          startFormPermissions: [],
        );
      }
      final rootNode = Map<String, dynamic>.from(rawRoot);
      final extendConfig = rootNode['extendConfig'];
      final perms = <Map<String, dynamic>>[];
      if (extendConfig is Map && extendConfig['formConfig'] is List) {
        for (final item in extendConfig['formConfig'] as List) {
          if (item is Map) {
            perms.add(Map<String, dynamic>.from(item));
          }
        }
      }
      return BpmParsedLaunchModel(
        rootNode: rootNode,
        startFormPermissions: perms,
      );
    } catch (_) {
      return const BpmParsedLaunchModel(
        rootNode: null,
        startFormPermissions: [],
      );
    }
  }

  /// 1:1 对齐 Web `ItemDrawer.vue#packageProcess`：展开主链、条件分支及抄送/子流程等节点
  static List<BpmLaunchTimelineNode> buildTimeline({
    required Map<String, dynamic>? rootNode,
    required Map<String, String> selectedConditionKeys,
    required Map<String, List<BpmLaunchPerson>> userPickedAssignees,
  }) {
    if (rootNode == null) return const [];
    final out = <BpmLaunchTimelineNode>[];
    _walkNodeChain(
      rootNode,
      selectedConditionKeys: selectedConditionKeys,
      userPickedAssignees: userPickedAssignees,
      out: out,
      guard: 0,
    );
    return out;
  }

  static void _walkNodeChain(
    Map<String, dynamic> startNode, {
    required Map<String, String> selectedConditionKeys,
    required Map<String, List<BpmLaunchPerson>> userPickedAssignees,
    required List<BpmLaunchTimelineNode> out,
    required int guard,
  }) {
    Map<String, dynamic>? cursor = startNode;
    var steps = guard;
    while (cursor != null && steps++ < 60) {
      final rawConds = cursor['conditionNodes'];
      final nodeKey = (cursor['nodeKey'] ?? '').toString();
      final nodeName = (cursor['nodeName'] ?? '流程节点').toString();

      if (rawConds is List && rawConds.isNotEmpty) {
        final branches = rawConds
            .whereType<Map>()
            .map((e) {
              final m = Map<String, dynamic>.from(e);
              return BpmLaunchConditionBranch(
                nodeKey: (m['nodeKey'] ?? '').toString(),
                nodeName: (m['nodeName'] ?? '条件分支').toString(),
                rawNode: m,
              );
            })
            .toList();

        if (branches.isNotEmpty) {
          final currentKey = selectedConditionKeys[nodeKey];
          final selected = branches.firstWhere(
            (b) => b.nodeKey == currentKey,
            orElse: () => branches.first,
          );
          out.add(
            BpmLaunchTimelineNode(
              nodeKey: nodeKey,
              nodeName: nodeName,
              nodeType: 4,
              conditionBranches: branches,
              selectedConditionKey: selected.nodeKey,
            ),
          );
          final branchChild = selected.rawNode['childNode'];
          if (branchChild is Map) {
            _walkNodeChain(
              Map<String, dynamic>.from(branchChild),
              selectedConditionKeys: selectedConditionKeys,
              userPickedAssignees: userPickedAssignees,
              out: out,
              guard: steps,
            );
          }
        }
      } else {
        final type = (cursor['type'] as num?)?.toInt() ??
            int.tryParse('${cursor['type'] ?? 0}') ??
            0;
        if (type != 0) {
          out.add(
            _buildSingleNode(
              cursor,
              nodeKey: nodeKey,
              nodeName: nodeName,
              nodeType: type,
              userPickedAssignees: userPickedAssignees,
            ),
          );
        }
      }

      final next = cursor['childNode'];
      cursor = next is Map ? Map<String, dynamic>.from(next) : null;
    }
  }

  static BpmLaunchTimelineNode _buildSingleNode(
    Map<String, dynamic> node, {
    required String nodeKey,
    required String nodeName,
    required int nodeType,
    required Map<String, List<BpmLaunchPerson>> userPickedAssignees,
  }) {
    final defaultList = _parsePersonList(node['nodeAssigneeList']);
    final picked = userPickedAssignees[nodeKey] ?? defaultList;
    final allowPass = node['allowInitiatorSelectedPass'] == true;

    if (nodeType == 1) {
      final setType = (node['setType'] as num?)?.toInt() ??
          int.tryParse('${node['setType'] ?? ''}');
      final examineLevel = (node['examineLevel'] as num?)?.toInt() ?? 1;
      final selectMode = (node['selectMode'] as num?)?.toInt() ?? 2;
      final rawCandidate = node['nodeCandidate'];
      final candidates = rawCandidate is Map
          ? _parsePersonList(rawCandidate['assignees'])
          : const <BpmLaunchPerson>[];

      switch (setType) {
        case 1:
          return BpmLaunchTimelineNode(
            nodeKey: nodeKey,
            nodeName: nodeName,
            nodeType: nodeType,
            setType: setType,
            assigneeConfig: BpmLaunchNodeAssigneeConfig(
              assigneeType: 1,
              assignees: defaultList,
              disabled: true,
              allowPassWhenEmpty: allowPass,
            ),
          );
        case 2:
        case 6:
          return BpmLaunchTimelineNode(
            nodeKey: nodeKey,
            nodeName: nodeName,
            nodeType: nodeType,
            setType: setType,
            assigneeDesc: examineLevel == 1
                ? '直接主管'
                : '发起人的第$examineLevel级主管',
          );
        case 3:
          return BpmLaunchTimelineNode(
            nodeKey: nodeKey,
            nodeName: nodeName,
            nodeType: nodeType,
            setType: setType,
            assigneeConfig: BpmLaunchNodeAssigneeConfig(
              assigneeType: 3,
              assignees: picked,
              disabled: true,
              allowPassWhenEmpty: allowPass,
            ),
          );
        case 4:
          return BpmLaunchTimelineNode(
            nodeKey: nodeKey,
            nodeName: nodeName,
            nodeType: nodeType,
            setType: setType,
            assigneeConfig: BpmLaunchNodeAssigneeConfig(
              assigneeType: selectMode == 3 ? 3 : 1,
              assignees: picked,
              disabled: false,
              maxSelected: selectMode == 1 ? 1 : null,
              candidateAssignees: candidates,
              allowPassWhenEmpty: allowPass,
            ),
          );
        case 5:
          return BpmLaunchTimelineNode(
            nodeKey: nodeKey,
            nodeName: nodeName,
            nodeType: nodeType,
            setType: setType,
            assigneeDesc: '发起人自己',
          );
        default:
          return BpmLaunchTimelineNode(
            nodeKey: nodeKey,
            nodeName: nodeName,
            nodeType: nodeType,
            setType: setType,
            assigneeConfig: defaultList.isNotEmpty
                ? BpmLaunchNodeAssigneeConfig(
                    assigneeType: 1,
                    assignees: defaultList,
                    disabled: true,
                    allowPassWhenEmpty: allowPass,
                  )
                : null,
          );
      }
    }

    if (nodeType == 2) {
      final allowSelection = node['allowSelection'] == true;
      return BpmLaunchTimelineNode(
        nodeKey: nodeKey,
        nodeName: nodeName,
        nodeType: nodeType,
        assigneeConfig: BpmLaunchNodeAssigneeConfig(
          assigneeType: 1,
          assignees: picked,
          disabled: !allowSelection,
          allowPassWhenEmpty: true,
        ),
      );
    }

    if (nodeType == 5) {
      final callProcess = (node['callProcess'] ?? '').toString();
      final parts = callProcess.split(':');
      final subName = parts.length > 1 ? parts[1] : callProcess;
      return BpmLaunchTimelineNode(
        nodeKey: nodeKey,
        nodeName: nodeName,
        nodeType: nodeType,
        callProcessName: subName,
      );
    }

    return BpmLaunchTimelineNode(
      nodeKey: nodeKey,
      nodeName: nodeName,
      nodeType: nodeType,
    );
  }

  static List<BpmLaunchPerson> _parsePersonList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => BpmLaunchPerson.fromJson(Map<String, dynamic>.from(e)))
        .where((p) => p.id.isNotEmpty)
        .toList();
  }

  /// 生成后端 `ProcessStartDTO.assigneeMap` 所需的精确结构：`{nodeKey: {assigneeList: [...], type: 1|3}}`
  static Map<String, dynamic> buildSubmitAssigneeMap(
    List<BpmLaunchTimelineNode> timeline,
  ) {
    final result = <String, dynamic>{};
    for (final node in timeline) {
      final cfg = node.assigneeConfig;
      if (cfg == null) continue;
      if (cfg.assignees.isEmpty && cfg.disabled) continue;
      // 对齐后端 DynamicAssignee.type / ActorType（0: 用户, 1: 角色, 2: 部门）
      final backendType = cfg.assigneeType == 3 ? 1 : 0;
      result[node.nodeKey] = {
        'assigneeList': cfg.assignees.map((e) => e.toJson()).toList(),
        'type': backendType,
      };
    }
    return result;
  }

  /// 提交前校验：检查必填表单字段（含明细表行内必填列）与必填自选人节点
  static String? validateBeforeSubmit({
    required String? processFormJson,
    required Map<String, dynamic> formData,
    required List<Map<String, dynamic>> startFormPermissions,
    required List<BpmLaunchTimelineNode> timeline,
  }) {
    final permMap = BpmFieldPermissionResolver.parse(startFormPermissions);
    final extracted = _extractSchemaFields(processFormJson);
    final fields = extracted.fields;
    final fieldsById = extracted.fieldsById;
    for (final field in fields) {
      final type = (field['type'] ?? '').toString().toLowerCase();
      if (type == 'divider' ||
          type == 'html' ||
          type == 'statictext' ||
          type == 'approvalopinion') {
        continue;
      }
      final key = (field['key'] ?? field['model'] ?? field['id'] ?? '').toString();
      final id = field['id']?.toString() ?? '';
      final access = permMap[key] ?? (id.isNotEmpty ? permMap[id] : null) ?? BpmFieldAccess.editable;
      if (access != BpmFieldAccess.editable) continue;

      final options = field['options'] is Map
          ? Map<String, dynamic>.from(field['options'] as Map)
          : const <String, dynamic>{};
      final required = options['required'] == true || field['required'] == true;
      final label = (field['label'] ?? field['name'] ?? key).toString();

      final val = formData[key] ?? options['defaultValue'];
      final empty = val == null ||
          (val is String && val.trim().isEmpty) ||
          (val is List && val.isEmpty) ||
          (val is Map && val.isEmpty);
      if (required && empty) {
        return '请填写「$label」';
      }

      if (type == 'subform' && val is List && val.isNotEmpty) {
        final cols = _extractSubformCols(
          field['list'] ?? field['columns'] ?? field['fields'] ?? const [],
          fieldsById,
        );
        for (var i = 0; i < val.length; i++) {
          final row = val[i] is Map
              ? Map<String, dynamic>.from(val[i] as Map)
              : <String, dynamic>{};
          for (final col in cols) {
            final colOpts = col['options'] is Map
                ? Map<String, dynamic>.from(col['options'] as Map)
                : const <String, dynamic>{};
            final colReq = colOpts['required'] == true || col['required'] == true;
            if (!colReq) continue;
            final colKey = (col['key'] ?? col['model'] ?? col['id'] ?? '').toString();
            if (colKey.isEmpty) continue;
            final colVal = row[colKey];
            final colEmpty = colVal == null ||
                (colVal is String && colVal.trim().isEmpty) ||
                (colVal is List && colVal.isEmpty) ||
                (colVal is Map && colVal.isEmpty);
            if (colEmpty) {
              final colLabel = (col['label'] ?? col['name'] ?? colKey).toString();
              return '请填写「$label」第 ${i + 1} 行的「$colLabel」';
            }
          }
        }
      }
    }

    for (final node in timeline) {
      final cfg = node.assigneeConfig;
      if (cfg == null || cfg.disabled || cfg.allowPassWhenEmpty) continue;
      if (node.nodeType == 1 && cfg.assignees.isEmpty) {
        return '请为「${node.nodeName}」选择审批人';
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> _extractSubformCols(
    dynamic rawCols,
    Map<String, Map<String, dynamic>> fieldsById,
  ) {
    final cols = <Map<String, dynamic>>[];
    void collect(dynamic node) {
      if (node is String) {
        final resolved = fieldsById[node];
        if (resolved != null) collect(resolved);
        return;
      }
      if (node is List) {
        for (final item in node) {
          collect(item);
        }
        return;
      }
      if (node is! Map) return;
      final map = Map<String, dynamic>.from(node);
      if (map['columns'] is List) {
        collect(map['columns']);
        return;
      }
      if (map['list'] is List && (map['type'] ?? '').toString().isEmpty) {
        collect(map['list']);
        return;
      }
      if (map['key'] != null || map['model'] != null || map['id'] != null) {
        cols.add(map);
      }
    }
    collect(rawCols);
    return cols;
  }

  static ({
    List<Map<String, dynamic>> fields,
    Map<String, Map<String, dynamic>> fieldsById,
  }) _extractSchemaFields(String? jsonStr) {
    if (jsonStr == null || jsonStr.trim().isEmpty) {
      return (fields: const [], fieldsById: const {});
    }
    try {
      dynamic decoded = jsonDecode(jsonStr);
      if (decoded is Map && decoded['formStructure'] != null) {
        decoded = decoded['formStructure'];
      }
      if (decoded is String && decoded.trim().isNotEmpty) {
        decoded = jsonDecode(decoded);
      }
      final fieldsById = <String, Map<String, dynamic>>{};
      final subformChildIds = <String>{};
      if (decoded is Map && decoded['fields'] is List) {
        for (final item in decoded['fields'] as List) {
          if (item is Map) {
            final fMap = Map<String, dynamic>.from(item);
            final fId = (fMap['id'] ?? fMap['key'] ?? fMap['model'] ?? '').toString();
            if (fId.isNotEmpty) fieldsById[fId] = fMap;
            final fKey = (fMap['key'] ?? fMap['model'] ?? '').toString();
            if (fKey.isNotEmpty) fieldsById.putIfAbsent(fKey, () => fMap);
            if ((fMap['type'] ?? '').toString().toLowerCase() == 'subform') {
              for (final col in _extractSubformCols(
                fMap['list'] ?? fMap['columns'] ?? fMap['fields'] ?? const [],
                fieldsById,
              )) {
                final cid = (col['id'] ?? '').toString();
                final ckey = (col['key'] ?? col['model'] ?? '').toString();
                if (cid.isNotEmpty) subformChildIds.add(cid);
                if (ckey.isNotEmpty) subformChildIds.add(ckey);
              }
            }
          }
        }
      }

      final result = <Map<String, dynamic>>[];
      final seenKeys = <String>{};
      void walk(dynamic node) {
        if (node is String) {
          final resolved = fieldsById[node];
          if (resolved != null) walk(resolved);
          return;
        }
        if (node is List) {
          for (final item in node) {
            walk(item);
          }
          return;
        }
        if (node is! Map) return;
        final map = Map<String, dynamic>.from(node);
        final lower = (map['type'] ?? '').toString().toLowerCase();
        if (lower == 'subform') {
          final key = (map['key'] ?? map['model'] ?? map['id'] ?? '').toString();
          if (key.isEmpty || seenKeys.add('subform:$key')) {
            result.add(map);
          }
          return;
        }
        if (map['columns'] is List) {
          walk(map['columns']);
          return;
        }
        if (map['rows'] is List) {
          walk(map['rows']);
          return;
        }
        if (map['tds'] is List) {
          walk(map['tds']);
          return;
        }
        if (map['list'] is List &&
            (lower.isEmpty ||
                lower == 'grid' ||
                lower == 'tabs' ||
                lower == 'collapse' ||
                lower == 'table' ||
                lower == 'col' ||
                lower == 'tr' ||
                lower == 'td')) {
          walk(map['list']);
          return;
        }
        if (map['fields'] is List && lower.isEmpty) {
          walk(map['fields']);
          return;
        }
        if (map['key'] != null || map['model'] != null || map['id'] != null) {
          final idStr = (map['id'] ?? '').toString();
          final keyStr = (map['key'] ?? map['model'] ?? idStr).toString();
          if (subformChildIds.contains(idStr) || subformChildIds.contains(keyStr)) {
            return;
          }
          if (keyStr.isEmpty || seenKeys.add(keyStr)) {
            result.add(map);
          }
        }
      }

      if (decoded is Map) {
        final layout = decoded['layout'];
        if (layout is Map && (layout['mobile'] is List || layout['pc'] is List)) {
          final mobileList = layout['mobile'];
          final pcList = layout['pc'];
          final chosen = (mobileList is List && mobileList.isNotEmpty) ? mobileList : pcList;
          walk(chosen);
          if (result.isEmpty && decoded['fields'] is List) {
            walk(decoded['fields']);
          }
          return (fields: result, fieldsById: fieldsById);
        }
      }
      walk(decoded);
      return (fields: result, fieldsById: fieldsById);
    } catch (_) {
      return (fields: const [], fieldsById: const {});
    }
  }
}
