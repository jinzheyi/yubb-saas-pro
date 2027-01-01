import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_launch_route_engine.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_hybrid_form_renderer.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_org_picker_helper.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';

/// 发起审批表单页（1:1 对齐 Web `ItemDrawer.vue` 全流程：完整表单 Schema + 发起节点字段权限 + 条件分支与全量审批路线 + 自选人/抄送人）
class BpmStartFormPage extends ConsumerStatefulWidget {
  const BpmStartFormPage({
    super.key,
    required this.process,
  });

  final BpmProcessItem process;

  @override
  ConsumerState<BpmStartFormPage> createState() => _BpmStartFormPageState();
}

class _BpmStartFormPageState extends ConsumerState<BpmStartFormPage> {
  final Map<String, dynamic> _formData = <String, dynamic>{};
  final BpmHybridFormController _formController = BpmHybridFormController();
  final Map<String, String> _selectedConditionKeys = <String, String>{};
  final Map<String, List<BpmLaunchPerson>> _userPickedAssignees =
      <String, List<BpmLaunchPerson>>{};
  late final TextEditingController _titleCtrl;
  bool _urgent = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // 1:1 对齐 Web `ItemDrawer.vue`：标题默认留空，未填写时由后端按「流程模型名称-发起者-发起时间」自动生成
    _titleCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickNodeAssignees(BpmLaunchTimelineNode node) async {
    final cfg = node.assigneeConfig;
    if (cfg == null || cfg.disabled) return;

    if (cfg.candidateAssignees.isNotEmpty) {
      final picked = await _showCandidatePickerSheet(
        title: node.nodeName,
        candidates: cfg.candidateAssignees,
        current: cfg.assignees,
        maxSelected: cfg.maxSelected,
      );
      if (picked != null && mounted) {
        setState(() => _userPickedAssignees[node.nodeKey] = picked);
      }
      return;
    }

    if (cfg.assigneeType == 3) {
      try {
        final roles = await ref.read(bpmApiClientProvider).fetchSimpleRoles();
        if (!mounted) return;
        if (roles.isEmpty) {
          showImSnackBar(context, '暂无可选角色');
          return;
        }
        final picked = await _showCandidatePickerSheet(
          title: '${node.nodeName}（角色）',
          candidates: roles,
          current: cfg.assignees,
          maxSelected: cfg.maxSelected,
        );
        if (picked != null && mounted) {
          setState(() => _userPickedAssignees[node.nodeKey] = picked);
        }
      } catch (e) {
        if (mounted && !imIsAuthExpiredError(e)) {
          showImSnackBar(context, imFriendlyErrorMessage(e));
        }
      }
      return;
    }

    final contacts = await pickOrgContacts(
      context,
      ref,
      maxCount: cfg.maxSelected,
    );
    if (!mounted) return;
    if (contacts.isNotEmpty) {
      setState(() {
        _userPickedAssignees[node.nodeKey] = contacts
            .map((e) => BpmLaunchPerson(id: e.id, name: e.name))
            .toList();
      });
    }
  }

  Future<List<BpmLaunchPerson>?> _showCandidatePickerSheet({
    required String title,
    required List<BpmLaunchPerson> candidates,
    required List<BpmLaunchPerson> current,
    int? maxSelected,
  }) {
    final selectedIds = current.map((e) => e.id).toSet();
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
            height: MediaQuery.sizeOf(ctx).height * 0.6,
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
                        style: TextButton.styleFrom(
                          foregroundColor: ImBrandColors.primary,
                        ),
                        child: const Text(
                          '确定',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 0.6,
                  thickness: 0.6,
                  color: ThemeColors.divider(ctx).withValues(alpha: 0.8),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 0.6,
                      thickness: 0.6,
                      indent: 16,
                      color: ThemeColors.divider(ctx).withValues(alpha: 0.6),
                    ),
                    itemBuilder: (_, i) {
                      final person = candidates[i];
                      final checked = selectedIds.contains(person.id);
                      return ListTile(
                        leading: AppAvatar(
                          name: person.name,
                          avatarUrl: person.avatar,
                          seed: person.id,
                          size: 36,
                          borderRadius: 8,
                        ),
                        title: Text(
                          person.name,
                          style: TextStyle(
                            fontSize: 15,
                            color: ThemeColors.textPrimary(ctx),
                          ),
                        ),
                        trailing: SyCheckBox(
                          checked: checked,
                          circular: maxSelected == 1,
                          onChanged: (_) {
                            setModalState(() {
                              if (checked) {
                                selectedIds.remove(person.id);
                              } else {
                                if (maxSelected == 1) {
                                  selectedIds.clear();
                                }
                                selectedIds.add(person.id);
                              }
                            });
                          },
                        ),
                        onTap: () {
                          setModalState(() {
                            if (checked) {
                              selectedIds.remove(person.id);
                            } else {
                              if (maxSelected == 1) {
                                selectedIds.clear();
                              }
                              selectedIds.add(person.id);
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

  Future<void> _showTimelineSheet(BuildContext context, String? modelJson) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final parsed = BpmLaunchRouteEngine.parseModelContent(modelJson);
          final nodes = BpmLaunchRouteEngine.buildTimeline(
            rootNode: parsed.rootNode,
            selectedConditionKeys: _selectedConditionKeys,
            userPickedAssignees: _userPickedAssignees,
          );
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.72,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '审批流程（${nodes.length} 个节点）',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ThemeColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 0.6,
                    thickness: 0.6,
                    color: ThemeColors.divider(ctx).withValues(alpha: 0.8),
                  ),
                  Expanded(
                    child: nodes.isEmpty
                        ? Center(
                            child: Text(
                              '由流程规则自动流转',
                              style: TextStyle(
                                fontSize: 13,
                                color: ThemeColors.textSecondary(ctx),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: nodes.length,
                            itemBuilder: (_, index) {
                              final node = nodes[index];
                              return _LaunchTimelineItem(
                                node: node,
                                isLast: index == nodes.length - 1,
                                onSelectCondition: (branchKey) {
                                  setState(() {
                                    _selectedConditionKeys[node.nodeKey] =
                                        branchKey;
                                  });
                                  setSheetState(() {});
                                },
                                onPickAssignee: () async {
                                  await _pickNodeAssignees(node);
                                  if (ctx.mounted) setSheetState(() {});
                                },
                              );
                            },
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

  Future<void> _submit({
    required bool saveAsDraft,
    required String? schemaJson,
    required BpmParsedLaunchModel parsedModel,
    required List<BpmLaunchTimelineNode> timeline,
  }) async {
    if (_submitting) return;
    Map<String, dynamic> submitFormData = Map<String, dynamic>.from(_formData);
    if (saveAsDraft) {
      if (_formController.isWebViewActive) {
        final exported = await _formController.exportData();
        if (exported.isNotEmpty) submitFormData = exported;
      }
    } else {
      final res = await _formController.validateAndExport();
      if (!mounted) return;
      if (!res.valid) {
        showImSnackBar(context, res.message ?? '请检查表单填写内容');
        return;
      }
      if (res.formData.isNotEmpty) submitFormData = res.formData;
      final assigneeErr = BpmLaunchRouteEngine.validateBeforeSubmit(
        processFormJson: null,
        formData: submitFormData,
        startFormPermissions: const [],
        timeline: timeline,
      );
      if (assigneeErr != null) {
        showImSnackBar(context, assigneeErr);
        return;
      }
    }

    setState(() => _submitting = true);
    try {
      final assigneeMap = BpmLaunchRouteEngine.buildSubmitAssigneeMap(timeline);
      if (!saveAsDraft) {
        try {
          final nextNodes = await ref.read(bpmApiClientProvider).fetchNextNodes(
                processId: widget.process.id,
                formData: submitFormData,
              );
          if (!mounted) return;
          for (final next in nextNodes) {
            if (!next.needSelfSelect) continue;
            final existing = assigneeMap[next.nodeKey];
            final hasPicked = existing is Map &&
                existing['assigneeList'] is List &&
                (existing['assigneeList'] as List).isNotEmpty;
            if (hasPicked) continue;
            final candidates = next.candidates.isNotEmpty
                ? next.candidates
                : (next.selectMode == 3
                    ? await ref.read(bpmApiClientProvider).fetchSimpleRoles()
                    : (await pickOrgContacts(context, ref))
                        .map((e) => BpmLaunchPerson(id: e.id, name: e.name))
                        .toList());
            if (!mounted) return;
            List<BpmLaunchPerson>? picked;
            if (next.candidates.isNotEmpty || next.selectMode == 3) {
              picked = await _showCandidatePickerSheet(
                title: next.nodeName,
                candidates: candidates,
                current: const [],
              );
            } else {
              picked = candidates;
            }
            if (picked == null || picked.isEmpty) {
              if (!mounted) return;
              showImSnackBar(context, '请先为「${next.nodeName}」选择处理人');
              return;
            }
            assigneeMap[next.nodeKey] = {
              'assigneeList': picked.map((e) => e.toJson()).toList(),
              'type': next.selectMode == 3 ? 1 : 0,
            };
          }
        } catch (_) {
          // 预览接口异常时不阻断主提交流程
        }
      }

      await ref.read(bpmApiClientProvider).launchProcess(
            processId: widget.process.id,
            processName: widget.process.name,
            title: _titleCtrl.text.trim(),
            urgent: _urgent,
            saveAsDraft: saveAsDraft,
            formData: submitFormData,
            originalProcessFormJson: schemaJson,
            assigneeMap: assigneeMap.isNotEmpty ? assigneeMap : null,
          );

      ref.invalidate(bpmPendingCountProvider);
      ref.invalidate(bpmLaunchOverviewProvider);
      unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
      ref.read(badgeServiceProvider.notifier).forceRefresh();
      unawaited(
        ref
            .read(badgeServiceProvider.notifier)
            .initBadgeData(ref.read(dioProvider)),
      );

      if (!mounted) return;
      showImSnackBar(context, saveAsDraft ? '已暂存到草稿箱' : '已提交审批');
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      if (!imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(bpmLaunchDetailProvider(widget.process.id));

    return detailAsync.when(
      loading: () => Scaffold(
        backgroundColor: ThemeColors.scaffoldBg(context),
        appBar: ImSubPageAppBar(title: widget.process.name),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) {
        if ((widget.process.formContent != null &&
                widget.process.formContent!.isNotEmpty) ||
            (widget.process.modelContent != null &&
                widget.process.modelContent!.isNotEmpty)) {
          return _buildScaffold(
            schemaJson: widget.process.formContent,
            modelJson: widget.process.modelContent,
          );
        }
        return Scaffold(
          backgroundColor: ThemeColors.scaffoldBg(context),
          appBar: ImSubPageAppBar(title: widget.process.name),
          body: ImPageStateView.error(
            error: err,
            onRetry: () =>
                ref.invalidate(bpmLaunchDetailProvider(widget.process.id)),
          ),
        );
      },
      data: (fullProcess) => _buildScaffold(
        schemaJson: fullProcess.formContent ?? widget.process.formContent,
        modelJson: fullProcess.modelContent ?? widget.process.modelContent,
      ),
    );
  }

  Widget _buildScaffold({
    required String? schemaJson,
    required String? modelJson,
  }) {
    final parsedModel = BpmLaunchRouteEngine.parseModelContent(modelJson);
    final timeline = BpmLaunchRouteEngine.buildTimeline(
      rootNode: parsedModel.rootNode,
      selectedConditionKeys: _selectedConditionKeys,
      userPickedAssignees: _userPickedAssignees,
    );

    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(
        title: widget.process.name,
        actions: [
          TextButton.icon(
            onPressed: () => _showTimelineSheet(context, modelJson),
            icon: const Icon(Icons.account_tree_outlined, size: 16),
            label: Text('审批流程 (${timeline.length})'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 10, bottom: 28),
        children: [
          ImGroupedSection(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 76,
                      child: Text(
                        '审批标题',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: ThemeColors.textPrimary(context),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _titleCtrl,
                        maxLength: 100,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 15,
                          color: ThemeColors.textPrimary(context),
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '留空默认：${widget.process.name}-发起者-时间',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: ThemeColors.emptyText(context),
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ImListRow(
                title: '加急审批',
                showChevron: false,
                trailing: Switch.adaptive(
                  value: _urgent,
                  activeTrackColor: ImBrandColors.danger,
                  onChanged: (v) => setState(() => _urgent = v),
                ),
              ),
              ImListRow(
                title: '审批流程',
                trailing: Text(
                  timeline.isEmpty ? '自动流转' : '${timeline.length} 个节点',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: ThemeColors.textSecondary(context),
                  ),
                ),
                onTap: () => _showTimelineSheet(context, modelJson),
              ),
            ],
          ),
          ImGroupedSection(
            header: '${widget.process.name}表单',
            showDividers: false,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: BpmHybridFormRenderer(
                  controller: _formController,
                  formConfigJson: schemaJson,
                  formData: _formData,
                  fieldPermissions: parsedModel.startFormPermissions.isNotEmpty
                      ? parsedModel.startFormPermissions
                      : null,
                  onChanged: (key, value) {
                    setState(() => _formData[key] = value);
                  },
                  onFormDataChanged: (data) {
                    _formData.addAll(data);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: ImBottomActionBar(
        child: Row(
          children: [
            Expanded(
              child: ImSoftButton(
                label: '存草稿',
                onPressed: _submitting
                    ? null
                    : () => _submit(
                          saveAsDraft: true,
                          schemaJson: schemaJson,
                          parsedModel: parsedModel,
                          timeline: timeline,
                        ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ImPrimaryButton(
                label: '提交审批',
                loading: _submitting,
                onPressed: _submitting
                    ? null
                    : () => _submit(
                          saveAsDraft: false,
                          schemaJson: schemaJson,
                          parsedModel: parsedModel,
                          timeline: timeline,
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LaunchTimelineItem extends StatelessWidget {
  const _LaunchTimelineItem({
    required this.node,
    required this.isLast,
    required this.onSelectCondition,
    required this.onPickAssignee,
  });

  final BpmLaunchTimelineNode node;
  final bool isLast;
  final ValueChanged<String> onSelectCondition;
  final VoidCallback onPickAssignee;

  @override
  Widget build(BuildContext context) {
    final dotColor = switch (node.nodeType) {
      2 => ImBrandColors.success,
      4 => ImBrandColors.warning,
      5 => const Color(0xFF8B5CF6),
      _ => ImBrandColors.primary,
    };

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
                    color: dotColor,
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
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: _buildNodeContent(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNodeContent(BuildContext context) {
    if (node.isConditionBranch) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '条件分支',
            style: TextStyle(
              fontSize: 12.5,
              color: ThemeColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: node.conditionBranches!.map((branch) {
              final selected = branch.nodeKey == node.selectedConditionKey;
              return GestureDetector(
                onTap: () => onSelectCondition(branch.nodeKey),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: selected
                        ? ImBrandColors.primary.withValues(alpha: 0.12)
                        : ThemeColors.surfaceDim(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected
                          ? ImBrandColors.primary.withValues(alpha: 0.35)
                          : ThemeColors.divider(context).withValues(alpha: 0.7),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    branch.nodeName,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected
                          ? ImBrandColors.textColor(
                              context,
                              ImBrandColors.primary,
                            )
                          : ThemeColors.textSecondary(context),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    final cfg = node.assigneeConfig;
    final typeLabel = switch (node.nodeType) {
      2 => '抄送',
      5 => '子流程',
      6 => '等待',
      7 => '触发器',
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                node.nodeName,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
            ),
            if (typeLabel != null)
              ImStatusBadge(
                label: typeLabel,
                color: node.nodeType == 2
                    ? ImBrandColors.success
                    : ImBrandColors.primary,
              ),
          ],
        ),
        if (node.nodeType == 5 &&
            node.callProcessName != null &&
            node.callProcessName!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '调用子流程：${node.callProcessName}',
            style: TextStyle(
              fontSize: 12.5,
              color: ThemeColors.textSecondary(context),
            ),
          ),
        ] else if (cfg != null) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final person in cfg.assignees)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: ThemeColors.surfaceDim(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (cfg.assigneeType == 3)
                        Icon(
                          Icons.badge_outlined,
                          size: 14,
                          color: ThemeColors.textSecondary(context),
                        )
                      else
                        AppAvatar(
                          name: person.name,
                          avatarUrl: person.avatar,
                          seed: person.id,
                          size: 20,
                          borderRadius: 10,
                          fontSize: 10,
                        ),
                      const SizedBox(width: 6),
                      Text(
                        person.name,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ThemeColors.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              if (!cfg.disabled)
                GestureDetector(
                  onTap: onPickAssignee,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: ImBrandColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      cfg.assignees.isEmpty
                          ? (cfg.assigneeType == 3 ? '+ 选择角色' : '+ 选择人员')
                          : '调整',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: ImBrandColors.textColor(
                          context,
                          ImBrandColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              if (cfg.disabled && cfg.assignees.isEmpty)
                Text(
                  '由流程规则自动分配',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: ThemeColors.textSecondary(context),
                  ),
                ),
            ],
          ),
        ] else if (node.assigneeDesc != null &&
            node.assigneeDesc!.isNotEmpty) ...[
          const SizedBox(height: 6),
          ImStatusBadge(
            label: node.assigneeDesc!,
            color: ImBrandColors.primary,
          ),
        ],
      ],
    );
  }
}
