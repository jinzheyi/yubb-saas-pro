import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_launch_route_engine.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_action_bar.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_hybrid_form_renderer.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_org_picker_helper.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_signature_pad_dialog.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_timeline.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';

/// 审批详情总枢纽（100% 对齐 Web 端 `approvalDetailItem.vue` 全动作与数据能力）
class BpmDetailPage extends ConsumerStatefulWidget {
  const BpmDetailPage({
    super.key,
    required this.instanceId,
    this.taskId,
    this.embedded = false,
    this.onActionCompleted,
  });

  final String instanceId;
  final String? taskId;
  final bool embedded;
  final VoidCallback? onActionCompleted;

  @override
  ConsumerState<BpmDetailPage> createState() => _BpmDetailPageState();
}

class _BpmDetailPageState extends ConsumerState<BpmDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Map<String, dynamic> _editableFormData = <String, dynamic>{};
  final BpmHybridFormController _mainFormController = BpmHybridFormController();
  final Map<String, BpmHybridFormController> _subFormControllers =
      <String, BpmHybridFormController>{};
  final Map<String, String> _subFormSchemas = <String, String>{};
  final Map<String, Map<String, dynamic>> _subFormDataMap =
      <String, Map<String, dynamic>>{};
  bool _hydrated = false;
  bool _busy = false;
  String? _aiSuggestedComment;

  BpmDetailArgs get _args =>
      (instanceId: widget.instanceId, taskId: widget.taskId);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _hydrateOnce(BpmApprovalDetail detail) {
    if (_hydrated) return;
    _hydrated = true;
    _editableFormData
      ..clear()
      ..addAll(detail.formData);
    if (detail.canApprove && detail.subFormMounts.isNotEmpty) {
      _loadSubFormSchemas(detail.subFormMounts);
    }
  }

  Future<void> _loadSubFormSchemas(List<BpmSubFormMount> mounts) async {
    final api = ref.read(bpmApiClientProvider);
    for (final mount in mounts) {
      if (mount.formTemplateId.isEmpty ||
          _subFormSchemas.containsKey(mount.id)) {
        continue;
      }
      try {
        final schema = await api.fetchFormTemplateSchema(mount.formTemplateId);
        if (schema != null && schema.isNotEmpty && mounted) {
          setState(() {
            _subFormSchemas[mount.id] = schema;
            _subFormDataMap.putIfAbsent(mount.id, () => <String, dynamic>{});
          });
        }
      } catch (_) {}
    }
  }

  void _refreshAfterMutation({bool popOnMobile = false}) {
    _hydrated = false;
    ref.invalidate(bpmApprovalDetailProvider(_args));
    ref.invalidate(bpmPendingCountProvider);
    unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
    ref.read(badgeServiceProvider.notifier).forceRefresh();
    unawaited(
      ref.read(badgeServiceProvider.notifier).initBadgeData(ref.read(dioProvider)),
    );
    widget.onActionCompleted?.call();
    if (popOnMobile && !widget.embedded && mounted) {
      context.pop(true);
    }
  }

  Future<String?> _promptOpinion({
    required String title,
    String? initialValue,
    bool required = false,
    String hint = '请输入审批意见',
  }) async {
    final ctrl = TextEditingController(text: initialValue ?? '');
    try {
      return await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: hint,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final text = ctrl.text.trim();
                if (required && text.isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('请填写原因或意见')),
                  );
                  return;
                }
                Navigator.of(ctx).pop(text);
              },
              child: const Text('确定'),
            ),
          ],
        ),
      );
    } finally {
      // 等待对话框关闭动画完全结束后再释放控制器，防止触发 '_dependents.isEmpty' 断言崩溃
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 350), ctrl.dispose),
      );
    }
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted && !imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static const _quickAgreeTags = <String>[
    '同意',
    '已核实',
    '准予通过',
    '请按规范执行',
  ];

  /// 1:1 对齐 Web `consentOrRefuseDialog.vue`：支持快捷意见标签、附件上传、电子签章、驳回节点与重审方式选择
  Future<
      ({
        String content,
        List<Map<String, dynamic>> fileArgs,
        String? nodeKey,
        int? customRejectStart,
        String? signatureUrl,
      })?> _promptApprovalDialog({
    required String title,
    required String mode, // 'agree' | 'refuse' | 'reject'
    String? initialValue,
    bool requiredOpinion = false,
    String hint = '请输入审批意见',
    List<BpmRollbackNode> rollbackNodes = const [],
    bool showNodeSelect = false,
    bool showRejectStartSelect = false,
    int? initialRejectStart,
    String signatureMode = 'none',
    bool autoUseDefaultSignature = false,
  }) async {
    final ctrl = TextEditingController(text: initialValue ?? '');
    try {
      final uploadedFiles = <Map<String, dynamic>>[];
      String? selectedNodeKey =
          rollbackNodes.isNotEmpty ? rollbackNodes.first.nodeKey : null;
      int selectedRejectStart = initialRejectStart ?? 1;
      bool uploading = false;
      final enableSignature =
          (mode == 'agree' || mode == 'refuse') && signatureMode != 'none';
      String? signatureUrl;
      if (enableSignature && (autoUseDefaultSignature || signatureMode == 'required')) {
        try {
          final defSig = await ref.read(bpmApiClientProvider).fetchDefaultSignature();
          final url = defSig?['imageUrl']?.toString().trim();
          if (url != null && url.isNotEmpty) {
            signatureUrl = url;
          }
        } catch (_) {}
      }
      if (!mounted) return null;

      return await showDialog<
          ({
            String content,
            List<Map<String, dynamic>> fileArgs,
            String? nodeKey,
            int? customRejectStart,
            String? signatureUrl,
          })>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showRejectStartSelect) ...[
                    DropdownButtonFormField<int>(
                      initialValue: selectedRejectStart,
                      decoration: const InputDecoration(
                        labelText: '驳回后重新审批方式',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('继续往下执行')),
                        DropdownMenuItem(value: 2, child: Text('回到上一节点')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => selectedRejectStart = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (showNodeSelect && rollbackNodes.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      initialValue: selectedNodeKey,
                      decoration: const InputDecoration(
                        labelText: '驳回节点',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: rollbackNodes
                          .map(
                            (n) => DropdownMenuItem(
                              value: n.nodeKey,
                              child: Text(n.nodeName),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setDialogState(() => selectedNodeKey = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: ctrl,
                    maxLines: 3,
                    maxLength: 200,
                    decoration: InputDecoration(
                      labelText: requiredOpinion ? '审批意见 *' : '审批意见',
                      hintText: hint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (mode == 'agree') ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _quickAgreeTags
                          .map(
                            (tag) => ActionChip(
                              label: Text(tag, style: const TextStyle(fontSize: 12)),
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                final cur = ctrl.text;
                                final next = cur.isEmpty ? tag : '$cur $tag';
                                ctrl.text = next.length > 200
                                    ? next.substring(0, 200)
                                    : next;
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: uploading
                            ? null
                            : () async {
                                final picked =
                                    await FilePicker.platform.pickFiles();
                                if (picked == null || picked.files.isEmpty) {
                                  return;
                                }
                                final f = picked.files.first;
                                final bytes = f.bytes ??
                                    (f.path != null
                                        ? await File(f.path!).readAsBytes()
                                        : null);
                                if (bytes == null || !ctx.mounted) return;
                                setDialogState(() => uploading = true);
                                try {
                                  final url = await ref
                                      .read(bpmApiClientProvider)
                                      .uploadFileBytes(
                                        bytes: bytes,
                                        fileName: f.name,
                                      );
                                  if (!ctx.mounted) return;
                                  setDialogState(() {
                                    uploadedFiles.add({
                                      'fileName': f.name,
                                      'url': url,
                                      'fileSize': f.size / 1024.0,
                                    });
                                  });
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('附件上传失败：$e')),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setDialogState(() => uploading = false);
                                  }
                                }
                              },
                        icon: uploading
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.attach_file_rounded, size: 16),
                        label: const Text('上传附件'),
                      ),
                    ],
                  ),
                  if (uploadedFiles.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: uploadedFiles
                          .asMap()
                          .entries
                          .map(
                            (e) => Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                (e.value['fileName'] ?? '附件').toString(),
                                style: const TextStyle(fontSize: 12),
                              ),
                              onDeleted: () => setDialogState(
                                () => uploadedFiles.removeAt(e.key),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (enableSignature) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          signatureMode == 'required'
                              ? '电子签章 *'
                              : '电子签章（可选）',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: uploading
                              ? null
                              : () async {
                                  final pngBytes =
                                      await BpmSignaturePadDialog.show(ctx);
                                  if (pngBytes == null || !ctx.mounted) return;
                                  setDialogState(() => uploading = true);
                                  try {
                                    final url = await ref
                                        .read(bpmApiClientProvider)
                                        .uploadFileBytes(
                                          bytes: pngBytes,
                                          fileName:
                                              'sig_${DateTime.now().millisecondsSinceEpoch}.png',
                                        );
                                    if (url.isNotEmpty) {
                                      await ref
                                          .read(bpmApiClientProvider)
                                          .saveUserSignature(
                                            name: '手写签名',
                                            imageUrl: url,
                                            isDefault: true,
                                          );
                                      if (ctx.mounted) {
                                        setDialogState(() => signatureUrl = url);
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text('签章上传失败：$e')),
                                      );
                                    }
                                  } finally {
                                    if (ctx.mounted) {
                                      setDialogState(() => uploading = false);
                                    }
                                  }
                                },
                          icon: const Icon(Icons.draw_outlined, size: 16),
                          label: Text(
                            signatureUrl == null ? '手写签章' : '重新签章',
                          ),
                        ),
                      ],
                    ),
                    if (signatureUrl != null && signatureUrl!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: BpmSignatureImage(
                          url: signatureUrl!,
                          height: 44,
                        ),
                      )
                    else if (signatureMode == 'required')
                      const Text(
                        '当前节点要求必须提供电子签章',
                        style: TextStyle(fontSize: 12, color: Colors.redAccent),
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: uploading
                  ? null
                  : () {
                      final text = ctrl.text.trim();
                      if (requiredOpinion && text.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('请填写审批意见')),
                        );
                        return;
                      }
                      if (signatureMode == 'required' &&
                          (signatureUrl == null || signatureUrl!.isEmpty)) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('请先完成电子签章')),
                        );
                        return;
                      }
                      Navigator.of(ctx).pop((
                        content: text,
                        fileArgs: uploadedFiles,
                        nodeKey: selectedNodeKey,
                        customRejectStart:
                            showRejectStartSelect ? selectedRejectStart : null,
                        signatureUrl: signatureUrl,
                      ));
                    },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
    } finally {
      // 等待对话框关闭动画完全结束后再释放控制器，防止触发 '_dependents.isEmpty' 断言崩溃
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 350), ctrl.dispose),
      );
    }
  }

  // ==================== 审批动作全集 ====================

  Future<void> _handleSaveDraft(BpmApprovalDetail detail) async {
    if (_busy) return;
    final processId = detail.processId;
    if (processId == null || processId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('缺少流程定义ID，无法保存草稿')),
      );
      return;
    }
    final exported = await _mainFormController.exportData();
    if (!mounted) return;
    if (exported.isNotEmpty) {
      _editableFormData.addAll(exported);
    }
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).launchProcess(
            processId: processId,
            instanceId: detail.instanceId,
            processName: detail.processName,
            title: detail.title,
            urgent: detail.urgent,
            saveAsDraft: true,
            formData: _editableFormData,
            originalProcessFormJson: detail.rawFormContent,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已保存到草稿箱')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<void> _handleConsent(BpmApprovalDetail detail,
      {bool resubmit = false}) async {
    if (_busy) return;
    final taskId = detail.taskId;
    // 草稿实例（instanceState == -1）在引擎状态机中不允许通过 /bpm/consent 推进，
    // 必须统一走 /bpm/launch（传 instanceId，后端自动替换旧草稿）。
    final isDraftLaunch =
        detail.isDraft || (resubmit && (taskId == null || taskId.isEmpty));
    if (!isDraftLaunch && (taskId == null || taskId.isEmpty)) return;

    final formEditable =
        detail.canApprove || detail.allowReSubmit || detail.isDraft;
    if (formEditable) {
      final mainRes = await _mainFormController.validateAndExport();
      if (!mounted) return;
      if (!mainRes.valid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mainRes.message ?? '请检查并完善必填表单项')),
        );
        return;
      }
      if (mainRes.formData.isNotEmpty) {
        _editableFormData.addAll(mainRes.formData);
      }
    }

    if (isDraftLaunch) {
      final processId = detail.processId;
      if (processId == null || processId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('缺少流程定义ID，无法发起草稿')),
        );
        return;
      }
      await _runBusy(() async {
        await ref.read(bpmApiClientProvider).launchProcess(
              processId: processId,
              instanceId: detail.instanceId,
              processName: detail.processName,
              title: detail.title,
              urgent: detail.urgent,
              saveAsDraft: false,
              formData: _editableFormData,
              originalProcessFormJson: detail.rawFormContent,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('已提交审批')),
          );
        }
        _refreshAfterMutation(popOnMobile: true);
      });
      return;
    }

    // 校验节点必填子表单
    if (!resubmit) {
      for (final mount in detail.subFormMounts) {
        final subCtrl = _subFormControllers[mount.id];
        if (subCtrl != null && mount.requiredOnAgree) {
          final res = await subCtrl.validateAndExport();
          if (!mounted) return;
          if (!res.valid) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(res.message ?? '请先填写必填子表单「${mount.name}」')),
            );
            return;
          }
          if (res.formData.isNotEmpty) {
            _subFormDataMap[mount.id] = res.formData;
          }
        } else if (subCtrl != null && subCtrl.isWebViewActive) {
          final exported = await subCtrl.exportData();
          if (!mounted) return;
          if (exported.isNotEmpty) {
            _subFormDataMap[mount.id] = exported;
          }
        }
        if (mount.requiredOnAgree) {
          final data = _subFormDataMap[mount.id];
          if (data == null || data.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('请先填写必填子表单「${mount.name}」')),
            );
            return;
          }
        }
      }
    }

    String opinion = '';
    List<Map<String, dynamic>> fileArgs = const [];
    String? signatureUrl;
    if (!resubmit) {
      final res = await _promptApprovalDialog(
        title: '同意审批',
        mode: 'agree',
        initialValue: _aiSuggestedComment,
        requiredOpinion: true,
        hint: '请输入审批意见',
        signatureMode: detail.signatureMode,
        autoUseDefaultSignature: detail.autoUseDefaultSignature,
      );
      if (res == null || !mounted) return;
      opinion = res.content;
      fileArgs = res.fileArgs;
      signatureUrl = res.signatureUrl;
    }

    String? nodeSubFormJson;
    if (_subFormDataMap.isNotEmpty) {
      final subForms = <Map<String, dynamic>>[];
      for (final mount in detail.subFormMounts) {
        final data = _subFormDataMap[mount.id];
        if (data == null || data.isEmpty) continue;
        final rawSchema = _subFormSchemas[mount.id];
        dynamic parsedSchema;
        if (rawSchema != null && rawSchema.isNotEmpty) {
          try {
            parsedSchema = jsonDecode(rawSchema);
          } catch (_) {
            parsedSchema = rawSchema;
          }
        }
        subForms.add({
          'templateId': mount.formTemplateId,
          'templateName': mount.name,
          'formStructure': ?parsedSchema,
          'formData': data,
        });
      }
      if (subForms.isNotEmpty) {
        nodeSubFormJson = jsonEncode({'subForms': subForms});
      }
    }

    final assigneeMap = <String, dynamic>{};
    if (!resubmit) {
      try {
        final nextNodes = await ref.read(bpmApiClientProvider).fetchNextNodes(
              instanceId: detail.instanceId,
              formData: _editableFormData,
            );
        if (!mounted) return;
        for (final next in nextNodes) {
          if (!next.needSelfSelect) continue;
          List<BpmLaunchPerson> picked;
          if (next.candidates.isNotEmpty || next.selectMode == 3) {
            final candidates = next.candidates.isNotEmpty
                ? next.candidates
                : await ref.read(bpmApiClientProvider).fetchSimpleRoles();
            if (!mounted) return;
            final chosen = await _pickCandidatesFromSheet(
              title: next.nodeName,
              candidates: candidates,
              singleSelect: next.selectMode == 1,
            );
            if (!mounted) return;
            if (chosen == null || chosen.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('请先为下一节点「${next.nodeName}」选择处理人')),
              );
              return;
            }
            picked = chosen;
          } else {
            picked = (await pickOrgContacts(context, ref))
                .map((e) => BpmLaunchPerson(id: e.id, name: e.name))
                .toList();
            if (!mounted) return;
            if (picked.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('请先为下一节点「${next.nodeName}」选择处理人')),
              );
              return;
            }
          }
          assigneeMap[next.nodeKey] = {
            'assigneeList': picked.map((e) => e.toJson()).toList(),
            'type': next.selectMode == 3 ? 1 : 0,
          };
        }
      } catch (_) {
        // 预览接口异常时不阻断主审批流程
      }
    }

    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).consentTask(
            taskId: taskId!,
            content: opinion,
            formData: _editableFormData,
            originalProcessFormJson: detail.rawFormContent,
            nodeSubFormData: nodeSubFormJson,
            fileArgs: fileArgs,
            signatureUrl: signatureUrl,
            assigneeMap: assigneeMap.isNotEmpty ? assigneeMap : null,
            resubmit: resubmit,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(resubmit ? '已重新提交' : '已同意审批')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<List<BpmLaunchPerson>?> _pickCandidatesFromSheet({
    required String title,
    required List<BpmLaunchPerson> candidates,
    bool singleSelect = false,
  }) {
    final selectedIds = <String>{};
    return showModalBottomSheet<List<BpmLaunchPerson>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.55,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '选择「$title」处理人',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: ThemeColors.textPrimary(ctx),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          final chosen = candidates
                              .where((c) => selectedIds.contains(c.id))
                              .toList();
                          Navigator.of(ctx).pop(chosen);
                        },
                        child: const Text('确定'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: candidates.length,
                    itemBuilder: (ctx, idx) {
                      final item = candidates[idx];
                      final checked = selectedIds.contains(item.id);
                      return CheckboxListTile(
                        value: checked,
                        title: Text(item.name),
                        onChanged: (v) {
                          setModalState(() {
                            if (v == true) {
                              if (singleSelect) {
                                selectedIds.clear();
                              }
                              selectedIds.add(item.id);
                            } else {
                              selectedIds.remove(item.id);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleRefuse(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    final res = await _promptApprovalDialog(
      title: '拒绝并终止流程',
      mode: 'refuse',
      requiredOpinion: true,
      hint: '请填写拒绝原因',
      signatureMode: detail.signatureMode,
      autoUseDefaultSignature: detail.autoUseDefaultSignature,
    );
    if (res == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).refuseTask(
            taskId: taskId,
            content: res.content,
            fileArgs: res.fileArgs,
            signatureUrl: res.signatureUrl,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已拒绝该审批')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<void> _handleRejection(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    List<BpmRollbackNode> rollbackNodes = const [];
    if (detail.rejectStrategy == 3) {
      try {
        rollbackNodes =
            await ref.read(bpmApiClientProvider).fetchPreviousNodes(taskId);
      } catch (_) {}
    }
    if (!mounted) return;
    final res = await _promptApprovalDialog(
      title: '驳回审批',
      mode: 'reject',
      requiredOpinion: true,
      hint: '请填写驳回原因',
      rollbackNodes: rollbackNodes,
      showNodeSelect: detail.rejectStrategy == 3 && rollbackNodes.isNotEmpty,
      showRejectStartSelect: detail.rejectStart == 3,
      initialRejectStart: detail.rejectStart,
    );
    if (res == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).rejectionTask(
            taskId: taskId,
            content: res.content,
            customRejectStart: res.customRejectStart ?? detail.rejectStart,
            nodeKey: res.nodeKey,
            fileArgs: res.fileArgs,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已驳回审批')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<void> _handleTransfer(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    final picked = await pickOrgContacts(context, ref, maxCount: 1);
    if (picked.isEmpty || !mounted) return;
    final target = picked.first;
    final opinion = await _promptOpinion(
      title: '转办给 ${target.name}',
      hint: '转办说明（选填）',
    );
    if (opinion == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).transferTask(
            taskId: taskId,
            assigneeId: target.id,
            assigneeName: target.name,
            content: opinion,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已转办给 ${target.name}')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<void> _handleJump(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    List<BpmRollbackNode> nodes = const [];
    try {
      nodes = await ref.read(bpmApiClientProvider).fetchPreviousNodes(taskId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('获取可退回节点失败：$e')),
        );
      }
      return;
    }
    if (!mounted) return;
    if (nodes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前没有可退回的历史节点')),
      );
      return;
    }
    BpmRollbackNode? selected = nodes.first;
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('退回指定节点'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<BpmRollbackNode>(
                initialValue: selected,
                decoration: const InputDecoration(
                  labelText: '目标节点',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: nodes
                    .map(
                      (n) => DropdownMenuItem(
                        value: n,
                        child: Text(n.nodeName),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: '退回说明（选填）',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('确认退回'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || selected == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).jumpTask(
            taskId: taskId,
            nodeKey: selected!.nodeKey,
            content: reasonCtrl.text.trim(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已退回至「${selected!.nodeName}」')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<void> _handleAddSign(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    final picked = await pickOrgContacts(context, ref, maxCount: 1);
    if (picked.isEmpty || !mounted) return;
    final user = picked.first;

    int signType = 9; // 9=前加签, 11=后加签
    final nodeNameCtrl = TextEditingController(text: '加签审批');
    final opinionCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('加签（${user.name}）'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 9, label: Text('前加签')),
                  ButtonSegment(value: 11, label: Text('后加签')),
                ],
                selected: {signType},
                onSelectionChanged: (s) =>
                    setDialogState(() => signType = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nodeNameCtrl,
                decoration: const InputDecoration(
                  labelText: '加签节点名称',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: opinionCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: '加签说明（选填）',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('确认加签'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).addSignTask(
            taskId: taskId,
            userId: user.id,
            username: user.name,
            type: signType,
            nodeName: nodeNameCtrl.text.trim().isEmpty
                ? '加签审批'
                : nodeNameCtrl.text.trim(),
            content: opinionCtrl.text.trim(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已向 ${user.name} 发起加签')),
        );
      }
      _refreshAfterMutation(popOnMobile: signType == 9);
    });
  }

  Future<void> _handleRemoveActor(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    List<BpmTaskActorItem> actors = const [];
    try {
      actors = await ref.read(bpmApiClientProvider).fetchTaskActors(taskId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('获取当前办理人失败：$e')),
        );
      }
      return;
    }
    if (!mounted) return;
    if (actors.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前节点仅剩 1 位办理人，无法减签')),
      );
      return;
    }

    final selectedIds = <String>{};
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('减签（至少保留 1 位办理人）'),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView(
                    shrinkWrap: true,
                    children: actors.map((a) {
                      final checked = selectedIds.contains(a.actorId);
                      return CheckboxListTile(
                        dense: true,
                        value: checked,
                        title: Text(a.actorName),
                        onChanged: (v) {
                          setDialogState(() {
                            if (v == true) {
                              if (actors.length - selectedIds.length <= 1) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                      content: Text('至少保留 1 位办理人')),
                                );
                                return;
                              }
                              selectedIds.add(a.actorId);
                            } else {
                              selectedIds.remove(a.actorId);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: '减签说明（选填）',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: selectedIds.isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(true),
              child: const Text('确认减签'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || selectedIds.isEmpty || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).removeTaskActor(
            taskId: taskId,
            actorIds: selectedIds.toList(),
            content: reasonCtrl.text.trim(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已减签 ${selectedIds.length} 位办理人')),
        );
      }
      _refreshAfterMutation();
    });
  }

  Future<void> _handleCarbonCopy(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    final picked = await pickOrgContacts(context, ref);
    if (picked.isEmpty || !mounted) return;
    final opinion = await _promptOpinion(
      title: '抄送给 ${picked.length} 人',
      hint: '抄送附言（选填）',
    );
    if (opinion == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).carbonCopyTask(
            instanceId: detail.instanceId,
            taskId: (taskId != null && taskId.isNotEmpty) ? taskId : null,
            userIds: picked.map((e) => e.id).toList(),
            content: opinion,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('抄送成功')),
        );
      }
    });
  }

  Future<void> _handleComment(BpmApprovalDetail detail) async {
    final text = await _promptOpinion(
      title: '发表评论',
      required: true,
      hint: '请输入评论内容',
    );
    if (text == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).commentInstance(
            instanceId: detail.instanceId,
            content: text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('评论已发送')),
        );
      }
      _refreshAfterMutation();
    });
  }

  Future<void> _handleUrge(BpmApprovalDetail detail) async {
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).urgeInstance(detail.instanceId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已发送催办提醒')),
        );
      }
    });
  }

  Future<void> _handleRevoke(BpmApprovalDetail detail) async {
    final reason = await _promptOpinion(
      title: '撤销申请',
      hint: '撤销原因（选填）',
    );
    if (reason == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).revokeInstance(
            instanceId: detail.instanceId,
            content: reason,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('申请已撤销')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<void> _handleReclaim(BpmApprovalDetail detail) async {
    final taskId = detail.reclaimTaskId;
    if (taskId == null || taskId.isEmpty) return;
    final reason = await _promptOpinion(
      title: '收回任务',
      hint: '收回说明（选填）',
    );
    if (reason == null || !mounted) return;
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).reclaimTask(
            instanceId: detail.instanceId,
            taskId: taskId,
            opinion: reason,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('任务已收回')),
        );
      }
      _refreshAfterMutation();
    });
  }

  Future<void> _handleDelete(BpmApprovalDetail detail) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除流程实例'),
        content: const Text('确认删除该流程单据？删除后无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _runBusy(() async {
      await ref
          .read(bpmApiClientProvider)
          .removeInstances([detail.instanceId]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除')),
        );
      }
      _refreshAfterMutation(popOnMobile: true);
    });
  }

  Future<void> _handleEarlyRelease(BpmPendingTimerTask timer) async {
    await _runBusy(() async {
      await ref.read(bpmApiClientProvider).earlyReleaseTimer(timer.taskId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已提前放行延迟等待节点')),
        );
      }
      _refreshAfterMutation();
    });
  }

  // ==================== AI 审单 & 打印预览 ====================

  Future<void> _openAiReview(BpmApprovalDetail detail) async {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _AiReviewSheet(
        instanceId: detail.instanceId,
        taskId: detail.taskId,
        canAdopt: detail.canApprove,
        onAdoptComment: (comment) {
          setState(() => _aiSuggestedComment = comment);
          Navigator.of(ctx).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('已暂存 AI 建议意见，点击「同意」时将自动填入')),
          );
        },
      ),
    );
  }

  String _computeVerifyCode(String instanceId) {
    final id = instanceId.isEmpty ? '0' : instanceId;
    var hash = 0;
    for (var i = 0; i < id.length; i++) {
      hash = ((hash * 31) + id.codeUnitAt(i)) & 0xFFFFFFFF;
    }
    final tail = id.length >= 6 ? id.substring(id.length - 6) : id;
    return 'SY-$tail-${hash.toRadixString(16).toUpperCase().padLeft(6, '0')}';
  }

  /// 1:1 对齐 Web `printer.vue`：默认审批单打印预览 + 套打模板切换 + 核验二维码 + 审批记录表
  Future<void> _openPrintPreview(BpmApprovalDetail detail) async {
    List<BpmPrintTemplateItem> templates = const [];
    try {
      templates = await ref
          .read(bpmApiClientProvider)
          .fetchPrintTemplates(detail.formTemplateId);
    } catch (_) {}
    if (!mounted) return;

    String selectedTplId = '';
    final verifyCode = _computeVerifyCode(detail.instanceId);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final activeTpl = templates
              .where((t) => t.id == selectedTplId)
              .firstOrNull;
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.86,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '打印审批单',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ThemeColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            final buf = StringBuffer()
                              ..writeln('流程：${detail.displayTitle}')
                              ..writeln('编号：${detail.instanceId}')
                              ..writeln('核验码：$verifyCode')
                              ..writeln(
                                  '发起人：${detail.applicantName ?? '-'}  ${detail.createTime ?? ''}');
                            for (final r in detail.historyRecords) {
                              buf.writeln(
                                  '- ${r.nodeName} | ${r.operatorName ?? '-'} | ${r.actionName ?? ''} | ${r.opinion ?? ''} | ${r.operateTime ?? ''}');
                            }
                            Clipboard.setData(
                                ClipboardData(text: buf.toString()));
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('已复制审批单摘要')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('复制'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  if (templates.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedTplId,
                        decoration: const InputDecoration(
                          labelText: '打印模板',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('默认标准审批单'),
                          ),
                          ...templates.map(
                            (t) => DropdownMenuItem(
                              value: t.id,
                              child: Text(t.name),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            setSheetState(() => selectedTplId = v ?? ''),
                      ),
                    ),
                  Divider(
                    height: 0.5,
                    thickness: 0.5,
                    color: ThemeColors.divider(ctx).withValues(alpha: 0.65),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: activeTpl != null
                          ? SelectableText(
                              _interpolatePrintTemplate(
                                  activeTpl.content, detail),
                              style: const TextStyle(fontSize: 13.5, height: 1.6),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            detail.displayTitle,
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '编号：${detail.instanceId}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: ThemeColors.textSecondary(
                                                  ctx),
                                            ),
                                          ),
                                          Text(
                                            '核验码：$verifyCode',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: ThemeColors.textSecondary(
                                                  ctx),
                                            ),
                                          ),
                                          Text(
                                            '发起人：${detail.applicantName ?? '-'}  ${detail.createTime ?? ''}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: ThemeColors.textSecondary(
                                                  ctx),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    QrImageView(
                                      data:
                                          'shengyu://bpm/detail?instanceId=${detail.instanceId}',
                                      version: QrVersions.auto,
                                      size: 72,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                BpmHybridFormRenderer(
                                  formConfigJson: detail.formConfigJson,
                                  formData: _editableFormData,
                                  readOnly: true,
                                  fieldPermissions: detail.formPermissions,
                                  processInstanceId: detail.instanceId,
                                  historyRecords: detail.historyRecords,
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _interpolatePrintTemplate(String raw, BpmApprovalDetail detail) {
    final values = <String, String>{
      'instanceId': detail.instanceId,
      'processName': detail.processName,
      'title': detail.displayTitle,
      'createBy': detail.applicantName ?? '',
      'createTime': detail.createTime ?? '',
      for (final e in _editableFormData.entries) e.key: '${e.value ?? ''}',
    };
    var output = raw.replaceAllMapped(
      RegExp(r'\$\{([^}]+)\}'),
      (m) => values[m.group(1)?.trim() ?? ''] ?? '',
    );
    // 剥离常见 HTML 标签，保留清晰纯文本结构供移动端速览
    output = output
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|tr|h[1-6]|li)>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return output.isEmpty ? '（模板内容为空）' : output;
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(bpmApprovalDetailProvider(_args));

    return detailAsync.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        backgroundColor: ThemeColors.scaffoldBg(context),
        appBar: widget.embedded
            ? null
            : const ImSubPageAppBar(title: '审批详情'),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: ThemeColors.scaffoldBg(context),
        appBar: widget.embedded
            ? null
            : const ImSubPageAppBar(title: '审批详情'),
        body: ImPageStateView.error(
          error: err,
          onRetry: () => ref.invalidate(bpmApprovalDetailProvider(_args)),
        ),
      ),
      data: (detail) {
        _hydrateOnce(detail);
        final formEditable =
            detail.canApprove || detail.allowReSubmit || detail.isDraft;

        return Scaffold(
          backgroundColor: ThemeColors.scaffoldBg(context),
          appBar: ImSubPageAppBar(
            title: detail.displayTitle,
            showBack: !widget.embedded,
            showBottomBorder: false,
            actions: [
              if (detail.canApprove)
                IconButton(
                  tooltip: '智能审单',
                  icon: Icon(
                    Icons.auto_awesome_outlined,
                    size: 20,
                    color: ThemeColors.textPrimary(context),
                  ),
                  onPressed: () => _openAiReview(detail),
                ),
              IconButton(
                tooltip: '打印预览',
                icon: Icon(
                  Icons.print_outlined,
                  size: 20,
                  color: ThemeColors.textPrimary(context),
                ),
                onPressed: () => _openPrintPreview(detail),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(42),
              child: Container(
                color: ThemeColors.surface(context),
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: ImBrandColors.primary,
                  indicatorWeight: 2.5,
                  indicatorSize: TabBarIndicatorSize.label,
                  dividerColor:
                      ThemeColors.divider(context).withValues(alpha: 0.65),
                  dividerHeight: 0.5,
                  labelColor: ImBrandColors.primary,
                  unselectedLabelColor: ThemeColors.textSecondary(context),
                  labelStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                  tabs: [
                    const Tab(text: '审批信息'),
                    const Tab(text: '流程图'),
                    Tab(text: '审批记录 (${detail.historyRecords.length})'),
                  ],
                ),
              ),
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: 审批信息（头部元数据 + 延迟节点 + 主子流程穿透 + 主表单 + 节点子表单）
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _DetailHeaderCard(detail: detail),
                  _AiAutoReviewBanner(formData: detail.formData),
                  if (detail.pendingTimerTasks.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...detail.pendingTimerTasks.map(
                      (timer) => Card(
                        elevation: 0,
                        color: Colors.amber.withValues(alpha: 0.14),
                        child: ListTile(
                          leading: Icon(Icons.hourglass_bottom,
                              color: Colors.amber.shade800),
                          title: Text(
                            '延迟等待节点：${timer.taskName ?? timer.taskKey ?? '定时节点'}',
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          subtitle: timer.expireTime != null
                              ? Text('预计放行：${timer.expireTime}',
                                  style: const TextStyle(fontSize: 12))
                              : null,
                          trailing: TextButton(
                            onPressed: _busy
                                ? null
                                : () => _handleEarlyRelease(timer),
                            child: const Text('提前放行'),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (detail.parentInstanceId != null &&
                      detail.parentInstanceId!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ActionChip(
                      avatar: const Icon(Icons.call_made, size: 16),
                      label: Text(
                        '所属主流程：${detail.parentProcessName ?? detail.parentInstanceId}',
                      ),
                      onPressed: () => context.push(
                        RoutePaths.bpmDetail,
                        extra: (
                          instanceId: detail.parentInstanceId!,
                          taskId: null,
                        ),
                      ),
                    ),
                  ],
                  if (detail.subInstances.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: detail.subInstances
                          .map(
                            (sub) => ActionChip(
                              avatar: const Icon(Icons.call_split, size: 16),
                              label: Text('子流程：${sub.processName}'),
                              onPressed: () => context.push(
                                RoutePaths.bpmDetail,
                                extra: (
                                  instanceId: sub.instanceId,
                                  taskId: null,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 14),
                  BpmHybridFormRenderer(
                    controller: _mainFormController,
                    formConfigJson: detail.formConfigJson,
                    formData: _editableFormData,
                    readOnly: !formEditable,
                    fieldPermissions: detail.formPermissions,
                    processInstanceId: detail.instanceId,
                    historyRecords: detail.historyRecords,
                    onChanged: (k, v) {
                      setState(() => _editableFormData[k] = v);
                    },
                    onFormDataChanged: (data) {
                      _editableFormData.addAll(data);
                    },
                  ),
                  // 节点附加子表单
                  if (detail.canApprove && detail.subFormMounts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    ...detail.subFormMounts.map((mount) {
                      final schema = _subFormSchemas[mount.id];
                      final data = _subFormDataMap.putIfAbsent(
                        mount.id,
                        () => <String, dynamic>{},
                      );
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.note_add_outlined,
                                      size: 18, color: Color(0xFF246BFD)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      mount.name,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  if (mount.requiredOnAgree)
                                    const Text(
                                      '同意前必填',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.redAccent),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (schema == null)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                )
                              else
                                BpmHybridFormRenderer(
                                  controller: _subFormControllers.putIfAbsent(
                                    mount.id,
                                    () => BpmHybridFormController(),
                                  ),
                                  formConfigJson: schema,
                                  formData: data,
                                  fieldPermissions: mount.fieldPermissions,
                                  processInstanceId: detail.instanceId,
                                  onChanged: (k, v) =>
                                      setState(() => data[k] = v),
                                  onFormDataChanged: (updated) {
                                    data
                                      ..clear()
                                      ..addAll(updated);
                                  },
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),

              // Tab 2: 流程图（1:1 对齐 Web `ScWorkflow` + `package_modelContentConfig`）
              _FlowDiagramTab(
                modelContent: detail.modelContent,
                renderNodes: detail.renderNodes,
                instanceStatus: detail.status,
              ),

              // Tab 3: 审批记录
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  BpmTimeline(records: detail.historyRecords),
                ],
              ),
            ],
          ),
          bottomNavigationBar: BpmActionBar(
            detail: detail,
            busy: _busy,
            onConsent: () => _handleConsent(detail),
            onResubmit: () => _handleConsent(detail, resubmit: true),
            onRefuse: () => _handleRefuse(detail),
            onRejection: () => _handleRejection(detail),
            onTransfer: () => _handleTransfer(detail),
            onJump: () => _handleJump(detail),
            onAddSign: () => _handleAddSign(detail),
            onRemoveActor: () => _handleRemoveActor(detail),
            onCarbonCopy: () => _handleCarbonCopy(detail),
            onComment: () => _handleComment(detail),
            onUrge: () => _handleUrge(detail),
            onRevoke: () => _handleRevoke(detail),
            onReclaim: () => _handleReclaim(detail),
            onDelete: () => _handleDelete(detail),
            onSaveDraft:
                detail.isDraft ? () => _handleSaveDraft(detail) : null,
          ),
        );
      },
    );
  }
}

class _DetailHeaderCard extends StatelessWidget {
  const _DetailHeaderCard({required this.detail});

  final BpmApprovalDetail detail;

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = switch (detail.status) {
      -1 => ('草稿', const Color(0xFF64748B)),
      0 => ('审批中', ImBrandColors.primary),
      1 => ('已通过', ImBrandColors.success),
      2 => ('不通过', ImBrandColors.danger),
      3 => ('已撤销', ImBrandColors.warning),
      4 => ('超时结束', const Color(0xFF94A3B8)),
      5 => ('强制终止', ImBrandColors.danger),
      _ => ('办理中', const Color(0xFF64748B)),
    };
    final applicant = (detail.applicantName ?? '').trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ThemeColors.surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ThemeColors.divider(context).withValues(alpha: 0.55),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (detail.instanceId.isNotEmpty) ...[
            Text(
              '编号：${detail.instanceId}',
              style: TextStyle(
                fontSize: 12,
                color: ThemeColors.emptyText(context),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (detail.urgent) ...[
                const ImStatusBadge(label: '加急', color: ImBrandColors.danger),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      detail.displayTitle,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: ThemeColors.textPrimary(context),
                      ),
                    ),
                    if (detail.title != null &&
                        detail.title!.trim().isNotEmpty &&
                        detail.title!.trim() != detail.processName)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '（${detail.processName}）',
                          style: TextStyle(
                            fontSize: 12,
                            color: ThemeColors.emptyText(context),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ImStatusBadge(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              AppAvatar(
                name: applicant.isNotEmpty ? applicant : '发',
                avatarUrl: detail.applicantAvatar,
                seed: detail.applicantId ?? applicant,
                size: 24,
                borderRadius: 12,
                fontSize: 11,
              ),
              const SizedBox(width: 8),
              if (applicant.isNotEmpty) ...[
                Text(
                  applicant,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: ThemeColors.textPrimary(context),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (detail.createTime != null && detail.createTime!.isNotEmpty)
                Expanded(
                  child: Text(
                    '${detail.createTime!} 提交',
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemeColors.emptyText(context),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiAutoReviewBanner extends StatelessWidget {
  const _AiAutoReviewBanner({required this.formData});

  final Map<String, dynamic> formData;

  @override
  Widget build(BuildContext context) {
    final decision = formData['aiDecision']?.toString().trim() ?? '';
    final advice = formData['aiAdvice']?.toString().trim() ?? '';
    final risk = formData['aiRiskLevel']?.toString().trim() ?? '';
    final summary = formData['aiSummary']?.toString().trim() ?? '';
    if (decision.isEmpty && advice.isEmpty && summary.isEmpty) {
      return const SizedBox.shrink();
    }

    final (title, color) = switch (decision) {
      'AGREE' => ('AI 自动预审：建议通过', const Color(0xFF10B981)),
      'REJECT' => ('AI 自动预审：建议拒绝', ImBrandColors.danger),
      _ => ('AI 自动预审：建议人工复核', ImBrandColors.primary),
    };

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
              if (risk.isNotEmpty)
                ImStatusBadge(label: '风险 $risk', color: color),
            ],
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('摘要：$summary', style: const TextStyle(fontSize: 12.5)),
          ],
          if (advice.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('意见：$advice', style: const TextStyle(fontSize: 12.5)),
          ],
        ],
      ),
    );
  }
}

enum _FlowNodeStatus { executed, running, unexecuted }

class _FlowTreeNode {
  _FlowTreeNode({
    required this.key,
    required this.name,
    required this.type,
    this.subtitle,
    this.pNodeKeys = const [],
    this.branches = const [],
    this.childNode,
  });

  final String key;
  final String name;
  final int type;
  final String? subtitle;
  _FlowNodeStatus status = _FlowNodeStatus.unexecuted;
  List<String> pNodeKeys;
  final List<_FlowTreeNode> branches;
  final _FlowTreeNode? childNode;
}

class _FlowDiagramTab extends StatefulWidget {
  const _FlowDiagramTab({
    required this.modelContent,
    required this.renderNodes,
    this.instanceStatus,
  });

  final String? modelContent;
  final Map<String, int> renderNodes;
  final int? instanceStatus;

  @override
  State<_FlowDiagramTab> createState() => _FlowDiagramTabState();
}

class _FlowDiagramTabState extends State<_FlowDiagramTab> {
  final TransformationController _transformCtrl = TransformationController();
  double _zoom = 1.0;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  void _setZoom(double next) {
    final clamped = next.clamp(0.5, 1.6);
    setState(() {
      _zoom = clamped;
      _transformCtrl.value = Matrix4.identity()..scaleByDouble(clamped, clamped, 1.0, 1.0);
    });
  }

  String? get modelContent => widget.modelContent;
  Map<String, int> get renderNodes => widget.renderNodes;
  int? get instanceStatus => widget.instanceStatus;

  static String _typeLabel(int type) {
    return switch (type) {
      0 => '发起人',
      1 => '审批人',
      2 => '抄送人',
      3 => '条件',
      4 => '条件分支',
      5 => '子流程',
      6 => '延迟节点',
      7 => '触发器',
      8 => '并行分支',
      9 => '包容分支',
      23 => '路由分支',
      _ => '节点',
    };
  }

  /// 1:1 对齐 Web `scWorkflow/nodes/*.vue` 的 `toText(nodeConfig)` 节点内容提取
  static String? _extractCandidateSummary(Map<String, dynamic> map, int type) {
    String joinNames(dynamic list) {
      if (list is! List) return '';
      return list
          .whereType<Map>()
          .map((e) => (e['name'] ?? e['nickname'] ?? e['label'] ?? '')
              .toString()
              .trim())
          .where((s) => s.isNotEmpty)
          .join('、');
    }

    // 0: 发起人 (promoter.vue)
    if (type == 0) {
      final assignees = joinNames(map['nodeAssigneeList']);
      return assignees.isNotEmpty ? assignees : '所有人';
    }

    // 1: 审批人 / 审核人 (approver.vue)
    if (type == 1) {
      final setType = (map['setType'] as num?)?.toInt();
      final examineMode = (map['examineMode'] as num?)?.toInt() ?? 1;
      String withMode(String base) {
        if (examineMode <= 1) return base;
        if (examineMode == 4) {
          final pw = map['passWeight'] ?? 50;
          return '$base（票签，同意权重≥$pw%通过）';
        }
        final modeLabel = switch (examineMode) {
          2 => '会签',
          3 => '或签',
          _ => '多方式',
        };
        return '$base（$modeLabel）';
      }

      if (setType == 1) {
        final t = joinNames(map['nodeAssigneeList']);
        return t.isNotEmpty ? withMode(t) : '未设置审批人';
      }
      if (setType == 2) {
        final lvl = (map['examineLevel'] as num?)?.toInt() ?? 1;
        return lvl == 1 ? '部门负责人' : '发起人的第$lvl级主管';
      }
      if (setType == 3) {
        final t = joinNames(map['nodeAssigneeList']);
        if (t.isEmpty) return '未设置角色';
        final tip = (map['groupStrategy'] as num?)?.toInt() == 1
            ? '全部参与'
            : '认领审批';
        return '角色-$t（$tip）';
      }
      if (setType == 4) {
        final selectMode = (map['selectMode'] as num?)?.toInt();
        final modeName = switch (selectMode) {
          1 => '自选一个人',
          2 => '自选多个人',
          3 => '自选角色',
          _ => '发起人自选',
        };
        final cand = map['nodeCandidate'] is Map
            ? joinNames((map['nodeCandidate'] as Map)['assignees'])
            : '';
        return cand.isNotEmpty
            ? '发起人自选-$modeName（候选：$cand）'
            : '发起人自选-$modeName';
      }
      if (setType == 5) return '发起人自己';
      if (setType == 6) {
        final dm = (map['directorMode'] as num?)?.toInt();
        final lvl = (map['examineLevel'] as num?)?.toInt() ?? 1;
        final endText = dm == 1 ? '直到第$lvl级主管' : '直到最上层主管';
        return '分管领导（$endText）';
      }
      if (setType == 7) {
        final t = joinNames(map['nodeAssigneeList']);
        if (t.isEmpty) return '未设置部门';
        final tip = (map['groupStrategy'] as num?)?.toInt() == 1
            ? '全部参与'
            : '认领审批';
        return '部门-$t（$tip）';
      }
      if (setType == 9) {
        final extend = map['extendConfig'];
        final matrix = extend is Map ? extend['matrixConfig'] : null;
        final label = matrix is Map
            ? (matrix['matrixName'] ?? matrix['name'] ?? matrix['matrixCode'] ?? '')
                .toString()
            : '';
        return label.isNotEmpty ? '审批矩阵-$label' : '审批矩阵';
      }
      if (setType == 10) {
        final t = joinNames(map['nodeAssigneeList']);
        return t.isNotEmpty ? '表单字段-$t' : '表单字段';
      }
      final fallback = joinNames(map['nodeAssigneeList']);
      if (fallback.isNotEmpty) return fallback;
      final userFallback = joinNames(map['nodeUserList']);
      return userFallback.isNotEmpty ? userFallback : '未设置审批人';
    }

    // 2: 抄送人 (send.vue)
    if (type == 2) {
      final t = joinNames(map['nodeAssigneeList']);
      if (t.isNotEmpty) {
        final setType = (map['setType'] as num?)?.toInt();
        if (setType == 3) return '角色-$t';
        if (setType == 7) return '部门-$t';
        return t;
      }
      if (map['allowSelection'] == true) return '允许发起人自选';
      return '未设置抄送人';
    }

    // 5: 子流程 (subProcess.vue)
    if (type == 5) {
      final cp = map['callProcess']?.toString() ?? '';
      if (cp.isNotEmpty) {
        final idx = cp.indexOf(':');
        return idx != -1 ? cp.substring(idx + 1) : cp;
      }
      return '子流程';
    }

    final fallback = joinNames(map['nodeAssigneeList']);
    if (fallback.isNotEmpty) return fallback;
    final userFallback = joinNames(map['nodeUserList']);
    return userFallback.isNotEmpty ? userFallback : null;
  }

  _FlowTreeNode? _buildTree() {
    if (modelContent == null || modelContent!.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(modelContent!);
      if (decoded is! Map) return null;
      final rootRaw = decoded['nodeConfig'] is Map
          ? Map<String, dynamic>.from(decoded['nodeConfig'] as Map)
          : Map<String, dynamic>.from(decoded);

      final byKey = <String, _FlowTreeNode>{};

      _FlowTreeNode? parseNode(dynamic raw, List<String> pKeys) {
        if (raw is! Map) return null;
        final m = Map<String, dynamic>.from(raw);
        final key = (m['nodeKey'] ?? m['id'] ?? '').toString();
        final type = (m['type'] as num?)?.toInt() ?? 1;
        final name = (m['nodeName'] ?? _typeLabel(type)).toString();
        final nextPKeys = key.isNotEmpty ? [...pKeys, key] : pKeys;

        final parsedBranches = <_FlowTreeNode>[];
        for (final bKey in const [
          'conditionNodes',
          'parallelNodes',
          'inclusiveNodes',
          'routeNodes',
        ]) {
          final rawList = m[bKey];
          if (rawList is List) {
            for (final b in rawList) {
              final bNode = parseNode(b, nextPKeys);
              if (bNode != null) parsedBranches.add(bNode);
            }
          }
        }

        final child = parseNode(m['childNode'], nextPKeys);
        final node = _FlowTreeNode(
          key: key,
          name: name,
          type: type,
          subtitle: _extractCandidateSummary(m, type),
          pNodeKeys: pKeys,
          branches: parsedBranches,
          childNode: child,
        );
        if (key.isNotEmpty) byKey[key] = node;
        return node;
      }

      final root = parseNode(rootRaw, const []);
      if (root == null) return null;

      // 1:1 对齐 Web `package_modelContentConfig`：0 = 已执行，1 = 正在执行，其余 = 未执行
      String? curRunningKey;
      renderNodes.forEach((k, v) {
        final node = byKey[k];
        if (node == null) return;
        if (v == 0) {
          node.status = _FlowNodeStatus.executed;
        } else if (v == 1) {
          node.status = _FlowNodeStatus.running;
          curRunningKey = k;
        }
      });

      // 若存在正在执行的节点，回溯父级链路为已执行
      if (curRunningKey != null) {
        final curNode = byKey[curRunningKey!];
        if (curNode != null) {
          for (final pk in curNode.pNodeKeys) {
            final pNode = byKey[pk];
            if (pNode != null && pNode.status == _FlowNodeStatus.unexecuted) {
              pNode.status = _FlowNodeStatus.executed;
            }
          }
        }
      }

      // 分支子孙若已执行/执行中，则标记该分支入口节点为已执行
      bool hasActiveDescendant(_FlowTreeNode? n) {
        if (n == null) return false;
        if (n.status != _FlowNodeStatus.unexecuted) return true;
        if (n.branches.any(hasActiveDescendant)) return true;
        return hasActiveDescendant(n.childNode);
      }

      void propagateBranches(_FlowTreeNode? n) {
        if (n == null) return;
        for (final b in n.branches) {
          if (b.status == _FlowNodeStatus.unexecuted &&
              hasActiveDescendant(b.childNode)) {
            b.status = _FlowNodeStatus.executed;
          }
          propagateBranches(b.childNode);
        }
        if (n.branches.isNotEmpty &&
            n.status == _FlowNodeStatus.unexecuted &&
            n.branches.any((b) => b.status != _FlowNodeStatus.unexecuted)) {
          n.status = _FlowNodeStatus.executed;
        }
        propagateBranches(n.childNode);
      }

      propagateBranches(root);
      return root;
    } catch (_) {
      return null;
    }
  }

  (String, Color) _statusBadge(_FlowNodeStatus status) {
    return switch (status) {
      _FlowNodeStatus.executed => ('已执行', const Color(0xFF10B981)),
      _FlowNodeStatus.running => ('执行中', const Color(0xFFF59E0B)),
      _FlowNodeStatus.unexecuted => ('未执行', const Color(0xFF64748B)),
    };
  }

  IconData _typeIcon(int type) {
    return switch (type) {
      0 => Icons.person_rounded,
      1 => Icons.person_rounded,
      2 => Icons.send_rounded,
      5 => Icons.account_tree_rounded,
      6 => Icons.timer_outlined,
      7 => Icons.bolt_rounded,
      _ => Icons.circle_outlined,
    };
  }

  bool _isEndNode(_FlowTreeNode node) =>
      node.name == '结束' || node.type < 0 || node.type == 99;

  bool _chainEndsWithEndNode(_FlowTreeNode? start) {
    var cursor = start;
    while (cursor != null) {
      if (_isEndNode(cursor)) return true;
      cursor = cursor.childNode;
    }
    return false;
  }

  static const double _cardWidth = 200;
  static const double _branchGap = 16;

  Widget _buildEndCard(BuildContext context, bool isEnded) {
    return SizedBox(
      width: _cardWidth,
      child: Container(
        decoration: BoxDecoration(
          color: ThemeColors.surface(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: ThemeColors.divider(context).withValues(alpha: 0.7),
            width: 0.6,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              color: isEnded
                  ? const Color(0xFF10B981)
                  : const Color(0xFF64748B),
              child: const Text(
                '结束',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                '流程结束',
                style: TextStyle(
                  fontSize: 13.5,
                  color: ThemeColors.emptyText(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSequentialChain(BuildContext context, _FlowTreeNode? start) {
    final items = <Widget>[];
    final isEnded = instanceStatus == 1 || instanceStatus == 2;
    var cursor = start;
    while (cursor != null) {
      final node = cursor;
      if (_isEndNode(node)) {
        items.add(_buildEndCard(context, isEnded));
      } else if (node.branches.isNotEmpty) {
        items.add(_buildGatewayBlock(context, node));
      } else {
        items.add(_buildSingleNodeCard(context, node));
      }
      if (node.childNode != null) {
        items.add(_buildConnector(context));
      }
      cursor = node.childNode;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: items,
    );
  }

  Widget _buildConnector(BuildContext context) {
    return Container(
      width: 1.5,
      height: 22,
      color: ThemeColors.divider(context),
    );
  }

  Widget _buildSingleNodeCard(BuildContext context, _FlowTreeNode node) {
    final (_, color) = _statusBadge(node.status);
    return SizedBox(
      width: _cardWidth,
      child: Container(
        decoration: BoxDecoration(
          color: ThemeColors.surface(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: node.status == _FlowNodeStatus.running
                ? color
                : ThemeColors.divider(context).withValues(alpha: 0.7),
            width: node.status == _FlowNodeStatus.running ? 1.0 : 0.6,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              color: color,
              child: Row(
                children: [
                  Icon(_typeIcon(node.type), size: 15, color: Colors.white),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      node.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                (node.subtitle != null && node.subtitle!.isNotEmpty)
                    ? node.subtitle!
                    : _typeLabel(node.type),
                style: TextStyle(
                  fontSize: 13.5,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGatewayBlock(BuildContext context, _FlowTreeNode gateway) {
    final branches = gateway.branches;
    final n = branches.length;
    final totalWidth = n * _cardWidth + (n - 1) * _branchGap;
    final lineColor = ThemeColors.divider(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 顶部分流横线 + 竖线（1:1 复刻 Web branch-box 顶部分叉连线）
        SizedBox(
          width: totalWidth,
          height: 24,
          child: CustomPaint(
            painter: _FlowBranchLinePainter(
              branchCount: n,
              cardWidth: _cardWidth,
              gap: _branchGap,
              color: lineColor,
              isSplit: true,
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: _branchGap),
              SizedBox(
                width: _cardWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildBranchConditionCard(context, branches[i]),
                    if (branches[i].childNode != null) ...[
                      _buildConnector(context),
                      _buildSequentialChain(context, branches[i].childNode),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
        // 底部合流横线 + 竖线
        SizedBox(
          width: totalWidth,
          height: 24,
          child: CustomPaint(
            painter: _FlowBranchLinePainter(
              branchCount: n,
              cardWidth: _cardWidth,
              gap: _branchGap,
              color: lineColor,
              isSplit: false,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBranchConditionCard(
      BuildContext context, _FlowTreeNode branch) {
    final (bLabel, bColor) = _statusBadge(branch.status);
    final isTaken = branch.status != _FlowNodeStatus.unexecuted;
    return Container(
      width: _cardWidth,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ThemeColors.surface(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isTaken
              ? bColor.withValues(alpha: 0.8)
              : ThemeColors.divider(context).withValues(alpha: 0.7),
          width: isTaken ? 1.0 : 0.6,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  branch.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isTaken
                        ? ThemeColors.textPrimary(context)
                        : ThemeColors.emptyText(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              ImStatusBadge(
                label: isTaken ? bLabel : '未命中',
                color: bColor,
              ),
            ],
          ),
          if (branch.subtitle != null && branch.subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              branch.subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: ThemeColors.textSecondary(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final root = _buildTree();
    if (root == null) {
      return const Center(
        child: Text('暂无可渲染的流程图结构', style: TextStyle(color: Colors.grey)),
      );
    }
    final isEnded = instanceStatus == 1 || instanceStatus == 2;
    return Column(
      children: [
        // 顶部图例 + 缩放控制条（1:1 对齐 Web `ScWorkflow`）
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: ThemeColors.surface(context),
            border: Border(
              bottom: BorderSide(
                color: ThemeColors.divider(context).withValues(alpha: 0.6),
                width: 0.5,
              ),
            ),
          ),
          child: Row(
            children: [
              const ImStatusBadge(label: '已执行', color: Color(0xFF10B981)),
              const SizedBox(width: 6),
              const ImStatusBadge(label: '执行中', color: Color(0xFFF59E0B)),
              const SizedBox(width: 6),
              const ImStatusBadge(label: '未执行', color: Color(0xFF64748B)),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                tooltip: '缩小',
                onPressed: _zoom <= 0.5 ? null : () => _setZoom(_zoom - 0.15),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '${(_zoom * 100).round()}%',
                style: TextStyle(
                  fontSize: 12,
                  color: ThemeColors.textSecondary(context),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                tooltip: '放大',
                onPressed: _zoom >= 1.6 ? null : () => _setZoom(_zoom + 0.15),
                icon: const Icon(Icons.add_circle_outline),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                tooltip: '重置缩放',
                onPressed: () => _setZoom(1.0),
                icon: const Icon(Icons.center_focus_strong_outlined),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, constraints) => InteractiveViewer(
              transformationController: _transformCtrl,
              constrained: false,
              minScale: 0.45,
              maxScale: 1.8,
              boundaryMargin: const EdgeInsets.all(160),
              onInteractionEnd: (_) {
                final scale = _transformCtrl.value.getMaxScaleOnAxis();
                if ((scale - _zoom).abs() > 0.02 && mounted) {
                  setState(() => _zoom = scale.clamp(0.45, 1.8));
                }
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth,
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildSequentialChain(context, root),
                      if (!_chainEndsWithEndNode(root)) ...[
                        _buildConnector(context),
                        _buildEndCard(context, isEnded),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FlowBranchLinePainter extends CustomPainter {
  const _FlowBranchLinePainter({
    required this.branchCount,
    required this.cardWidth,
    required this.gap,
    required this.color,
    required this.isSplit,
  });

  final int branchCount;
  final double cardWidth;
  final double gap;
  final Color color;
  final bool isSplit;

  @override
  void paint(Canvas canvas, Size size) {
    if (branchCount <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final midY = size.height / 2;
    final centerX = size.width / 2;

    if (isSplit) {
      canvas.drawLine(Offset(centerX, 0), Offset(centerX, midY), paint);
    } else {
      canvas.drawLine(
          Offset(centerX, midY), Offset(centerX, size.height), paint);
    }

    if (branchCount > 1) {
      final firstX = cardWidth / 2;
      final lastX =
          (branchCount - 1) * (cardWidth + gap) + cardWidth / 2;
      canvas.drawLine(Offset(firstX, midY), Offset(lastX, midY), paint);
    }

    for (var i = 0; i < branchCount; i++) {
      final bx = i * (cardWidth + gap) + cardWidth / 2;
      if (isSplit) {
        canvas.drawLine(Offset(bx, midY), Offset(bx, size.height), paint);
      } else {
        canvas.drawLine(Offset(bx, 0), Offset(bx, midY), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FlowBranchLinePainter oldDelegate) {
    return oldDelegate.branchCount != branchCount ||
        oldDelegate.color != color ||
        oldDelegate.isSplit != isSplit;
  }
}

class _AiReviewSheet extends ConsumerStatefulWidget {
  const _AiReviewSheet({
    required this.instanceId,
    this.taskId,
    required this.canAdopt,
    required this.onAdoptComment,
  });

  final String instanceId;
  final String? taskId;
  final bool canAdopt;
  final ValueChanged<String> onAdoptComment;

  @override
  ConsumerState<_AiReviewSheet> createState() => _AiReviewSheetState();
}

class _AiReviewSheetState extends ConsumerState<_AiReviewSheet> {
  late final Future<BpmAiReviewResult> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(bpmApiClientProvider).fetchAiReviewSummary(
          instanceId: widget.instanceId,
          taskId: widget.taskId,
        );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: FutureBuilder<BpmAiReviewResult>(
          future: _future,
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 180,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('AI 正在分析表单内容与风险点...'),
                    ],
                  ),
                ),
              );
            }
            if (snap.hasError || !(snap.data?.success ?? false)) {
              return SizedBox(
                height: 160,
                child: Center(
                  child: Text(
                    snap.data?.errorMessage ?? 'AI 审单暂不可用：${snap.error ?? ''}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final res = snap.data!;
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFF4F46E5)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'AI 智能审单摘要',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (res.riskLevel != null)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text('风险：${res.riskLevel}'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (res.summary != null && res.summary!.isNotEmpty)
                    Text(res.summary!, style: const TextStyle(height: 1.5)),
                  if (res.riskPoints.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text('关注/风险点',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    ...res.riskPoints.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $p',
                            style: const TextStyle(fontSize: 13)),
                      ),
                    ),
                  ],
                  if (res.suggestedComment != null &&
                      res.suggestedComment!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('建议审批意见：${res.suggestedComment}'),
                    ),
                    if (widget.canAdopt) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () =>
                              widget.onAdoptComment(res.suggestedComment!),
                          child: const Text('采纳建议意见'),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
