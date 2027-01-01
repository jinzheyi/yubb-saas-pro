import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/file_preview_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_signature_pad_dialog.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_hybrid_form_renderer.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

class BpmTimeline extends StatelessWidget {
  const BpmTimeline({
    super.key,
    required this.records,
  });

  final List<BpmHistoryRecord> records;

  /// 优先消费后端 shengyu-core ApprovalActionType 透出的语义色板 typeTone，零硬编码多端同步
  Color _dotColor(BpmHistoryRecord item) {
    final tone = item.typeTone;
    if (tone != null && tone.isNotEmpty) {
      return switch (tone) {
        'success' => ImBrandColors.success,
        'danger' => ImBrandColors.danger,
        'warning' => ImBrandColors.warning,
        'info' => const Color(0xFF0EA5E9),
        'primary' => ImBrandColors.primary,
        _ => ImBrandColors.primary,
      };
    }
    // 离线/旧数据极简兜底
    return switch (item.type) {
      1 || 3 || 509 => ImBrandColors.success,
      4 || 16 || 504 => ImBrandColors.danger,
      2 || 500 || 501 => const Color(0xFF0EA5E9),
      -1 => ImBrandColors.primary,
      _ => ImBrandColors.warning,
    };
  }

  List<Map<String, dynamic>> _parseSubFormSnapshots(String snapshotJson) {
    try {
      final decoded = jsonDecode(snapshotJson);
      if (decoded is Map) {
        if (decoded['subForms'] is List) {
          return (decoded['subForms'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (decoded['formStructure'] != null || decoded['formData'] != null) {
          return [Map<String, dynamic>.from(decoded)];
        }
      }
    } catch (_) {}
    return const [];
  }

  void _showSubFormSnapshot(BuildContext context, String snapshotJson) {
    final subForms = _parseSubFormSnapshots(snapshotJson);
    Map<String, dynamic>? fallbackMap;
    if (subForms.isEmpty) {
      try {
        final decoded = jsonDecode(snapshotJson);
        if (decoded is Map) {
          fallbackMap = decoded.map((k, v) => MapEntry(k.toString(), v));
        }
      } catch (_) {}
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '节点补充信息',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ThemeColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 0.5,
                thickness: 0.5,
                color: ThemeColors.divider(ctx).withValues(alpha: 0.7),
              ),
              Flexible(
                child: subForms.isNotEmpty
                    ? ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: subForms.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final snap = subForms[i];
                          final name =
                              (snap['templateName'] ?? '补充表单 ${i + 1}')
                                  .toString();
                          final structure = snap['formStructure'];
                          final formData = snap['formData'] is Map
                              ? Map<String, dynamic>.from(
                                  snap['formData'] as Map)
                              : <String, dynamic>{};
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ThemeColors.surfaceDim(ctx),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: ThemeColors.divider(ctx)
                                    .withValues(alpha: 0.6),
                                width: 0.5,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: ThemeColors.textPrimary(ctx),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (structure != null)
                                  BpmHybridFormRenderer(
                                    formConfigJson: structure is String
                                        ? structure
                                        : jsonEncode(structure),
                                    formData: formData,
                                    readOnly: true,
                                  )
                                else
                                  Text(
                                    jsonEncode(formData),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: ThemeColors.textSecondary(ctx),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      )
                    : (fallbackMap == null || fallbackMap.isEmpty)
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              snapshotJson,
                              style: TextStyle(
                                fontSize: 14,
                                color: ThemeColors.textPrimary(ctx),
                                height: 1.5,
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            itemCount: fallbackMap.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 0.5,
                              thickness: 0.5,
                              color: ThemeColors.divider(ctx)
                                  .withValues(alpha: 0.6),
                            ),
                            itemBuilder: (_, i) {
                              final entry = fallbackMap!.entries.elementAt(i);
                          final val = entry.value == null
                              ? '-'
                              : (entry.value is Map || entry.value is List)
                                  ? jsonEncode(entry.value)
                                  : entry.value.toString();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 100,
                                  child: Text(
                                    entry.key,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: ThemeColors.textSecondary(ctx),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    val,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: ThemeColors.textPrimary(ctx),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            '暂无审批记录',
            style: TextStyle(
              fontSize: 13,
              color: ThemeColors.emptyText(context),
            ),
          ),
        ),
      );
    }

    return Column(
      children: List.generate(records.length, (index) {
        final item = records[index];
        final isLast = index == records.length - 1;
        final color = _dotColor(item);

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Column(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.only(top: 5),
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 1.5,
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          color: ThemeColors.divider(context),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.nodeName,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: ThemeColors.textPrimary(context),
                              ),
                            ),
                          ),
                          if (item.actionName != null &&
                              item.actionName!.isNotEmpty)
                            ImStatusBadge(
                              label: item.actionName!,
                              color: color,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (item.operatorName != null &&
                              item.operatorName!.isNotEmpty) ...[
                            AppAvatar(
                              name: item.operatorName!,
                              avatarUrl: item.operatorAvatar,
                              seed: item.operatorName,
                              size: 20,
                              borderRadius: 10,
                              fontSize: 10,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              [
                                if (item.operatorName != null &&
                                    item.operatorName!.isNotEmpty)
                                  item.operatorName!,
                                if (item.operatorDeptName != null &&
                                    item.operatorDeptName!.isNotEmpty)
                                  item.operatorDeptName!,
                                if (item.operateTime != null &&
                                    item.operateTime!.isNotEmpty)
                                  item.operateTime!,
                              ].join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                color: ThemeColors.emptyText(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (item.signatureUrl != null &&
                          item.signatureUrl!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '签章：',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ThemeColors.textSecondary(context),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: BpmSignatureImage(
                                  url: item.signatureUrl!,
                                  height: 32,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (item.receivers.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            '接收人：${item.receivers.join('、')}',
                            style: TextStyle(
                              fontSize: 12,
                              color: ThemeColors.textSecondary(context),
                            ),
                          ),
                        ),
                      if (item.ccUsers.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '抄送给：${item.ccUsers.join('、')}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: ThemeColors.textSecondary(context),
                            ),
                          ),
                        ),
                      if (item.opinion != null &&
                          item.opinion!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: ThemeColors.surfaceDim(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.opinion!,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: ThemeColors.textPrimary(context),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                      if (item.fileArgs.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: item.fileArgs.map((f) {
                              final name =
                                  (f['fileName'] ?? f['name'] ?? '附件')
                                      .toString();
                              final url = (f['url'] ?? '').toString();
                              return InkWell(
                                onTap: url.isEmpty
                                    ? null
                                    : () => context.push(
                                          RoutePaths.filePreview,
                                          extra: FilePreviewRouteArgs(
                                            fileId: (f['id'] ?? f['fileId'] ?? '').toString(),
                                            fileName: name,
                                            mimeType: (f['mimeType'] ?? f['type'] ?? '').toString(),
                                            fileSize: (f['size'] as num?)?.toInt() ?? 0,
                                            fileUrl: url,
                                          ),
                                        ),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ImBrandColors.primary
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.attach_file_rounded,
                                        size: 13,
                                        color: ImBrandColors.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: ImBrandColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      if (item.subFormSnapshot != null &&
                          item.subFormSnapshot!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: GestureDetector(
                            onTap: () => _showSubFormSnapshot(
                              context,
                              item.subFormSnapshot!,
                            ),
                            child: const Text(
                              '查看补充表单 ›',
                              style: TextStyle(
                                fontSize: 13,
                                color: ImBrandColors.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
