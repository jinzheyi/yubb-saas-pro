import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';

class BpmActionBar extends StatelessWidget {
  const BpmActionBar({
    super.key,
    required this.detail,
    required this.busy,
    required this.onConsent,
    required this.onReject,
    required this.onTransfer,
    required this.onRollback,
    required this.onRevoke,
  });

  final BpmApprovalDetail detail;
  final bool busy;
  final VoidCallback onConsent;
  final VoidCallback onReject;
  final VoidCallback onTransfer;
  final VoidCallback onRollback;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    if (!detail.canApprove && !detail.canRevoke) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Row(
          children: [
            if (detail.canRevoke && !detail.canApprove)
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onRevoke,
                  child: const Text('撤销申请'),
                ),
              ),
            if (detail.canApprove) ...[
              PopupMenuButton<String>(
                enabled: !busy,
                onSelected: (value) {
                  if (value == 'transfer') onTransfer();
                  if (value == 'rollback') onRollback();
                  if (value == 'revoke') onRevoke();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'transfer', child: Text('转办')),
                  if (detail.rollbackNodes.isNotEmpty)
                    const PopupMenuItem(value: 'rollback', child: Text('退回')),
                  if (detail.canRevoke)
                    const PopupMenuItem(value: 'revoke', child: Text('撤销')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('更多'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                  ),
                  onPressed: busy ? null : onReject,
                  child: const Text('拒绝'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: busy ? null : onConsent,
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('同意'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
