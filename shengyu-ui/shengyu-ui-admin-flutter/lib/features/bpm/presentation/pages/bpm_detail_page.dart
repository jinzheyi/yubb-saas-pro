import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_action_bar.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_dynamic_form.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_timeline.dart';

class BpmDetailPage extends ConsumerStatefulWidget {
  const BpmDetailPage({
    super.key,
    required this.instanceId,
    this.taskId,
  });

  final String instanceId;
  final String? taskId;

  @override
  ConsumerState<BpmDetailPage> createState() => _BpmDetailPageState();
}

class _BpmDetailPageState extends ConsumerState<BpmDetailPage> {
  bool _busy = false;

  BpmDetailArgs get _args => (instanceId: widget.instanceId, taskId: widget.taskId);

  Future<String?> _promptOpinion({
    required String title,
    required String hint,
    bool requiredField = false,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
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
              final text = controller.text.trim();
              if (requiredField && text.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('请填写审批意见')),
                );
                return;
              }
              Navigator.of(ctx).pop(text);
            },
            child: const Text('确认'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _runAction(Future<bool> Function() action, String successMessage) async {
    setState(() => _busy = true);
    try {
      await action();
      ref.invalidate(bpmApprovalDetailProvider(_args));
      ref.invalidate(bpmPendingCountProvider);
      for (final tab in BpmTabKind.values) {
        ref.invalidate(bpmTaskListProvider(tab));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('操作失败: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _handleConsent(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    final opinion = await _promptOpinion(
      title: '同意审批',
      hint: '审批意见（选填）',
    );
    if (opinion == null) return;
    await _runAction(
      () => ref.read(bpmApiClientProvider).consentTask(
            taskId: taskId,
            opinion: opinion,
            formData: detail.formData,
          ),
      '已同意',
    );
  }

  Future<void> _handleReject(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    final opinion = await _promptOpinion(
      title: '拒绝审批',
      hint: '请输入拒绝原因（必填）',
      requiredField: true,
    );
    if (opinion == null) return;
    await _runAction(
      () => ref.read(bpmApiClientProvider).rejectTask(
            taskId: taskId,
            opinion: opinion,
          ),
      '已拒绝',
    );
  }

  Future<void> _handleTransfer(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty) return;
    final idController = TextEditingController();
    final nameController = TextEditingController();
    final opinionController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('转办任务'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: idController,
              decoration: const InputDecoration(
                labelText: '接收人用户 ID *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: '接收人姓名 *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: opinionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: '转办说明（选填）',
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
            onPressed: () {
              if (idController.text.trim().isEmpty || nameController.text.trim().isEmpty) {
                return;
              }
              Navigator.of(ctx).pop(true);
            },
            child: const Text('确认转办'),
          ),
        ],
      ),
    );
    final assigneeId = idController.text.trim();
    final assigneeName = nameController.text.trim();
    final opinion = opinionController.text.trim();
    idController.dispose();
    nameController.dispose();
    opinionController.dispose();
    if (confirmed != true) return;
    await _runAction(
      () => ref.read(bpmApiClientProvider).transferTask(
            taskId: taskId,
            assigneeId: assigneeId,
            assigneeName: assigneeName,
            opinion: opinion,
          ),
      '转办成功',
    );
  }

  Future<void> _handleRollback(BpmApprovalDetail detail) async {
    final taskId = detail.taskId;
    if (taskId == null || taskId.isEmpty || detail.rollbackNodes.isEmpty) return;
    String selectedKey = detail.rollbackNodes.first.nodeKey;
    final opinionController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('退回节点'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedKey,
                decoration: const InputDecoration(
                  labelText: '目标节点',
                  border: OutlineInputBorder(),
                ),
                items: detail.rollbackNodes
                    .map(
                      (node) => DropdownMenuItem<String>(
                        value: node.nodeKey,
                        child: Text(node.nodeName),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setModalState(() => selectedKey = val);
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: opinionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: '退回说明（选填）',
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
    final opinion = opinionController.text.trim();
    opinionController.dispose();
    if (confirmed != true) return;
    await _runAction(
      () => ref.read(bpmApiClientProvider).rollbackTask(
            taskId: taskId,
            nodeKey: selectedKey,
            opinion: opinion,
          ),
      '已退回',
    );
  }

  Future<void> _handleRevoke(BpmApprovalDetail detail) async {
    final opinion = await _promptOpinion(
      title: '撤销申请',
      hint: '撤销原因（选填）',
    );
    if (opinion == null) return;
    await _runAction(
      () => ref.read(bpmApiClientProvider).revokeInstance(
            instanceId: detail.instanceId,
            opinion: opinion,
          ),
      '已撤销',
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(bpmApprovalDetailProvider(_args));

    return detailAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('审批详情')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('审批详情')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('加载详情失败: $err'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(bpmApprovalDetailProvider(_args)),
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      ),
      data: (detail) => Scaffold(
        appBar: AppBar(title: Text(detail.processName)),
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(bpmApprovalDetailProvider(_args));
            await ref.read(bpmApprovalDetailProvider(_args).future);
          },
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.processName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      if (detail.applicantName != null && detail.applicantName!.isNotEmpty)
                        Text('发起人：${detail.applicantName}'),
                      if (detail.createTime != null && detail.createTime!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '发起时间：${detail.createTime}',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '表单内容',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const Divider(height: 20),
                      BpmDynamicForm(
                        formConfigJson: detail.formConfigJson,
                        formData: detail.formData,
                        readOnly: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '审批流转',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const Divider(height: 20),
                      BpmTimeline(records: detail.historyRecords),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BpmActionBar(
          detail: detail,
          busy: _busy,
          onConsent: () => _handleConsent(detail),
          onReject: () => _handleReject(detail),
          onTransfer: () => _handleTransfer(detail),
          onRollback: () => _handleRollback(detail),
          onRevoke: () => _handleRevoke(detail),
        ),
      ),
    );
  }
}
