import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_org_picker_helper.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

/// 个人工作委托配置页（对齐 SettingsPage 通栏白底分组规范）
class BpmDelegationPage extends ConsumerStatefulWidget {
  const BpmDelegationPage({super.key});

  @override
  ConsumerState<BpmDelegationPage> createState() => _BpmDelegationPageState();
}

class _BpmDelegationPageState extends ConsumerState<BpmDelegationPage> {
  String? _configId;
  bool _enabled = true;
  String? _transferId;
  String? _transferName;
  String? _beginTime;
  String? _endTime;
  final Set<String> _selectedProcessKeys = {};
  bool _transferExisting = false;
  bool _initialized = false;
  bool _saving = false;

  void _hydrate(BpmTransferConfig? cfg) {
    if (_initialized) return;
    _initialized = true;
    if (cfg == null) return;
    _configId = cfg.id;
    _enabled = cfg.isEnabled;
    _transferId = cfg.transferId;
    _transferName = cfg.transferName;
    _beginTime = cfg.beginTime;
    _endTime = cfg.endTime;
    _selectedProcessKeys
      ..clear()
      ..addAll(cfg.processScopeList);
    _transferExisting = cfg.shouldTransferExisting;
  }

  Future<void> _pickTransferUser() async {
    final picked = await pickOrgContacts(context, ref, maxCount: 1);
    if (picked.isEmpty || !mounted) return;
    setState(() {
      _transferId = picked.first.id;
      _transferName = picked.first.name;
    });
  }

  Future<void> _pickDateTime({required bool isBegin}) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
    );
    if (time == null || !mounted) return;
    final formatted =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00';
    setState(() {
      if (isBegin) {
        _beginTime = formatted;
      } else {
        _endTime = formatted;
      }
    });
  }

  Future<void> _pickProcessScope() async {
    try {
      final categories = await ref.read(bpmLaunchCategoriesProvider.future);
      final allProcesses = <BpmProcessItem>[
        for (final c in categories) ...c.items,
      ];
      if (!mounted) return;
      final temp = Set<String>.from(_selectedProcessKeys);
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: ThemeColors.surface(context),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModalState) => SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * 0.65,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '委托流程范围',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ThemeColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setModalState(temp.clear),
                          child: const Text('全部流程'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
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
                    height: 0.5,
                    thickness: 0.5,
                    color: ThemeColors.divider(ctx).withValues(alpha: 0.7),
                  ),
                  Expanded(
                    child: allProcesses.isEmpty
                        ? ImPageStateView.empty(message: '暂无可选流程')
                        : ListView.separated(
                            itemCount: allProcesses.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 0.5,
                              thickness: 0.5,
                              indent: 16,
                              color: ThemeColors.divider(ctx)
                                  .withValues(alpha: 0.6),
                            ),
                            itemBuilder: (_, i) {
                              final proc = allProcesses[i];
                              final key = proc.processKey ?? proc.id;
                              final checked = temp.contains(key);
                              return CheckboxListTile(
                                value: checked,
                                activeColor: ImBrandColors.primary,
                                title: Text(
                                  proc.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: ThemeColors.textPrimary(ctx),
                                  ),
                                ),
                                onChanged: (v) {
                                  setModalState(() {
                                    if (v == true) {
                                      temp.add(key);
                                    } else {
                                      temp.remove(key);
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
      if (confirmed == true && mounted) {
        setState(() {
          _selectedProcessKeys
            ..clear()
            ..addAll(temp);
        });
      }
    } catch (e) {
      if (mounted && !imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    }
  }

  Future<void> _save() async {
    if (_enabled && (_transferId == null || _transferId!.isEmpty)) {
      showImSnackBar(context, '请先选择受托人');
      return;
    }
    if (_enabled &&
        _beginTime != null &&
        _beginTime!.trim().isNotEmpty &&
        _endTime != null &&
        _endTime!.trim().isNotEmpty) {
      final beginDt = DateTime.tryParse(_beginTime!.replaceFirst(' ', 'T'));
      final endDt = DateTime.tryParse(_endTime!.replaceFirst(' ', 'T'));
      if (beginDt != null && endDt != null && !endDt.isAfter(beginDt)) {
        showImSnackBar(context, '委托结束时间必须晚于开始时间');
        return;
      }
    }
    setState(() => _saving = true);
    try {
      await ref.read(bpmApiClientProvider).saveMyTransferConfig(
            BpmTransferConfig(
              id: _configId,
              enable: _enabled ? 1 : 0,
              transferId: _transferId,
              transferName: _transferName,
              beginTime: _beginTime,
              endTime: _endTime,
              processScope: _selectedProcessKeys.join(','),
              transferExisting: _transferExisting ? 1 : 0,
            ),
          );
      _initialized = false;
      ref.invalidate(bpmTransferConfigProvider);
      if (mounted) {
        showImSnackBar(context, '委托配置已保存');
      }
    } catch (e) {
      if (mounted && !imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(bpmTransferConfigProvider);
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(
        title: '工作委托',
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            style: TextButton.styleFrom(
              foregroundColor: ImBrandColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    '保存',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ImPageStateView.error(
          error: err,
          onRetry: () => ref.invalidate(bpmTransferConfigProvider),
        ),
        data: (cfg) {
          _hydrate(cfg);
          final transferDisplay =
              (_transferName != null && _transferName!.isNotEmpty)
                  ? _transferName!
                  : (_transferId != null && _transferId!.isNotEmpty
                      ? '已选择'
                      : '请选择');
          return ListView(
            padding: const EdgeInsets.only(top: 10, bottom: 28),
            children: [
              ImGroupedSection(
                children: [
                  ImListRow(
                    title: '启用审批委托',
                    subtitle: '生效期内到达的审批任务自动转交受托人',
                    showChevron: false,
                    trailing: Switch.adaptive(
                      value: _enabled,
                      activeTrackColor: ImBrandColors.primary,
                      onChanged: (v) => setState(() => _enabled = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ImGroupedSection(
                children: [
                  ImListRow(
                    title: '受托人',
                    value: transferDisplay,
                    onTap: _pickTransferUser,
                  ),
                  ImListRow(
                    title: '开始时间',
                    value: _beginTime ?? '立即生效',
                    trailing: _beginTime != null
                        ? GestureDetector(
                            onTap: () => setState(() => _beginTime = null),
                            child: Icon(
                              Icons.cancel_rounded,
                              size: 16,
                              color: ThemeColors.emptyText(context),
                            ),
                          )
                        : null,
                    onTap: () => _pickDateTime(isBegin: true),
                  ),
                  ImListRow(
                    title: '结束时间',
                    value: _endTime ?? '长期有效',
                    trailing: _endTime != null
                        ? GestureDetector(
                            onTap: () => setState(() => _endTime = null),
                            child: Icon(
                              Icons.cancel_rounded,
                              size: 16,
                              color: ThemeColors.emptyText(context),
                            ),
                          )
                        : null,
                    onTap: () => _pickDateTime(isBegin: false),
                  ),
                  ImListRow(
                    title: '委托流程范围',
                    value: _selectedProcessKeys.isEmpty
                        ? '全部流程'
                        : '已选 ${_selectedProcessKeys.length} 个流程',
                    onTap: _pickProcessScope,
                  ),
                  ImListRow(
                    title: '同步转交存量待办',
                    subtitle: '将当前名下待审批任务一并转交',
                    showChevron: false,
                    trailing: Switch.adaptive(
                      value: _transferExisting,
                      activeTrackColor: ImBrandColors.primary,
                      onChanged: (v) => setState(() => _transferExisting = v),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
