import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';

class BpmDelegationPage extends ConsumerStatefulWidget {
  const BpmDelegationPage({super.key});

  @override
  ConsumerState<BpmDelegationPage> createState() => _BpmDelegationPageState();
}

class _BpmDelegationPageState extends ConsumerState<BpmDelegationPage> {
  final _assigneeIdCtrl = TextEditingController();
  final _assigneeNameCtrl = TextEditingController();
  final _remarkCtrl = TextEditingController();
  bool _enabled = false;
  String? _configId;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _assigneeIdCtrl.dispose();
    _assigneeNameCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  void _syncFromConfig(BpmTransferConfig? cfg) {
    if (_initialized) return;
    _initialized = true;
    if (cfg == null) return;
    _configId = cfg.id;
    _enabled = cfg.enabled;
    _assigneeIdCtrl.text = cfg.assigneeId ?? '';
    _assigneeNameCtrl.text = cfg.assigneeName ?? '';
    _remarkCtrl.text = cfg.remark ?? '';
  }

  Future<void> _save() async {
    if (_enabled &&
        (_assigneeIdCtrl.text.trim().isEmpty || _assigneeNameCtrl.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('开启自动转办时请填写受托人 ID 与姓名')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(bpmApiClientProvider).saveMyTransferConfig(
            BpmTransferConfig(
              id: _configId,
              enabled: _enabled,
              assigneeId: _assigneeIdCtrl.text.trim(),
              assigneeName: _assigneeNameCtrl.text.trim(),
              remark: _remarkCtrl.text.trim(),
            ),
          );
      ref.invalidate(bpmTransferConfigProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('转办配置已保存')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存失败: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncConfig = ref.watch(bpmTransferConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('审批转办配置')),
      body: asyncConfig.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('加载转办配置失败: $err'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(bpmTransferConfigProvider),
                child: const Text('重试'),
              ),
            ],
          ),
        ),
        data: (cfg) {
          _syncFromConfig(cfg);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('开启自动转办'),
                        subtitle: const Text('开启后，新分配给我的审批任务将自动转交受托人处理'),
                        value: _enabled,
                        onChanged: (v) => setState(() => _enabled = v),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _assigneeIdCtrl,
                        decoration: const InputDecoration(
                          labelText: '受托人用户 ID',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _assigneeNameCtrl,
                        decoration: const InputDecoration(
                          labelText: '受托人姓名',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _remarkCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: '备注说明（选填）',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('保存配置'),
          ),
        ),
      ),
    );
  }
}
