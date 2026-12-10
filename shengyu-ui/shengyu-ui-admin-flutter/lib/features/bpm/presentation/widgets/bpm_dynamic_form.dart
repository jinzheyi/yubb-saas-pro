import 'dart:convert';

import 'package:flutter/material.dart';

/// Flutter dynamic form renderer compatible with `erFormEditor` JSON schema.
///
/// Supports both editable mode (for process launch) and read-only mode
/// (for approval detail inspection).
class BpmDynamicForm extends StatelessWidget {
  const BpmDynamicForm({
    super.key,
    required this.formConfigJson,
    required this.formData,
    this.readOnly = false,
    this.onChanged,
  });

  final String? formConfigJson;
  final Map<String, dynamic> formData;
  final bool readOnly;
  final void Function(String key, dynamic value)? onChanged;

  List<Map<String, dynamic>> _extractFields() {
    if (formConfigJson == null || formConfigJson!.trim().isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(formConfigJson!);
      final result = <Map<String, dynamic>>[];
      void walk(dynamic node) {
        if (node is List) {
          for (final item in node) {
            walk(item);
          }
          return;
        }
        if (node is! Map) return;
        final map = Map<String, dynamic>.from(node);
        final type = (map['type'] ?? '').toString().toLowerCase();
        // Container/layout nodes
        if (map['columns'] is List) {
          walk(map['columns']);
          return;
        }
        if (map['rows'] is List) {
          walk(map['rows']);
          return;
        }
        if (map['list'] is List && (type.isEmpty || type == 'grid' || type == 'tabs' || type == 'collapse')) {
          walk(map['list']);
          return;
        }
        if (map['fields'] is List && type.isEmpty) {
          walk(map['fields']);
          return;
        }
        if (map['key'] != null || map['model'] != null || map['id'] != null || type == 'divider') {
          result.add(map);
        }
      }

      walk(decoded);
      return result;
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = _extractFields();
    if (fields.isEmpty) {
      if (formData.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('暂无表单数据', style: TextStyle(color: Colors.grey)),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: formData.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    entry.key,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${entry.value ?? '-'}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: fields.map((field) => _buildField(context, field)).toList(),
    );
  }

  Widget _buildField(BuildContext context, Map<String, dynamic> field) {
    final type = (field['type'] ?? 'input').toString().toLowerCase();
    if (type == 'divider') {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Divider(height: 1),
      );
    }

    final key = (field['key'] ?? field['model'] ?? field['id'] ?? '').toString();
    final label = (field['label'] ?? field['name'] ?? key).toString();
    final optionsMap = field['options'] is Map
        ? Map<String, dynamic>.from(field['options'] as Map)
        : const <String, dynamic>{};
    final requiredField = optionsMap['required'] == true || field['required'] == true;
    final placeholder = (optionsMap['placeholder'] ?? '请输入$label').toString();
    final rawValue = formData[key] ?? optionsMap['defaultValue'];

    if (readOnly) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 108,
              child: Text(
                label,
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ),
            Expanded(
              child: Text(
                _formatReadOnlyValue(rawValue),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
    }

    final labelText = requiredField ? '$label *' : label;
    final choiceItems = _extractOptions(optionsMap['options'] ?? field['data']);

    switch (type) {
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
            onChanged: (v) => onChanged?.call(key, v),
          ),
        );

      case 'number':
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: TextFormField(
            initialValue: rawValue?.toString() ?? '',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: labelText,
              hintText: placeholder,
              border: const OutlineInputBorder(),
            ),
            validator: requiredField
                ? (v) => (v == null || v.trim().isEmpty) ? '请填写$label' : null
                : null,
            onChanged: (v) => onChanged?.call(key, num.tryParse(v) ?? v),
          ),
        );

      case 'switch':
        final checked = rawValue == true || rawValue == 1 || rawValue == 'true';
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(labelText),
            value: checked,
            onChanged: (v) => onChanged?.call(key, v),
          ),
        );

      case 'select':
      case 'radio':
        final currentVal = rawValue?.toString();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: DropdownButtonFormField<String>(
            initialValue: choiceItems.any((e) => e['value'] == currentVal) ? currentVal : null,
            decoration: InputDecoration(
              labelText: labelText,
              border: const OutlineInputBorder(),
            ),
            items: choiceItems
                .map(
                  (opt) => DropdownMenuItem<String>(
                    value: opt['value'],
                    child: Text(opt['label'] ?? ''),
                  ),
                )
                .toList(),
            validator: requiredField
                ? (v) => (v == null || v.isEmpty) ? '请选择$label' : null
                : null,
            onChanged: (v) => onChanged?.call(key, v),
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
              Text(labelText, style: const TextStyle(fontSize: 13, color: Colors.black87)),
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
                      onChanged?.call(key, next.toList());
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );

      case 'date':
      case 'time':
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: InkWell(
            onTap: () async {
              if (type == 'time') {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.now(),
                );
                if (picked != null && context.mounted) {
                  final formatted =
                      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  onChanged?.call(key, formatted);
                }
              } else {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  final formatted =
                      '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                  onChanged?.call(key, formatted);
                }
              }
            },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: labelText,
                border: const OutlineInputBorder(),
                suffixIcon: Icon(type == 'time' ? Icons.access_time : Icons.calendar_today, size: 18),
              ),
              child: Text(
                rawValue?.toString().isNotEmpty == true ? rawValue.toString() : '请选择$label',
                style: TextStyle(
                  color: rawValue?.toString().isNotEmpty == true ? Colors.black87 : Colors.grey,
                ),
              ),
            ),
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
            onChanged: (v) => onChanged?.call(key, v),
          ),
        );
    }
  }

  List<Map<String, String>> _extractOptions(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((item) {
      if (item is Map) {
        final label = (item['label'] ?? item['name'] ?? item['value'] ?? '').toString();
        final value = (item['value'] ?? item['id'] ?? label).toString();
        return {'label': label, 'value': value};
      }
      return {'label': '$item', 'value': '$item'};
    }).toList();
  }

  String _formatReadOnlyValue(dynamic value) {
    if (value == null) return '-';
    if (value is List) return value.join('、');
    if (value is bool) return value ? '是' : '否';
    final str = value.toString().trim();
    return str.isEmpty ? '-' : str;
  }
}
