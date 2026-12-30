import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/file_preview_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_form_engine.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_js_enhance_runtime.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_org_picker_helper.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_signature_pad_dialog.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_work_calendar_date_picker.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/providers/profile_providers.dart';

/// 移动端动态表单引擎 V2（100% 兼容 Web 端 `erFormEditor` Schema）
///
/// 支持：基础控件 / 组织选人(`selectUser`) / 选部门(`selectDepart`) / 字典(`selectDict`) /
/// 省市区(`region`) / 附件上传(`uploadfile`) / 手写签名(`signature`) /
/// 公式计算(`formula`) / 金额大写(`moneyCapital`) / 流水号(`serialNo`) / 系统字段(`systemField`) /
/// 关联审批单(`relateProcess`) / 明细表移动端卡片化与列汇总(`subform`) /
/// 动态数据源(`dsCode`) / 节点字段级权限(`editable/readonly/hidden/masked`)。
class BpmDynamicForm extends ConsumerStatefulWidget {
  const BpmDynamicForm({
    super.key,
    required this.formConfigJson,
    required this.formData,
    this.readOnly = false,
    this.fieldPermissions,
    this.processInstanceId,
    this.historyRecords = const [],
    this.onChanged,
  });

  final String? formConfigJson;
  final Map<String, dynamic> formData;
  final bool readOnly;
  final dynamic fieldPermissions;
  final String? processInstanceId;
  final List<BpmHistoryRecord> historyRecords;
  final void Function(String key, dynamic value)? onChanged;

  @override
  ConsumerState<BpmDynamicForm> createState() => _BpmDynamicFormState();
}

class _BpmDynamicFormState extends ConsumerState<BpmDynamicForm> {
  final Map<String, List<Map<String, String>>> _remoteOptionsCache = {};
  final Set<String> _loadingOptionKeys = {};
  final Map<String, String> _deptNameCache = {};
  bool _deptLoading = false;
  bool _deptLoaded = false;
  final Map<String, String> _areaNameCache = {};
  bool _areaLoading = false;
  bool _areaLoaded = false;
  final Map<String, Map<String, dynamic>> _subformCellStates = {};
  bool _defaultsSeeded = false;
  BpmJsEnhanceRuntime? _jsEnhanceRuntime;
  bool _onFormLoadRan = false;

  @override
  void initState() {
    super.initState();
    _initJsEnhanceRuntime();
    _scheduleSeedDefaults();
  }

  @override
  void didUpdateWidget(covariant BpmDynamicForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.formConfigJson != widget.formConfigJson) {
      _defaultsSeeded = false;
      _onFormLoadRan = false;
      _subformCellStates.clear();
      _initJsEnhanceRuntime();
      _scheduleSeedDefaults();
    }
  }

  @override
  void dispose() {
    _jsEnhanceRuntime?.dispose();
    super.dispose();
  }

  void _initJsEnhanceRuntime() {
    final enhance = _extractJsEnhanceConfig();
    if (enhance['enabled'] != true || widget.readOnly) return;
    _jsEnhanceRuntime ??= BpmJsEnhanceRuntime(
      onSetValue: (k, v) {
        if (!mounted || k.isEmpty) return;
        widget.onChanged?.call(k, v);
      },
      onSetRowValue: (subKey, rowIdx, colKey, v) {
        if (!mounted || subKey.isEmpty || colKey.isEmpty) return;
        final raw = widget.formData[subKey];
        final rows = raw is List
            ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
            : <Map<String, dynamic>>[];
        while (rows.length <= rowIdx) {
          rows.add(<String, dynamic>{});
        }
        rows[rowIdx][colKey] = v;
        widget.onChanged?.call(subKey, rows);
      },
      onSetRowCellState: (subKey, rowIdx, colKey, st) {
        if (!mounted || subKey.isEmpty || colKey.isEmpty) return;
        setState(() {
          _subformCellStates['$subKey:$rowIdx:$colKey'] = st;
        });
      },
      onCallDataSource: (dsCode, params) {
        return ref.read(bpmApiClientProvider).executeDataSource(
              dsCode: dsCode,
              params: params,
              processInstanceId: widget.processInstanceId,
            );
      },
      onMessage: (level, text) {
        if (!mounted || text.trim().isEmpty) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(text)),
        );
      },
    )..initIfNeeded();

    final onLoadScript = (enhance['onFormLoad'] ?? '').toString().trim();
    if (!_onFormLoadRan && onLoadScript.isNotEmpty) {
      _onFormLoadRan = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _jsEnhanceRuntime?.execute(
          script: onLoadScript,
          formData: Map<String, dynamic>.from(widget.formData),
        );
      });
    }
  }

  void _scheduleSeedDefaults() {
    if (_defaultsSeeded || widget.readOnly) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _defaultsSeeded || widget.readOnly) return;
      _defaultsSeeded = true;
      final fields = _extractFields();
      for (final field in fields) {
        final key = (field['key'] ?? field['model'] ?? field['id'] ?? '').toString();
        if (key.isEmpty) continue;
        final lower = (field['type'] ?? '').toString().toLowerCase();
        final opts = _asMap(field['options']);
        if (lower == 'subform') {
          final existing = widget.formData[key];
          if (existing == null || (existing is List && existing.isEmpty)) {
            final defList = opts['defaultValue'];
            if (defList is List && defList.isNotEmpty) {
              final cols = field['_resolvedColumns'] is List
                  ? (field['_resolvedColumns'] as List)
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList()
                  : _extractSubformColumns(
                      field['list'] ?? field['columns'] ?? field['fields'],
                    );
              final seededRows = <Map<String, dynamic>>[];
              for (final rawRow in defList) {
                final rowMap = rawRow is Map
                    ? Map<String, dynamic>.from(rawRow)
                    : <String, dynamic>{};
                for (final col in cols) {
                  final ck = (col['key'] ?? col['model'] ?? '').toString();
                  final cOpts = _asMap(col['options']);
                  if (ck.isNotEmpty &&
                      !rowMap.containsKey(ck) &&
                      cOpts['defaultValue'] != null &&
                      '${cOpts['defaultValue']}'.isNotEmpty) {
                    rowMap[ck] = cOpts['defaultValue'];
                  }
                }
                seededRows.add(rowMap);
              }
              widget.onChanged?.call(key, seededRows);
            }
          }
        } else if (!widget.formData.containsKey(key) &&
            opts['defaultValue'] != null &&
            '${opts['defaultValue']}'.isNotEmpty) {
          widget.onChanged?.call(key, opts['defaultValue']);
        }
      }
    });
  }

  List<Map<String, dynamic>> _extractFields() {
    if (widget.formConfigJson == null || widget.formConfigJson!.trim().isEmpty) {
      return const [];
    }
    final permMap = BpmFieldPermissionResolver.parse(widget.fieldPermissions);
    try {
      dynamic decoded = jsonDecode(widget.formConfigJson!);
      // Web 端 main 流程的 processForm 外层包装了 {"formStructure": {...}, "formData": {...}}
      if (decoded is Map && decoded['formStructure'] != null) {
        decoded = decoded['formStructure'];
      }
      if (decoded is String && decoded.trim().isNotEmpty) {
        decoded = jsonDecode(decoded);
      }

      // 收集 fields 字典用于解析 layout.mobile / layout.pc 中的字符串 ID 引用
      final fieldsById = <String, Map<String, dynamic>>{};
      final subformChildIds = <String>{};
      if (decoded is Map && decoded['fields'] is List) {
        for (final item in decoded['fields'] as List) {
          if (item is Map) {
            final fMap = Map<String, dynamic>.from(item);
            final fId = (fMap['id'] ?? fMap['key'] ?? fMap['model'] ?? '')
                .toString();
            if (fId.isNotEmpty) fieldsById[fId] = fMap;
            final fKey = (fMap['key'] ?? fMap['model'] ?? '').toString();
            if (fKey.isNotEmpty) fieldsById.putIfAbsent(fKey, () => fMap);
            if ((fMap['type'] ?? '').toString().toLowerCase() == 'subform') {
              _collectSubformChildIds(fMap, subformChildIds);
            }
          }
        }
      }

      final result = <Map<String, dynamic>>[];
      final seenKeys = <String>{};

      void walk(dynamic node,
          {bool insideSubform = false, bool insideTable = false}) {
        if (node is String) {
          final resolved = fieldsById[node];
          if (resolved != null) {
            walk(resolved,
                insideSubform: insideSubform, insideTable: insideTable);
          }
          return;
        }
        if (node is List) {
          for (final item in node) {
            walk(item, insideSubform: insideSubform, insideTable: insideTable);
          }
          return;
        }
        if (node is! Map) return;
        final map = Map<String, dynamic>.from(node);
        final type = (map['type'] ?? '').toString();
        final lower = type.toLowerCase();
        final nodeId = (map['id'] ?? '').toString();
        final nodeKey = (map['key'] ?? map['model'] ?? nodeId).toString();
        if (permMap.isNotEmpty &&
            ((nodeKey.isNotEmpty && permMap[nodeKey] == BpmFieldAccess.hidden) ||
                (nodeId.isNotEmpty && permMap[nodeId] == BpmFieldAccess.hidden))) {
          return;
        }

        // 明细表 subform 作为完整节点保留，不拍平其内部列，同时预解析 fieldsById 中的字符串列引用
        if (lower == 'subform') {
          final key = (map['id'] ?? map['key'] ?? map['model'] ?? '').toString();
          map['_resolvedColumns'] = _extractSubformColumns(
            map['list'] ?? map['columns'] ?? map['fields'] ?? const [],
            fieldsById: fieldsById,
          );
          if (key.isEmpty || seenKeys.add('subform:$key')) {
            result.add(map);
          }
          return;
        }
        if (map['columns'] is List) {
          walk(map['columns'],
              insideSubform: insideSubform,
              insideTable: insideTable || lower == 'tr' || lower == 'td');
          return;
        }
        if (map['rows'] is List) {
          walk(map['rows'],
              insideSubform: insideSubform,
              insideTable: insideTable || lower == 'table');
          return;
        }
        if (map['tds'] is List) {
          walk(map['tds'], insideSubform: insideSubform, insideTable: true);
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
          walk(map['list'],
              insideSubform: insideSubform,
              insideTable: insideTable ||
                  lower == 'table' ||
                  lower == 'tr' ||
                  lower == 'td');
          return;
        }
        if (map['fields'] is List && lower.isEmpty) {
          walk(map['fields'],
              insideSubform: insideSubform, insideTable: insideTable);
          return;
        }
        // 公文表格内的静态标签（姓名/部门/岗位等表头）在移动端卡片表单中无需重复渲染
        if (lower == 'statictext' && insideTable) {
          return;
        }
        // 发起模式下无历史记录时跳过节点意见展示块
        if (lower == 'approvalopinion' &&
            widget.historyRecords.isEmpty &&
            !widget.readOnly) {
          return;
        }
        if (map['key'] != null ||
            map['model'] != null ||
            map['id'] != null ||
            lower == 'divider') {
          final idStr = (map['id'] ?? '').toString();
          final keyStr = (map['key'] ?? map['model'] ?? idStr).toString();
          if (!insideSubform &&
              (subformChildIds.contains(idStr) ||
                  subformChildIds.contains(keyStr))) {
            return;
          }
          if (lower == 'divider' || keyStr.isEmpty || seenKeys.add(keyStr)) {
            result.add(map);
          }
        }
      }

      if (decoded is Map) {
        final layout = decoded['layout'];
        if (layout is Map &&
            (layout['mobile'] is List || layout['pc'] is List)) {
          final mobileList = layout['mobile'];
          final pcList = layout['pc'];
          final chosen = (mobileList is List && mobileList.isNotEmpty)
              ? mobileList
              : pcList;
          walk(chosen);
          // 兜底：如果 layout 解析为空则回退到 fields
          if (result.isEmpty && decoded['fields'] is List) {
            walk(decoded['fields']);
          }
          return result;
        }
      }

      walk(decoded);
      return result;
    } catch (_) {
      return const [];
    }
  }

  void _collectSubformChildIds(Map<String, dynamic> subform, Set<String> out) {
    for (final listKey in const ['columns', 'list', 'fields']) {
      final raw = subform[listKey];
      if (raw is List) {
        for (final item in raw) {
          if (item is String && item.isNotEmpty) {
            out.add(item);
          } else if (item is Map) {
            final id = (item['id'] ?? '').toString();
            final key = (item['key'] ?? item['model'] ?? '').toString();
            if (id.isNotEmpty) out.add(id);
            if (key.isNotEmpty) out.add(key);
          }
        }
      }
    }
  }

  BpmFieldAccess _resolveAccess(
    String key,
    Map<String, BpmFieldAccess> permMap, {
    String? fieldId,
  }) {
    if (permMap.containsKey(key)) {
      final perm = permMap[key]!;
      if (widget.readOnly && perm == BpmFieldAccess.editable) {
        return BpmFieldAccess.readonly;
      }
      return perm;
    }
    if (fieldId != null && fieldId.isNotEmpty && permMap.containsKey(fieldId)) {
      final perm = permMap[fieldId]!;
      if (widget.readOnly && perm == BpmFieldAccess.editable) {
        return BpmFieldAccess.readonly;
      }
      return perm;
    }
    return widget.readOnly ? BpmFieldAccess.readonly : BpmFieldAccess.editable;
  }

  Future<void> _ensureDeptNameMap() async {
    if (_deptLoaded || _deptLoading) return;
    _deptLoading = true;
    try {
      final tree = await ref.read(bpmApiClientProvider).fetchDeptTree();
      final map = <String, String>{};
      void walk(List<Map<String, dynamic>> nodes) {
        for (final n in nodes) {
          final id = (n['id'] ?? n['value'] ?? '').toString().trim();
          final name = (n['name'] ?? n['label'] ?? n['title'] ?? '')
              .toString()
              .trim();
          if (id.isNotEmpty && name.isNotEmpty) {
            map[id] = name;
          }
          if (n['children'] is List) {
            walk(
              (n['children'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList(),
            );
          }
        }
      }
      walk(tree);
      if (mounted) {
        setState(() {
          _deptNameCache.addAll(map);
          _deptLoaded = true;
        });
      }
    } catch (_) {
    } finally {
      _deptLoading = false;
    }
  }

  Future<void> _ensureAreaNameMap() async {
    if (_areaLoaded || _areaLoading) return;
    _areaLoading = true;
    try {
      final tree = await ref.read(bpmApiClientProvider).fetchAreaTree();
      final map = <String, String>{};
      void walk(List<Map<String, dynamic>> nodes) {
        for (final n in nodes) {
          final id = (n['id'] ?? n['code'] ?? n['value'] ?? '')
              .toString()
              .trim();
          final name = (n['name'] ?? n['label'] ?? '').toString().trim();
          if (id.isNotEmpty && name.isNotEmpty) {
            map[id] = name;
          }
          if (n['children'] is List) {
            walk(
              (n['children'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList(),
            );
          }
        }
      }
      walk(tree);
      if (mounted) {
        setState(() {
          _areaNameCache.addAll(map);
          _areaLoaded = true;
        });
      }
    } catch (_) {
    } finally {
      _areaLoading = false;
    }
  }

  Future<void> _ensureDictOptions(String cacheKey, String dictType) async {
    if (_remoteOptionsCache.containsKey(cacheKey) ||
        _loadingOptionKeys.contains(cacheKey) ||
        dictType.isEmpty) {
      return;
    }
    _loadingOptionKeys.add(cacheKey);
    try {
      final opts =
          await ref.read(bpmApiClientProvider).fetchDictOptions(dictType);
      if (mounted) {
        setState(() => _remoteOptionsCache[cacheKey] = opts);
      }
    } catch (_) {
    } finally {
      _loadingOptionKeys.remove(cacheKey);
    }
  }

  Future<void> _ensureDataSourceOptions(String cacheKey, String dsCode) async {
    if (_remoteOptionsCache.containsKey(cacheKey) ||
        _loadingOptionKeys.contains(cacheKey) ||
        dsCode.isEmpty) {
      return;
    }
    _loadingOptionKeys.add(cacheKey);
    try {
      final raw = await ref.read(bpmApiClientProvider).executeDataSource(
            dsCode: dsCode,
            processInstanceId: widget.processInstanceId,
          );
      final opts = <Map<String, String>>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final label = (item['label'] ?? item['name'] ?? item['value'] ?? '')
                .toString();
            final value = (item['value'] ?? item['id'] ?? label).toString();
            opts.add({'label': label, 'value': value});
          } else {
            opts.add({'label': '$item', 'value': '$item'});
          }
        }
      }
      if (mounted) {
        setState(() => _remoteOptionsCache[cacheKey] = opts);
      }
    } catch (_) {
    } finally {
      _loadingOptionKeys.remove(cacheKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = _extractFields();
    final permMap = BpmFieldPermissionResolver.parse(widget.fieldPermissions);

    if (fields.isEmpty) {
      if (widget.formData.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('暂无表单数据', style: TextStyle(color: Colors.grey)),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: widget.formData.entries.map((entry) {
          final access = _resolveAccess(entry.key, permMap);
          if (access == BpmFieldAccess.hidden) return const SizedBox.shrink();
          final rawText = _formatReadOnlyValue(entry.value);
          final displayText = access == BpmFieldAccess.masked
              ? BpmFieldPermissionResolver.maskValue(rawText)
              : rawText;
          return _ReadOnlyFieldRow(label: entry.key, value: displayText);
        }).toList(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...fields.map((field) => _buildField(context, field, permMap)),
        if (_jsEnhanceRuntime != null) _jsEnhanceRuntime!.buildHostWidget(),
      ],
    );
  }

  Widget _buildField(
    BuildContext context,
    Map<String, dynamic> field,
    Map<String, BpmFieldAccess> permMap,
  ) {
    final type = (field['type'] ?? 'input').toString();
    final lowerType = type.toLowerCase();
    if (lowerType == 'divider') {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Divider(height: 1),
      );
    }
    if (lowerType == 'html') {
      final options = _asMap(field['options']);
      final text = (options['defaultValue'] ?? field['label'] ?? '')
          .toString()
          .replaceAll(RegExp(r'<[^>]+>'), '')
          .trim();
      if (text.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: TextStyle(color: ThemeColors.textSecondary(context)),
        ),
      );
    }

    final key = (field['key'] ?? field['model'] ?? field['id'] ?? '').toString();
    final fieldId = field['id']?.toString();
    final access = _resolveAccess(key, permMap, fieldId: fieldId);
    if (access == BpmFieldAccess.hidden) {
      return const SizedBox.shrink();
    }

    final label = (field['label'] ?? field['name'] ?? key).toString();
    final optionsMap = _asMap(field['options']);
    final requiredField =
        optionsMap['required'] == true || field['required'] == true;
    final placeholder = (optionsMap['placeholder'] ?? '请输入$label').toString();
    final rawValue = widget.formData[key] ?? optionsMap['defaultValue'];
    final isFieldReadOnly =
        access != BpmFieldAccess.editable || optionsMap['disabled'] == true;

    // 1. 明细表 subform（移动端卡片化 + 列汇总）
    if (lowerType == 'subform') {
      return _buildSubformField(
        context,
        key: key,
        label: label,
        field: field,
        readOnly: isFieldReadOnly,
      );
    }

    // 2. 公式计算（自动实时计算）
    if (lowerType == 'formula') {
      final expr = (optionsMap['formula'] ?? optionsMap['expression'] ?? '')
          .toString();
      final calc = BpmFormulaEvaluator.evaluate(expr, widget.formData);
      final display = calc != null
          ? calc.toString()
          : _formatReadOnlyValue(rawValue);
      return _ReadOnlyFieldRow(label: label, value: display);
    }

    // 3. 金额大写（自动联动指定数字字段）
    if (lowerType == 'moneycapital') {
      final targetKey =
          (optionsMap['targetField'] ?? optionsMap['bindField'] ?? '')
              .toString();
      final sourceVal = targetKey.isNotEmpty
          ? widget.formData[targetKey]
          : rawValue;
      final formatted = BpmMoneyCapitalFormatter.format(sourceVal);
      return _ReadOnlyFieldRow(
        label: label,
        value: formatted.isNotEmpty ? formatted : '-',
      );
    }

    // 3.5 静态标签与节点审批意见块
    if (lowerType == 'statictext') {
      final text = (optionsMap['text'] ?? label).toString().trim();
      if (text.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: optionsMap['bold'] == true ? FontWeight.w600 : FontWeight.w400,
            color: ThemeColors.textSecondary(context),
          ),
        ),
      );
    }
    if (lowerType == 'approvalopinion') {
      return _buildApprovalOpinionField(
        context,
        label: label,
        optionsMap: optionsMap,
      );
    }

    // 4. 系统字段（发起人 / 部门 / 岗位 / 手机 / 当前日期）& 自动流水号
    if (lowerType == 'systemfield' || lowerType == 'serialno') {
      final profile = ref.watch(currentUserProfileProvider).valueOrNull;
      final userCtx = ref.watch(bpmUserContextProvider).valueOrNull;
      String valueStr = _formatReadOnlyValue(rawValue);
      if (valueStr == '-' && lowerType == 'systemfield') {
        final sysKind = (optionsMap['sysType'] ??
                optionsMap['systemType'] ??
                optionsMap['fieldType'] ??
                '')
            .toString()
            .toLowerCase();
        if (sysKind.contains('dept')) {
          final ctxDept = userCtx?['deptName']?.toString().trim();
          valueStr = (ctxDept != null && ctxDept.isNotEmpty)
              ? ctxDept
              : (profile?.departmentName ?? '-');
        } else if (sysKind.contains('post')) {
          final ctxPost = userCtx?['postName']?.toString().trim();
          valueStr = (ctxPost != null && ctxPost.isNotEmpty) ? ctxPost : '-';
        } else if (sysKind.contains('mobile')) {
          final ctxMobile = userCtx?['mobile']?.toString().trim();
          valueStr = (ctxMobile != null && ctxMobile.isNotEmpty)
              ? ctxMobile
              : (profile?.mobile ?? '-');
        } else if (sysKind.contains('date') || sysKind.contains('time')) {
          final now = DateTime.now();
          valueStr =
              '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        } else {
          final ctxName = userCtx?['nickname']?.toString().trim();
          valueStr = (ctxName != null && ctxName.isNotEmpty)
              ? ctxName
              : (profile?.nickname ?? '-');
        }
        if (!widget.readOnly &&
            key.isNotEmpty &&
            valueStr != '-' &&
            (rawValue == null || rawValue.toString().trim().isEmpty)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final cur = widget.formData[key];
            if (cur == null || cur.toString().trim().isEmpty) {
              widget.onChanged?.call(key, valueStr);
            }
          });
        }
      } else if (valueStr == '-' && lowerType == 'serialno') {
        valueStr = '提交后自动生成';
      }
      return _ReadOnlyFieldRow(label: label, value: valueStr);
    }

    // 5. 文件上传 / 手写签名（只读态亦可点击预览）
    if (lowerType == 'uploadfile') {
      return _buildUploadField(
        context,
        key: key,
        label: label,
        rawValue: rawValue,
        readOnly: isFieldReadOnly,
        requiredField: requiredField,
      );
    }
    if (lowerType == 'signature') {
      return _buildSignatureField(
        context,
        key: key,
        label: label,
        rawValue: rawValue,
        readOnly: isFieldReadOnly,
        requiredField: requiredField,
      );
    }

    // 预加载只读/编辑共用选项与名称映射（部门 / 省市区 / 字典 / 动态数据源）
    final dsCode = (optionsMap['dsCode'] ?? optionsMap['dataSourceCode'] ?? '')
        .toString()
        .trim();
    final dictCode = (optionsMap['dictCode'] ?? optionsMap['dictType'] ?? '')
        .toString()
        .trim();
    List<Map<String, String>> choiceItems;
    if (lowerType == 'selectdict' && dictCode.isNotEmpty) {
      final cacheKey = 'dict:$dictCode';
      _ensureDictOptions(cacheKey, dictCode);
      choiceItems = _remoteOptionsCache[cacheKey] ?? const [];
    } else if (dsCode.isNotEmpty) {
      final cacheKey = 'ds:$dsCode';
      _ensureDataSourceOptions(cacheKey, dsCode);
      choiceItems = _remoteOptionsCache[cacheKey] ?? const [];
    } else {
      choiceItems = _extractOptions(
        optionsMap['options'] ?? optionsMap['data'] ?? field['data'],
      );
    }
    if (lowerType == 'selectdepart') {
      _ensureDeptNameMap();
    } else if (lowerType == 'region') {
      _ensureAreaNameMap();
    }

    // 6. 通用只读 / 脱敏展示（优先命中归档快照 __labelSnapshots）
    if (isFieldReadOnly) {
      final snapshots = _asMap(widget.formData['__labelSnapshots']);
      final snapVal = snapshots[key]?.toString().trim();
      final formatted = _formatFieldDisplayValue(
        lowerType,
        rawValue,
        optionsMap: optionsMap,
        choiceItems: choiceItems,
      );
      final resolvedDisplay = (snapVal != null &&
              snapVal.isNotEmpty &&
              (formatted == '-' ||
                  formatted == '加载中...' ||
                  formatted == rawValue?.toString().trim()))
          ? snapVal
          : formatted;
      final display = access == BpmFieldAccess.masked
          ? BpmFieldPermissionResolver.maskValue(resolvedDisplay)
          : resolvedDisplay;
      return _ReadOnlyFieldRow(label: label, value: display);
    }

    final labelText = requiredField ? '$label *' : label;

    // 7. 组织选人 selectUser
    if (lowerType == 'selectuser') {
      final display = _formatReadOnlyValue(rawValue);
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          onTap: () async {
            final multiple = optionsMap['multiple'] == true;
            final picked = await pickOrgContacts(
              context,
              ref,
              maxCount: multiple ? null : 1,
            );
            if (picked.isEmpty) return;
            if (multiple) {
              widget.onChanged?.call(
                key,
                picked.map((u) => {'id': u.id, 'name': u.name}).toList(),
              );
            } else {
              widget.onChanged?.call(key, {
                'id': picked.first.id,
                'name': picked.first.name,
              });
            }
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: labelText,
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.person_search_outlined, size: 20),
            ),
            child: Text(
              display != '-' ? display : '点击选择人员',
              style: TextStyle(
                color: display != '-' ? null : Colors.grey,
              ),
            ),
          ),
        ),
      );
    }

    // 8. 选部门 selectDepart
    if (lowerType == 'selectdepart') {
      final display = _formatFieldDisplayValue(
        lowerType,
        rawValue,
        optionsMap: optionsMap,
      );
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          onTap: () => _openDeptPicker(context, key, label),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: labelText,
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.account_tree_outlined, size: 20),
            ),
            child: Text(
              display != '-' ? display : '点击选择部门',
              style: TextStyle(color: display != '-' ? null : Colors.grey),
            ),
          ),
        ),
      );
    }

    // 9. 省市区 region
    if (lowerType == 'region') {
      final display = _formatReadOnlyValue(rawValue);
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          onTap: () => _openRegionPicker(context, key, label),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: labelText,
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.location_on_outlined, size: 20),
            ),
            child: Text(
              display != '-' ? display : '请选择省市区',
              style: TextStyle(color: display != '-' ? null : Colors.grey),
            ),
          ),
        ),
      );
    }

    // 9.5 关联审批单 relateProcess
    if (lowerType == 'relateprocess') {
      final display = _formatReadOnlyValue(rawValue);
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          onTap: () => _openRelateProcessPicker(context, key, label),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: labelText,
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.link_rounded, size: 20),
            ),
            child: Text(
              display != '-' ? display : '点击关联审批单',
              style: TextStyle(color: display != '-' ? null : Colors.grey),
            ),
          ),
        ),
      );
    }

    // 10. 字典 selectDict 或绑定动态数据源 dsCode 的下拉（choiceItems 已在上方预加载）

    switch (lowerType) {
      case 'textarea':
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextFormField(
            initialValue: rawValue?.toString() ?? '',
            maxLines: 3,
            decoration: InputDecoration(
              labelText: labelText,
              hintText: placeholder,
              border: const OutlineInputBorder(),
            ),
            validator: requiredField
                ? (v) => (v == null || v.trim().isEmpty) ? '请填写$label' : null
                : null,
            onChanged: (v) => widget.onChanged?.call(key, v),
          ),
        );

      case 'number':
        final unit = optionsMap['unit']?.toString() ?? '';
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextFormField(
            initialValue: rawValue?.toString() ?? '',
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: labelText,
              hintText: placeholder,
              suffixText: unit.isNotEmpty ? unit : null,
              border: const OutlineInputBorder(),
            ),
            validator: requiredField
                ? (v) => (v == null || v.trim().isEmpty) ? '请填写$label' : null
                : null,
            onChanged: (v) => widget.onChanged?.call(key, num.tryParse(v) ?? v),
          ),
        );

      case 'switch':
        final checked =
            rawValue == true || rawValue == 1 || rawValue == 'true';
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(labelText),
            value: checked,
            onChanged: (v) => widget.onChanged?.call(key, v),
          ),
        );

      case 'rate':
        final current = (rawValue is num ? rawValue.toInt() : 0).clamp(0, 5);
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(labelText, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 4),
              Row(
                children: List.generate(5, (idx) {
                  final star = idx + 1;
                  return IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34),
                    icon: Icon(
                      star <= current
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: const Color(0xFFF59E0B),
                    ),
                    onPressed: () => widget.onChanged?.call(key, star),
                  );
                }),
              ),
            ],
          ),
        );

      case 'slider':
        final min = (optionsMap['min'] as num?)?.toDouble() ?? 0;
        final max = (optionsMap['max'] as num?)?.toDouble() ?? 100;
        final val = (rawValue is num ? rawValue.toDouble() : min).clamp(min, max);
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(labelText, style: const TextStyle(fontSize: 13)),
                  const Spacer(),
                  Text(val.toStringAsFixed(0)),
                ],
              ),
              Slider(
                min: min,
                max: max,
                value: val,
                onChanged: (v) => widget.onChanged?.call(key, v.round()),
              ),
            ],
          ),
        );

      case 'select':
      case 'selectdict':
      case 'radio':
      case 'cascader':
        final currentVal = rawValue?.toString();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: DropdownButtonFormField<String>(
            initialValue: choiceItems.any((e) => e['value'] == currentVal)
                ? currentVal
                : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: labelText,
              border: const OutlineInputBorder(),
            ),
            items: choiceItems
                .map(
                  (opt) => DropdownMenuItem<String>(
                    value: opt['value'],
                    child: Text(
                      opt['label'] ?? '',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            validator: requiredField
                ? (v) => (v == null || v.isEmpty) ? '请选择$label' : null
                : null,
            onChanged: (v) {
              widget.onChanged?.call(key, v);
              if (v != null && v.isNotEmpty) {
                final matched = choiceItems
                    .where((opt) => opt['value'] == v)
                    .firstOrNull;
                final lbl = matched?['label'];
                if (lbl != null && lbl.isNotEmpty) {
                  final snaps = Map<String, dynamic>.from(
                    _asMap(widget.formData['__labelSnapshots']),
                  );
                  snaps[key] = lbl;
                  widget.onChanged?.call('__labelSnapshots', snaps);
                }
              }
            },
          ),
        );

      case 'checkbox':
        final selected = rawValue is List
            ? rawValue.map((e) => e.toString()).toSet()
            : <String>{};
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(labelText, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: choiceItems.map((opt) {
                  final val = opt['value'] ?? '';
                  final isSelected = selected.contains(val);
                  return FilterChip(
                    label: Text(opt['label'] ?? val),
                    selected: isSelected,
                    onSelected: (on) {
                      final next = Set<String>.from(selected);
                      if (on) {
                        next.add(val);
                      } else {
                        next.remove(val);
                      }
                      widget.onChanged?.call(key, next.toList());
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );

      case 'date':
      case 'time':
        final dateSubType = (optionsMap['type'] ?? '').toString().toLowerCase();
        final linkCal =
            lowerType == 'date' && optionsMap['linkWorkCalendar'] == true;
        final displayText = lowerType == 'date'
            ? (_formatDateValue(
                  rawValue,
                  includeTime: dateSubType.contains('datetime'),
                ) ??
                _formatReadOnlyValue(rawValue))
            : _formatReadOnlyValue(rawValue);
        final shownText = displayText == '-' ? '' : displayText;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () async {
                  if (lowerType == 'time') {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime:
                          _parseTimeOfDay(shownText) ?? TimeOfDay.now(),
                    );
                    if (picked != null && context.mounted) {
                      widget.onChanged?.call(
                        key,
                        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
                      );
                    }
                  } else if (dateSubType.contains('range')) {
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (range != null) {
                      widget.onChanged?.call(key, [
                        _fmtDate(range.start),
                        _fmtDate(range.end),
                      ]);
                    }
                  } else {
                    final initial =
                        DateTime.tryParse(shownText) ?? DateTime.now();
                    final picked = linkCal
                        ? await showBpmWorkCalendarDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          )
                        : await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                    if (picked != null) {
                      if (dateSubType.contains('datetime') && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          widget.onChanged?.call(
                            key,
                            '${_fmtDate(picked)} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00',
                          );
                          return;
                        }
                      }
                      widget.onChanged?.call(key, _fmtDate(picked));
                    }
                  }
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: labelText,
                    border: const OutlineInputBorder(),
                    suffixIcon: Icon(
                      lowerType == 'time'
                          ? Icons.access_time
                          : Icons.calendar_today,
                      size: 18,
                    ),
                  ),
                  child: Text(
                    shownText.isNotEmpty ? shownText : '请选择$label',
                    style: TextStyle(
                      color: shownText.isNotEmpty ? null : Colors.grey,
                    ),
                  ),
                ),
              ),
              if (linkCal && shownText.length >= 10)
                _buildWorkCalendarBadge(context, shownText.substring(0, 10)),
            ],
          ),
        );

      default:
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextFormField(
            initialValue: rawValue?.toString() ?? '',
            decoration: InputDecoration(
              labelText: labelText,
              hintText: placeholder,
              border: const OutlineInputBorder(),
            ),
            validator: requiredField
                ? (v) => (v == null || v.trim().isEmpty) ? '请填写$label' : null
                : null,
            onChanged: (v) => widget.onChanged?.call(key, v),
          ),
        );
    }
  }

  List<Map<String, dynamic>> _extractSubformColumns(
    dynamic rawCols, {
    Map<String, Map<String, dynamic>>? fieldsById,
  }) {
    final cols = <Map<String, dynamic>>[];
    void collect(dynamic node) {
      if (node is String) {
        final resolved = fieldsById?[node];
        if (resolved != null) {
          collect(resolved);
        }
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

  /// 明细表移动端卡片化渲染 + 自动数值列汇总统计（支持分单位汇总）
  Widget _buildSubformField(
    BuildContext context, {
    required String key,
    required String label,
    required Map<String, dynamic> field,
    required bool readOnly,
  }) {
    final cols = field['_resolvedColumns'] is List
        ? (field['_resolvedColumns'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : _extractSubformColumns(
            field['list'] ?? field['columns'] ?? field['fields'] ?? const [],
          );

    final rawRows = widget.formData[key];
    final rows = rawRows is List
        ? rawRows
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    // 计算数值列合计（支持 summaryGroupField + summaryUnitMap 分单位展示）
    final summaryDisplays = <String, String>{};
    for (final col in cols) {
      final colType = (col['type'] ?? '').toString().toLowerCase();
      final colKey = (col['key'] ?? col['model'] ?? '').toString();
      final colLabel = (col['label'] ?? colKey).toString();
      final colOpts = _asMap(col['options']);
      if ((colType == 'number' || colOpts['enableSummary'] == true) &&
          colKey.isNotEmpty) {
        final groupField = colOpts['summaryGroupField']?.toString();
        final unitMap = colOpts['summaryUnitMap'] is Map
            ? Map<String, dynamic>.from(colOpts['summaryUnitMap'] as Map)
            : null;
        if (groupField != null && groupField.isNotEmpty && unitMap != null) {
          final byUnit = <String, double>{};
          for (final row in rows) {
            final v = row[colKey];
            final n = v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
            if (n != null && n != 0) {
              final gVal = row[groupField]?.toString() ?? '';
              final unit = unitMap[gVal]?.toString() ?? '';
              byUnit[unit] = (byUnit[unit] ?? 0) + n;
            }
          }
          if (byUnit.isNotEmpty) {
            summaryDisplays[colLabel] = byUnit.entries
                .map((e) {
                  final numStr = e.value == e.value.roundToDouble()
                      ? e.value.toStringAsFixed(0)
                      : e.value.toStringAsFixed(1);
                  return e.key.isNotEmpty ? '$numStr ${e.key}' : numStr;
                })
                .join(' + ');
          }
        } else {
          var sum = 0.0;
          for (final row in rows) {
            final v = row[colKey];
            final n = v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
            if (n != null) sum += n;
          }
          summaryDisplays[colLabel] = sum.toStringAsFixed(2);
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$label（${rows.length} 条明细）',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              if (!readOnly)
                TextButton.icon(
                  onPressed: () {
                    final newRow = <String, dynamic>{};
                    for (final col in cols) {
                      final ck = (col['key'] ?? col['model'] ?? '').toString();
                      final cOpts = _asMap(col['options']);
                      if (ck.isNotEmpty &&
                          cOpts['defaultValue'] != null &&
                          '${cOpts['defaultValue']}'.isNotEmpty) {
                        newRow[ck] = cOpts['defaultValue'];
                      }
                    }
                    final next = [...rows, newRow];
                    widget.onChanged?.call(key, next);
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('添加明细'),
                ),
            ],
          ),
          if (rows.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
                ),
              ),
              child: const Text(
                '暂无明细记录',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            )
          else
            for (var i = 0; i < rows.length; i++)
              Container(
                key: ValueKey('${key}_row_${i}_${rows.length}'),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '明细 ${i + 1}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        if (!readOnly &&
                            _asMap(field['options'])['allowCopyRow'] != false)
                          IconButton(
                            tooltip: '复制行',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.copy_outlined, size: 17),
                            onPressed: () {
                              final cloned = Map<String, dynamic>.from(rows[i]);
                              final next = List<Map<String, dynamic>>.from(rows)
                                ..insert(i + 1, cloned);
                              widget.onChanged?.call(key, next);
                            },
                          ),
                        if (!readOnly)
                          IconButton(
                            tooltip: '删除行',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Colors.redAccent,
                            ),
                            onPressed: () {
                              final next = List<Map<String, dynamic>>.from(rows)
                                ..removeAt(i);
                              widget.onChanged?.call(key, next);
                            },
                          ),
                      ],
                    ),
                    const Divider(height: 12),
                    for (final col in cols)
                      _buildSubformCell(
                        subformKey: key,
                        rowIndex: i,
                        col: col,
                        row: rows[i],
                        readOnly: readOnly,
                        onCellChanged: (colKey, val) {
                          final next = List<Map<String, dynamic>>.from(rows);
                          final updatedRow = Map<String, dynamic>.from(next[i]);
                          updatedRow[colKey] = val;
                          next[i] = updatedRow;
                          widget.onChanged?.call(key, next);
                          _runSubformEnhance(
                            subformKey: key,
                            rowIndex: i,
                            changedKey: colKey,
                            rows: next,
                          );
                        },
                      ),
                  ],
                ),
              ),
          if (summaryDisplays.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 4,
                children: summaryDisplays.entries
                    .map(
                      (e) => Text(
                        '${e.key}合计：${e.value}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubformCell({
    required String subformKey,
    required int rowIndex,
    required Map<String, dynamic> col,
    required Map<String, dynamic> row,
    required bool readOnly,
    required void Function(String colKey, dynamic value) onCellChanged,
  }) {
    final colKey = (col['key'] ?? col['model'] ?? '').toString();
    final colLabel = (col['label'] ?? colKey).toString();
    final colType = (col['type'] ?? 'input').toString().toLowerCase();
    final colOptions = _asMap(col['options']);
    final val = row[colKey];
    final cellState = _subformCellStates['$subformKey:$rowIndex:$colKey'];
    final renderAs = cellState?['renderAs']?.toString();
    if (renderAs == 'hidden') {
      return _ReadOnlyFieldRow(label: colLabel, value: '-');
    }
    final isCellDisabled =
        readOnly || (cellState?['disabled'] as bool? ?? colOptions['disabled'] == true);
    if (readOnly) {
      final colDict = (colOptions['dictCode'] ?? colOptions['dictType'] ?? '')
          .toString()
          .trim();
      final colDs = (colOptions['dsCode'] ?? colOptions['dataSourceCode'] ?? '')
          .toString()
          .trim();
      List<Map<String, String>> colChoices;
      if (colType == 'selectdict' && colDict.isNotEmpty) {
        final cacheKey = 'dict:$colDict';
        _ensureDictOptions(cacheKey, colDict);
        colChoices = _remoteOptionsCache[cacheKey] ?? const [];
      } else if (colDs.isNotEmpty) {
        final cacheKey = 'ds:$colDs';
        _ensureDataSourceOptions(cacheKey, colDs);
        colChoices = _remoteOptionsCache[cacheKey] ?? const [];
      } else {
        colChoices = _extractOptions(
          colOptions['options'] ?? colOptions['data'] ?? col['data'],
        );
      }
      if (colType == 'selectdepart') _ensureDeptNameMap();
      if (colType == 'region') _ensureAreaNameMap();
      return _ReadOnlyFieldRow(
        label: colLabel,
        value: _formatFieldDisplayValue(
          colType,
          val,
          optionsMap: colOptions,
          choiceItems: colChoices,
        ),
      );
    }
    if (colType == 'switch' || colType == 'checkbox') {
      final boolVal = val == true || val?.toString() == 'true' || val == 1;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(colLabel, style: const TextStyle(fontSize: 13)),
          value: boolVal,
          onChanged: (v) => onCellChanged(colKey, v),
        ),
      );
    }
    if (colType == 'select' ||
        colType == 'radio' ||
        colType == 'selectdict' ||
        colType == 'cascader') {
      final colDict = (colOptions['dictCode'] ?? colOptions['dictType'] ?? '')
          .toString()
          .trim();
      final colDs = (colOptions['dsCode'] ?? colOptions['dataSourceCode'] ?? '')
          .toString()
          .trim();
      List<Map<String, String>> choices;
      if (colType == 'selectdict' && colDict.isNotEmpty) {
        final cacheKey = 'dict:$colDict';
        _ensureDictOptions(cacheKey, colDict);
        choices = _remoteOptionsCache[cacheKey] ?? const [];
      } else if (colDs.isNotEmpty) {
        final cacheKey = 'ds:$colDs';
        _ensureDataSourceOptions(cacheKey, colDs);
        choices = _remoteOptionsCache[cacheKey] ?? const [];
      } else {
        choices = _extractOptions(
          colOptions['options'] ?? colOptions['data'] ?? col['data'],
        );
      }
      if (choices.isNotEmpty) {
        final currentVal = val?.toString();
        final matched = choices.any((c) => c['value'] == currentVal)
            ? currentVal
            : null;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DropdownButtonFormField<String>(
            initialValue: matched,
            decoration: InputDecoration(
              labelText: colLabel,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            items: choices
                .map(
                  (c) => DropdownMenuItem<String>(
                    value: c['value'] ?? '',
                    child: Text(c['label'] ?? c['value'] ?? ''),
                  ),
                )
                .toList(),
            onChanged: (v) => onCellChanged(colKey, v),
          ),
        );
      }
    }
    if (renderAs == 'select' && cellState?['options'] is List) {
      final currentVal = val?.toString();
      final dynamicOpts = (cellState!['options'] as List)
          .whereType<Map>()
          .map((e) => {
                'label': (e['label'] ?? e['value'] ?? '').toString(),
                'value': (e['value'] ?? e['label'] ?? '').toString(),
              })
          .toList();
      final matched = dynamicOpts.any((c) => c['value'] == currentVal)
          ? currentVal
          : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DropdownButtonFormField<String>(
          key: ValueKey('${subformKey}_${rowIndex}_${colKey}_select_$matched'),
          initialValue: matched,
          decoration: InputDecoration(
            labelText: colLabel,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          items: dynamicOpts
              .map(
                (c) => DropdownMenuItem<String>(
                  value: c['value'] ?? '',
                  child: Text(c['label'] ?? ''),
                ),
              )
              .toList(),
          onChanged: isCellDisabled ? null : (v) => onCellChanged(colKey, v),
        ),
      );
    }
    if (colType == 'time') {
      final displayText = val?.toString() ?? '';
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: () async {
            final initial = _parseTimeOfDay(displayText) ?? TimeOfDay.now();
            final picked = await showTimePicker(
              context: context,
              initialTime: initial,
            );
            if (picked == null) return;
            final formatted =
                '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
            onCellChanged(colKey, formatted);
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: colLabel,
              isDense: true,
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.access_time, size: 16),
            ),
            child: Text(
              displayText.isEmpty ? '请选择$colLabel' : displayText,
              style: TextStyle(
                fontSize: 13,
                color: displayText.isEmpty ? Colors.grey : null,
              ),
            ),
          ),
        ),
      );
    }
    if (colType == 'date' || colType == 'datetime') {
      final displayText = _formatDateValue(
            val,
            includeTime: colType == 'datetime',
          ) ??
          _formatReadOnlyValue(val);
      final shownText = displayText == '-' ? '' : displayText;
      final linkCal = colOptions['linkWorkCalendar'] == true;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final initial = DateTime.tryParse(shownText) ?? now;
                final pickedDate = linkCal
                    ? await showBpmWorkCalendarDatePicker(
                        context: context,
                        initialDate: initial,
                        firstDate: DateTime(1970),
                        lastDate: DateTime(2100),
                      )
                    : await showDatePicker(
                        context: context,
                        initialDate: initial,
                        firstDate: DateTime(1970),
                        lastDate: DateTime(2100),
                      );
                if (pickedDate == null) return;
                final formatted =
                    '${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}';
                onCellChanged(colKey, formatted);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: colLabel,
                  isDense: true,
                  border: const OutlineInputBorder(),
                  suffixIcon:
                      const Icon(Icons.calendar_today_outlined, size: 16),
                ),
                child: Text(
                  shownText.isEmpty ? '请选择$colLabel' : shownText,
                  style: TextStyle(
                    fontSize: 13,
                    color: shownText.isEmpty ? Colors.grey : null,
                  ),
                ),
              ),
            ),
            if (linkCal && shownText.length >= 10)
              _buildWorkCalendarBadge(context, shownText.substring(0, 10)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _SyncedTextFormField(
        value: val?.toString() ?? '',
        labelText: colLabel,
        enabled: !isCellDisabled,
        maxLines: colType == 'textarea' ? 3 : 1,
        keyboardType: colType == 'number'
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        onChanged: (v) =>
            onCellChanged(colKey, colType == 'number' ? (num.tryParse(v) ?? v) : v),
      ),
    );
  }

  Widget _buildUploadField(
    BuildContext context, {
    required String key,
    required String label,
    required dynamic rawValue,
    required bool readOnly,
    required bool requiredField,
  }) {
    final files = _normalizeFileList(rawValue);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                requiredField && !readOnly ? '$label *' : label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              if (!readOnly)
                TextButton.icon(
                  onPressed: () async {
                    final picked = await FilePicker.platform.pickFiles(
                      withData: true,
                    );
                    final file = picked?.files.firstOrNull;
                    if (file == null || file.bytes == null) return;
                    try {
                      final url = await ref
                          .read(bpmApiClientProvider)
                          .uploadFileBytes(
                            bytes: file.bytes!,
                            fileName: file.name,
                          );
                      final next = [
                        ...files,
                        {'name': file.name, 'url': url, 'size': file.size},
                      ];
                      widget.onChanged?.call(key, next);
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('上传失败：$e')),
                      );
                    }
                  },
                  icon: const Icon(Icons.upload_file_outlined, size: 16),
                  label: const Text('上传附件'),
                ),
            ],
          ),
          if (files.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('暂无附件', style: TextStyle(color: Colors.grey, fontSize: 12)),
            )
          else
            ...files.asMap().entries.map((entry) {
              final f = entry.value;
              final name = (f['name'] ?? '附件').toString();
              final url = (f['url'] ?? '').toString();
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.attach_file, size: 18),
                title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (url.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        onPressed: () => context.push(
                          RoutePaths.filePreview,
                          extra: FilePreviewRouteArgs(
                            fileId: (f['id'] ?? f['fileId'] ?? '').toString(),
                            fileName: name,
                            mimeType: (f['mimeType'] ?? f['type'] ?? '').toString(),
                            fileSize: (f['size'] as num?)?.toInt() ?? 0,
                            fileUrl: url,
                          ),
                        ),
                      ),
                    if (!readOnly)
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.redAccent,
                        ),
                        onPressed: () {
                          final next = List<Map<String, dynamic>>.from(files)
                            ..removeAt(entry.key);
                          widget.onChanged?.call(key, next);
                        },
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSignatureField(
    BuildContext context, {
    required String key,
    required String label,
    required dynamic rawValue,
    required bool readOnly,
    required bool requiredField,
  }) {
    final url = rawValue?.toString().trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                requiredField && !readOnly ? '$label *' : label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              if (!readOnly)
                TextButton.icon(
                  onPressed: () async {
                    final pngBytes = await BpmSignaturePadDialog.show(context);
                    if (pngBytes == null) return;
                    try {
                      final uploadedUrl = await ref
                          .read(bpmApiClientProvider)
                          .uploadFileBytes(
                            bytes: pngBytes,
                            fileName:
                                'signature_${DateTime.now().millisecondsSinceEpoch}.png',
                          );
                      widget.onChanged?.call(key, uploadedUrl);
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('签名上传失败：$e')),
                      );
                    }
                  },
                  icon: const Icon(Icons.draw_outlined, size: 16),
                  label: Text(url.isEmpty ? '点击签名' : '重签'),
                ),
            ],
          ),
          if (url.startsWith('http'))
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                url,
                height: 88,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Text('签名图片加载失败'),
              ),
            )
          else
            const Text('暂未签名', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Future<void> _openDeptPicker(
    BuildContext context,
    String key,
    String label,
  ) async {
    try {
      final tree = await ref.read(bpmApiClientProvider).fetchDeptTree();
      final flat = <Map<String, String>>[];
      void walk(List<Map<String, dynamic>> nodes, String prefix) {
        for (final n in nodes) {
          final id = (n['id'] ?? '').toString();
          final name = (n['name'] ?? '').toString();
          flat.add({'id': id, 'name': prefix.isEmpty ? name : '$prefix / $name'});
          if (n['children'] is List) {
            walk(
              (n['children'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList(),
              prefix.isEmpty ? name : '$prefix / $name',
            );
          }
        }
      }
      walk(tree, '');
      if (!context.mounted) return;
      final picked = await showModalBottomSheet<Map<String, String>>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  '选择$label',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ...flat.map(
                (d) => ListTile(
                  title: Text(d['name'] ?? ''),
                  onTap: () => Navigator.of(ctx).pop(d),
                ),
              ),
            ],
          ),
        ),
      );
      if (picked != null) {
        widget.onChanged?.call(key, picked);
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载部门失败：$e')),
      );
    }
  }

  Future<void> _openRelateProcessPicker(
    BuildContext context,
    String key,
    String label,
  ) async {
    try {
      final page = await ref.read(bpmApiClientProvider).fetchTaskPage(
            BpmTabKind.myApplication,
            pageNum: 1,
            pageSize: 30,
          );
      if (!context.mounted) return;
      final picked = await showModalBottomSheet<BpmTaskItem>(
        context: context,
        builder: (ctx) => SafeArea(
          child: page.records.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('暂无可关联的审批单')),
                )
              : ListView(
                  shrinkWrap: true,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        '选择$label',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...page.records.map(
                      (item) => ListTile(
                        title: Text(item.displayTitle),
                        subtitle: Text(
                          item.createTime ?? item.instanceId,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onTap: () => Navigator.of(ctx).pop(item),
                      ),
                    ),
                  ],
                ),
        ),
      );
      if (picked != null) {
        widget.onChanged?.call(key, {
          'instanceId': picked.instanceId,
          'title': picked.displayTitle,
          'name': picked.displayTitle,
        });
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载审批单失败：$e')),
      );
    }
  }

  Future<void> _openRegionPicker(
    BuildContext context,
    String key,
    String label,
  ) async {
    try {
      final tree = await ref.read(bpmApiClientProvider).fetchAreaTree();
      if (!context.mounted) return;
      final selectedNames = <String>[];
      var currentLevel = tree;
      while (currentLevel.isNotEmpty && context.mounted) {
        final chosen = await showModalBottomSheet<Map<String, dynamic>>(
          context: context,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedNames.isEmpty
                              ? '选择$label'
                              : selectedNames.join(' / '),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (selectedNames.isNotEmpty)
                        TextButton(
                          onPressed: () =>
                              Navigator.of(ctx).pop(const {'__done__': true}),
                          child: const Text('确定当前'),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: currentLevel.map((area) {
                      final hasChildren = area['children'] is List &&
                          (area['children'] as List).isNotEmpty;
                      return ListTile(
                        title: Text((area['name'] ?? '').toString()),
                        trailing: hasChildren
                            ? const Icon(Icons.chevron_right_rounded, size: 18)
                            : null,
                        onTap: () => Navigator.of(ctx).pop(area),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
        if (chosen == null) {
          return;
        }
        if (chosen['__done__'] == true) {
          break;
        }
        final name = (chosen['name'] ?? '').toString().trim();
        if (name.isNotEmpty) {
          selectedNames.add(name);
        }
        final nextRaw = chosen['children'];
        if (nextRaw is List && nextRaw.isNotEmpty) {
          currentLevel = nextRaw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } else {
          break;
        }
      }
      if (selectedNames.isNotEmpty) {
        widget.onChanged?.call(key, selectedNames.join(' / '));
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加载省市区失败：$e')),
      );
    }
  }

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};

  List<Map<String, dynamic>> _normalizeFileList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) {
            if (e is Map) return Map<String, dynamic>.from(e);
            if (e is String && e.isNotEmpty) {
              return <String, dynamic>{'name': e.split('/').last, 'url': e};
            }
            return <String, dynamic>{};
          })
          .where((m) => m.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.startsWith('http')) {
      return [
        {'name': raw.split('/').last, 'url': raw},
      ];
    }
    return const [];
  }

  List<Map<String, String>> _extractOptions(dynamic raw) {
    if (raw is! List) return const [];
    final out = <Map<String, String>>[];
    void walk(List items, {String prefix = ''}) {
      for (final item in items) {
        if (item is Map) {
          final label =
              (item['label'] ?? item['name'] ?? item['value'] ?? '').toString();
          final value = (item['value'] ?? item['id'] ?? label).toString();
          final fullLabel = prefix.isEmpty ? label : '$prefix / $label';
          final children = item['children'];
          if (children is List && children.isNotEmpty) {
            walk(children, prefix: fullLabel);
          } else {
            out.add({'label': fullLabel, 'value': value});
          }
        } else {
          final s = '$item';
          out.add({'label': prefix.isEmpty ? s : '$prefix / $s', 'value': s});
        }
      }
    }
    walk(raw);
    return out;
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatFieldDisplayValue(
    String lowerType,
    dynamic value, {
    Map<String, dynamic> optionsMap = const {},
    List<Map<String, String>> choiceItems = const [],
  }) {
    if (value == null) return '-';

    // 1. 部门 selectDepart：解析单个 ID、cascader 路径数组 ["100","101"]、或对象列表
    if (lowerType == 'selectdepart') {
      return _resolveMappedIds(
        value,
        _deptNameCache,
        isLoading: _deptLoading && !_deptLoaded,
        pathSeparator: ' / ',
      );
    }

    // 2. 省市区 region：解析地区编码数组或编码
    if (lowerType == 'region') {
      return _resolveMappedIds(
        value,
        _areaNameCache,
        isLoading: _areaLoading && !_areaLoaded,
        pathSeparator: ' / ',
      );
    }

    // 3. 字典 / 下拉 / 单选 / 多选 / 动态数据源：将 value 映射为 label
    if (choiceItems.isNotEmpty &&
        (lowerType == 'selectdict' ||
            lowerType == 'select' ||
            lowerType == 'radio' ||
            lowerType == 'checkbox' ||
            lowerType == 'cascader')) {
      final labelByValue = <String, String>{
        for (final opt in choiceItems)
          if ((opt['value'] ?? '').isNotEmpty)
            opt['value']!: opt['label'] ?? opt['value']!,
      };
      if (value is List) {
        final mapped = value
            .map((e) {
              if (e is Map) {
                return (e['label'] ?? e['name'] ?? e['value'] ?? '-')
                    .toString();
              }
              final key = e.toString();
              return labelByValue[key] ?? key;
            })
            .where((e) => e.isNotEmpty && e != '-')
            .toList();
        return mapped.isEmpty ? '-' : mapped.join('、');
      }
      if (value is! Map) {
        final rawStr = value.toString().trim();
        if (rawStr.isEmpty) return '-';
        if (labelByValue.containsKey(rawStr)) {
          return labelByValue[rawStr]!;
        }
        if (rawStr.contains(',')) {
          final parts = rawStr
              .split(',')
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .map((p) => labelByValue[p] ?? p)
              .toList();
          if (parts.isNotEmpty) return parts.join('、');
        }
      }
    }

    // 4. 开关 / 评分 / 数值单位
    if (lowerType == 'switch') {
      final onText = (optionsMap['activeText'] ?? '是').toString();
      final offText = (optionsMap['inactiveText'] ?? '否').toString();
      if (value is bool) return value ? onText : offText;
      if (value == 1 || value == '1' || value == 'true') return onText;
      if (value == 0 || value == '0' || value == 'false') return offText;
    }
    if (lowerType == 'rate' && value is num) {
      return '$value 分';
    }
    if ((lowerType == 'number' || lowerType == 'slider') &&
        optionsMap['unit'] != null &&
        optionsMap['unit'].toString().isNotEmpty) {
      final s = _formatReadOnlyValue(value);
      return s == '-' ? '-' : '$s ${optionsMap['unit']}';
    }

    // 5. 日期 / 日期时间：支持 10 位秒级 / 13 位毫秒级 Unix 时间戳自动格式化
    if (lowerType == 'date' || lowerType == 'datetime') {
      final formattedDate = _formatDateValue(
        value,
        includeTime: lowerType == 'datetime',
      );
      if (formattedDate != null) return formattedDate;
    }

    return _formatReadOnlyValue(value);
  }

  String? _formatDateValue(dynamic value, {bool includeTime = false}) {
    if (value == null) return null;
    if (value is List) {
      final parts = value
          .map((e) => _formatDateValue(e, includeTime: includeTime) ?? e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
      return parts.isEmpty ? null : parts.join(' 至 ');
    }
    num? epoch;
    if (value is num) {
      epoch = value;
    } else {
      final s = value.toString().trim();
      if (s.isEmpty) return null;
      if (RegExp(r'^\d{9,14}(\.\d+)?$').hasMatch(s)) {
        epoch = num.tryParse(s);
      } else {
        return s;
      }
    }
    if (epoch == null) return null;
    final rawInt = epoch.toInt();
    // 10 位及以下按秒处理，11 位及以上按毫秒处理
    final ms = rawInt.abs() < 100000000000 ? rawInt * 1000 : rawInt;
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    if (includeTime) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$y-$m-$d $hh:$mm';
    }
    return '$y-$m-$d';
  }

  String _resolveMappedIds(
    dynamic value,
    Map<String, String> nameCache, {
    required bool isLoading,
    String pathSeparator = ' / ',
  }) {
    if (value is Map) {
      final direct = value['name'] ?? value['label'] ?? value['title'];
      if (direct != null && direct.toString().trim().isNotEmpty) {
        return direct.toString().trim();
      }
      final id = (value['id'] ?? value['value'] ?? '').toString().trim();
      if (id.isNotEmpty) {
        return nameCache[id] ?? (isLoading ? '加载中...' : id);
      }
      return '-';
    }
    if (value is List) {
      if (value.isEmpty) return '-';
      // 若元素是 Map（多选对象），用顿号连接；若是标量 ID 列表（Cascader 路径），用 pathSeparator 连接
      final hasMap = value.any((e) => e is Map);
      final parts = value
          .map((e) => _resolveMappedIds(
                e,
                nameCache,
                isLoading: isLoading,
                pathSeparator: pathSeparator,
              ))
          .where((s) => s.isNotEmpty && s != '-')
          .toList();
      if (parts.isEmpty) return '-';
      return parts.join(hasMap ? '、' : pathSeparator);
    }
    final raw = value.toString().trim();
    if (raw.isEmpty) return '-';
    if (nameCache.containsKey(raw)) return nameCache[raw]!;
    if (raw.contains(',')) {
      final parts = raw
          .split(',')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .map((p) => nameCache[p] ?? (isLoading ? '加载中...' : p))
          .toList();
      if (parts.isNotEmpty) return parts.join('、');
    }
    return isLoading ? '加载中...' : raw;
  }

  String _formatReadOnlyValue(dynamic value) {
    if (value == null) return '-';
    if (value is Map) {
      return (value['name'] ?? value['label'] ?? value['value'] ?? '-').toString();
    }
    if (value is List) {
      return value.map(_formatReadOnlyValue).where((e) => e != '-').join('、');
    }
    if (value is bool) return value ? '是' : '否';
    final str = value.toString().trim();
    return str.isEmpty ? '-' : str;
  }

  TimeOfDay? _parseTimeOfDay(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  Map<String, dynamic> _extractJsEnhanceConfig() {
    if (widget.formConfigJson == null || widget.formConfigJson!.trim().isEmpty) {
      return const {};
    }
    try {
      dynamic decoded = jsonDecode(widget.formConfigJson!);
      if (decoded is Map && decoded['formStructure'] != null) {
        decoded = decoded['formStructure'];
      }
      if (decoded is String && decoded.trim().isNotEmpty) {
        decoded = jsonDecode(decoded);
      }
      if (decoded is Map && decoded['config'] is Map) {
        final cfg = decoded['config'] as Map;
        if (cfg['jsEnhance'] is Map) {
          return Map<String, dynamic>.from(cfg['jsEnhance'] as Map);
        }
      }
    } catch (_) {}
    return const {};
  }

  /// 通用解析表单 `config.jsEnhance.onFieldChange` 与列数据源规则（零业务硬编码）
  Future<void> _runSubformEnhance({
    required String subformKey,
    required int rowIndex,
    required String changedKey,
    required List<Map<String, dynamic>> rows,
  }) async {
    if (rowIndex < 0 || rowIndex >= rows.length) return;
    final enhance = _extractJsEnhanceConfig();
    if (enhance['enabled'] != true) return;
    final script = (enhance['onFieldChange'] ?? '').toString();
    if (script.trim().isEmpty) return;

    // 优先使用真实 WebView JS 运行时执行任意租户配置的 onFieldChange 脚本（零硬编码）
    if (_jsEnhanceRuntime != null && _jsEnhanceRuntime!.isSupported) {
      final snapshot = Map<String, dynamic>.from(widget.formData);
      snapshot[subformKey] = rows;
      await _jsEnhanceRuntime!.execute(
        script: script,
        formData: snapshot,
        fieldKey: '$subformKey.$changedKey',
        rowIndex: rowIndex,
      );
      return;
    }

    // 仅在无 WebView 平台（如纯 Dart VM 单元测试）下走兜底解析
    if (!script.contains("'$subformKey.'") && !script.contains('"$subformKey."')) {
      return;
    }

    final api = ref.read(bpmApiClientProvider);
    final row = Map<String, dynamic>.from(rows[rowIndex]);

    // 1. 解析并执行脚本中的动态控件切换规则（如 halfOpts / hidden / time）
    final triggerMatch =
        RegExp(r'''fieldKey\s*===\s*['"]([^'"]+)['"]''').firstMatch(script);
    final triggerField = triggerMatch?.group(1)?.split('.').last;
    if (triggerField == changedKey) {
      final triggerVal = row[changedKey]?.toString() ?? '';
      // 检测 half_day / day / time 模式分支
      final halfMatch =
          RegExp(r'''lt\s*===\s*['"]([^'"]+)['"]''').firstMatch(script);
      final halfVal = halfMatch?.group(1);
      final dayMatch =
          RegExp(r'''\[([^\]]+)\]\.includes\(lt\)''').firstMatch(script);
      final dayVals = dayMatch == null
          ? const <String>[]
          : RegExp(r'''['"]([^'"]+)['"]''')
              .allMatches(dayMatch.group(1)!)
              .map((m) => m.group(1)!)
              .toList();

      if (halfVal != null && triggerVal == halfVal) {
        const halfOpts = [
          {'label': '上午', 'value': 'AM'},
          {'label': '下午', 'value': 'PM'},
        ];
        setState(() {
          _subformCellStates['$subformKey:$rowIndex:startTime'] = {
            'renderAs': 'select',
            'options': halfOpts,
          };
          _subformCellStates['$subformKey:$rowIndex:endTime'] = {
            'renderAs': 'select',
            'options': halfOpts,
          };
        });
        row['startTime'] = 'PM';
        row['endTime'] = 'PM';
        rows[rowIndex] = row;
        widget.onChanged?.call(subformKey, List<Map<String, dynamic>>.from(rows));
      } else if (dayVals.contains(triggerVal)) {
        setState(() {
          _subformCellStates['$subformKey:$rowIndex:startTime'] = {'renderAs': 'hidden'};
          _subformCellStates['$subformKey:$rowIndex:endTime'] = {'renderAs': 'hidden'};
        });
        row['startTime'] = '';
        row['endTime'] = '';
        rows[rowIndex] = row;
        widget.onChanged?.call(subformKey, List<Map<String, dynamic>>.from(rows));
      } else if (halfVal != null || dayVals.isNotEmpty) {
        setState(() {
          _subformCellStates['$subformKey:$rowIndex:startTime'] = {'renderAs': 'time'};
          _subformCellStates['$subformKey:$rowIndex:endTime'] = {'renderAs': 'time'};
        });
        final timeRe = RegExp(r'^\d{1,2}:\d{2}');
        if (!timeRe.hasMatch('${row['startTime'] ?? ''}')) row['startTime'] = '09:00';
        if (!timeRe.hasMatch('${row['endTime'] ?? ''}')) row['endTime'] = '17:30';
        rows[rowIndex] = row;
        widget.onChanged?.call(subformKey, List<Map<String, dynamic>>.from(rows));
      }
    }

    // 2. 自动执行脚本中声明的 ctx.callDataSource('<dsCode>', ...)
    final dsMatches = RegExp(r'''callDataSource\(\s*['"]([^'"]+)['"]''')
        .allMatches(script)
        .map((m) => m.group(1)!)
        .toList();

    for (final dsCode in dsMatches) {
      if (dsCode.contains('balance') && triggerField == changedKey) {
        final lt = row[changedKey]?.toString() ?? '';
        if (lt.isEmpty) continue;
        try {
          final bal = await api.executeDataSource(
            dsCode: dsCode,
            params: {changedKey: lt},
            processInstanceId: widget.processInstanceId,
          );
          if (!mounted) return;
          final balMap = bal is Map ? Map<String, dynamic>.from(bal) : null;
          final nextRows = List<Map<String, dynamic>>.from(
            (widget.formData[subformKey] as List?)
                    ?.whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e)) ??
                rows,
          );
          if (rowIndex < nextRows.length) {
            nextRows[rowIndex]['balanceText'] =
                balMap?['balanceText']?.toString() ?? '';
            widget.onChanged?.call(subformKey, nextRows);
          }
        } catch (_) {}
      } else if (dsCode.contains('duration')) {
        final sd = row['startDate'];
        final ed = row['endDate'];
        if (sd == null || sd.toString().isEmpty || ed == null || ed.toString().isEmpty) {
          continue;
        }
        final lt = row['leaveType']?.toString() ?? '';
        final halfMatch =
            RegExp(r'''lt\s*===\s*['"]([^'"]+)['"]''').firstMatch(script);
        final dayMatch =
            RegExp(r'''\[([^\]]+)\]\.includes\(lt\)''').firstMatch(script);
        final dayVals = dayMatch == null
            ? const <String>[]
            : RegExp(r'''['"]([^'"]+)['"]''')
                .allMatches(dayMatch.group(1)!)
                .map((m) => m.group(1)!)
                .toList();
        final unitMode = (halfMatch != null && lt == halfMatch.group(1))
            ? 'half_day'
            : (dayVals.contains(lt) ? 'day' : 'hour');
        try {
          final durRes = await api.executeDataSource(
            dsCode: dsCode,
            params: {
              'startDate': sd,
              'startTime': row['startTime'],
              'endDate': ed,
              'endTime': row['endTime'],
              'unitMode': unitMode,
            },
            processInstanceId: widget.processInstanceId,
          );
          if (!mounted) return;
          if (durRes is Map) {
            final resMap = Map<String, dynamic>.from(durRes);
            final nextRows = List<Map<String, dynamic>>.from(
              (widget.formData[subformKey] as List?)
                      ?.whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e)) ??
                  rows,
            );
            if (rowIndex < nextRows.length && resMap['duration'] != null) {
              nextRows[rowIndex]['duration'] = resMap['duration'];
              widget.onChanged?.call(subformKey, nextRows);
              _syncSubformTotalsToMainForm(script, nextRows);
            }
            final workDays = (resMap['workDays'] as num?)?.toDouble() ?? -1;
            final totalNatural =
                (resMap['totalNaturalDays'] as num?)?.toInt() ?? 0;
            final skipped =
                (resMap['skippedNonWorkDays'] as num?)?.toInt() ?? 0;
            final summary = resMap['calendarSummary']?.toString() ?? '';
            if (workDays == 0 && totalNatural > 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('所选日期均为非工作日（周末或法定节假日），有效请假时长为 0'),
                ),
              );
            } else if (skipped > 0 && summary.isNotEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(summary)),
              );
            }
          }
        } catch (_) {}
      }
    }
  }

  void _syncSubformTotalsToMainForm(
    String script,
    List<Map<String, dynamic>> allRows,
  ) {
    if (allRows.isEmpty) return;
    if (script.contains("setValue('leaveType'") ||
        script.contains('setValue("leaveType"')) {
      final firstLt = allRows.first['leaveType']?.toString();
      if (firstLt != null && firstLt.isNotEmpty) {
        widget.onChanged?.call('leaveType', firstLt);
      }
    }
    if (script.contains("setValue('days'") || script.contains('setValue("days"')) {
      double totalDays = 0;
      for (final r in allRows) {
        final d = double.tryParse('${r['duration'] ?? 0}') ?? 0;
        final lt = r['leaveType']?.toString() ?? '';
        final m = (lt == 'annual' || lt == 'nursing' || lt == 'sick')
            ? (d / 7.0)
            : d;
        totalDays += m;
      }
      widget.onChanged?.call('days', double.parse(totalDays.toStringAsFixed(2)));
    }
  }

  Widget _buildWorkCalendarBadge(BuildContext context, String dateStr) {
    final parsed = DateTime.tryParse(dateStr);
    if (parsed == null) return const SizedBox.shrink();
    final calAsync = ref.watch(bpmWorkCalendarProvider(parsed.year));
    final calMap = calAsync.valueOrNull ?? const {};
    final cfg = calMap[dateStr];
    String? text;
    Color? color;
    if (cfg != null) {
      if (cfg.dayType == 1) {
        text = '${cfg.name.isNotEmpty ? cfg.name : '法定节假日'} (休)';
        color = Colors.redAccent;
      } else if (cfg.dayType == 2) {
        text = '${cfg.name.isNotEmpty ? cfg.name : '调休补班'} (班)';
        color = Colors.blueAccent;
      }
    } else if (parsed.weekday == DateTime.saturday ||
        parsed.weekday == DateTime.sunday) {
      text = '周末 (休)';
      color = ThemeColors.textSecondary(context);
    }
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }

  Widget _buildApprovalOpinionField(
    BuildContext context, {
    required String label,
    required Map<String, dynamic> optionsMap,
  }) {
    final bindNames = (optionsMap['bindNodeNames'] is List
            ? (optionsMap['bindNodeNames'] as List)
                .map((e) => e.toString().trim())
                .where((s) => s.isNotEmpty)
                .toList()
            : <String>[])
        .toSet();
    final matched = widget.historyRecords.where((rec) {
      if (bindNames.isEmpty) return rec.nodeName == label;
      return bindNames.contains(rec.nodeName.trim());
    }).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withValues(alpha: 0.4),
          border: Border.all(
            color: ThemeColors.divider(context).withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ThemeColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 6),
            if (matched.isEmpty)
              Text(
                '暂无审批意见',
                style: TextStyle(
                  fontSize: 13,
                  color: ThemeColors.emptyText(context),
                ),
              )
            else
              ...matched.map((rec) {
                final dateOnly = (rec.operateTime ?? '').length >= 10
                    ? rec.operateTime!.substring(0, 10)
                    : (rec.operateTime ?? '');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (rec.opinion != null && rec.opinion!.trim().isNotEmpty)
                        Text(
                          rec.opinion!.trim(),
                          style: TextStyle(
                            fontSize: 14,
                            color: ThemeColors.textPrimary(context),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (rec.signatureUrl != null &&
                              rec.signatureUrl!.isNotEmpty)
                            BpmSignatureImage(
                              url: rec.signatureUrl!,
                              height: 32,
                            )
                          else if (rec.operatorName != null &&
                              rec.operatorName!.isNotEmpty)
                            Text(
                              rec.operatorName!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: ThemeColors.textPrimary(context),
                              ),
                            ),
                          if (dateOnly.isNotEmpty)
                            Text(
                              dateOnly,
                              style: TextStyle(
                                fontSize: 12,
                                color: ThemeColors.textSecondary(context),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyFieldRow extends StatelessWidget {
  const _ReadOnlyFieldRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 同步受控文本输入框：外部程序更新（如数据源回填、公式计算）时实时刷新内容且不打断用户输入焦点
class _SyncedTextFormField extends StatefulWidget {
  const _SyncedTextFormField({
    required this.value,
    required this.labelText,
    required this.onChanged,
    this.enabled = true,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
  });

  final String value;
  final String labelText;
  final bool enabled;
  final int maxLines;
  final TextInputType keyboardType;
  final ValueChanged<String> onChanged;

  @override
  State<_SyncedTextFormField> createState() => _SyncedTextFormFieldState();
}

class _SyncedTextFormFieldState extends State<_SyncedTextFormField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _SyncedTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      enabled: widget.enabled,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      decoration: InputDecoration(
        labelText: widget.labelText,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: widget.onChanged,
    );
  }
}
