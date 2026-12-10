import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_dynamic_form.dart';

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
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _formData = {};
  bool _submitting = false;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? true)) {
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(bpmApiClientProvider).launchProcess(
            processId: widget.process.id,
            formData: _formData,
          );
      ref.invalidate(bpmTaskListProvider(BpmTabKind.myApplication));
      ref.invalidate(bpmPendingCountProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('流程发起成功')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('发起失败: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.process.name)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.process.remark != null && widget.process.remark!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  widget.process.remark!,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: BpmDynamicForm(
                  formConfigJson: widget.process.formContent,
                  formData: _formData,
                  onChanged: (key, value) {
                    setState(() {
                      _formData[key] = value;
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('提交审批'),
          ),
        ),
      ),
    );
  }
}
