import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

/// 严格对齐 Web `approvalDetailItem.vue` 权限矩阵的企业级吸底操作栏
class BpmActionBar extends StatelessWidget {
  const BpmActionBar({
    super.key,
    required this.detail,
    required this.busy,
    required this.onConsent,
    required this.onResubmit,
    required this.onRefuse,
    required this.onRejection,
    required this.onTransfer,
    required this.onJump,
    required this.onAddSign,
    required this.onRemoveActor,
    required this.onCarbonCopy,
    required this.onComment,
    required this.onUrge,
    required this.onRevoke,
    required this.onReclaim,
    required this.onDelete,
    this.onSaveDraft,
  });

  final BpmApprovalDetail detail;
  final bool busy;
  final VoidCallback onConsent;
  final VoidCallback onResubmit;
  final VoidCallback onRefuse;
  final VoidCallback onRejection;
  final VoidCallback onTransfer;
  final VoidCallback onJump;
  final VoidCallback onAddSign;
  final VoidCallback onRemoveActor;
  final VoidCallback onCarbonCopy;
  final VoidCallback onComment;
  final VoidCallback onUrge;
  final VoidCallback onRevoke;
  final VoidCallback onReclaim;
  final VoidCallback onDelete;
  final VoidCallback? onSaveDraft;

  List<_SheetAction> _buildMoreActions() {
    return [
      if (detail.allowCc)
        _SheetAction('手动抄送', Icons.send_outlined, onCarbonCopy),
      if (detail.canApprove && detail.allowTransfer)
        _SheetAction('转办', Icons.swap_horiz_rounded, onTransfer),
      if (detail.canApprove && detail.allowRollback)
        _SheetAction('退回指定节点', Icons.undo_rounded, onJump),
      if (detail.canApprove && detail.allowAppendNode)
        _SheetAction('加签', Icons.person_add_alt_1_outlined, onAddSign),
      if (detail.canApprove && detail.allowAppendNode)
        _SheetAction('减签', Icons.person_remove_outlined, onRemoveActor),
      if (detail.isRunning &&
          (detail.canApprove || detail.isReturnedToInitiator || detail.allowReclaim))
        _SheetAction('发表评论', Icons.chat_bubble_outline_rounded, onComment),
      if (detail.isRunning &&
          !detail.isReturnedToInitiator &&
          detail.allowReclaim)
        _SheetAction('催办', Icons.notifications_active_outlined, onUrge),
      if (detail.isRunning &&
          detail.reclaimTaskId != null &&
          detail.reclaimTaskId!.isNotEmpty)
        _SheetAction('收回任务', Icons.settings_backup_restore_rounded, onReclaim),
      if (detail.isRunning &&
          !detail.isReturnedToInitiator &&
          detail.allowReclaim)
        _SheetAction('撤销申请', Icons.cancel_outlined, onRevoke),
    ];
  }

  void _openMoreSheet(BuildContext context, List<_SheetAction> actions) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: ThemeColors.divider(ctx),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: actions.length,
                separatorBuilder: (_, _) => Divider(
                  height: 0.5,
                  thickness: 0.5,
                  indent: 52,
                  color: ThemeColors.divider(ctx).withValues(alpha: 0.65),
                ),
                itemBuilder: (_, index) {
                  final item = actions[index];
                  final color = ThemeColors.textPrimary(ctx);
                  return ListTile(
                    leading: Icon(item.icon, size: 20, color: color),
                    title: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: color,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      item.onTap();
                    },
                  );
                },
              ),
            ),
            Divider(
              height: 0.5,
              thickness: 0.5,
              color: ThemeColors.divider(ctx).withValues(alpha: 0.65),
            ),
            ListTile(
              title: Text(
                '取消',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: ThemeColors.textSecondary(ctx),
                ),
              ),
              onTap: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final moreActions = _buildMoreActions();

    return ImBottomActionBar(
      child: Row(
        children: [
          if (moreActions.isNotEmpty) ...[
            Semantics(
              button: true,
              enabled: !busy,
              label: '更多操作',
              child: InkWell(
                onTap: busy ? null : () => _openMoreSheet(context, moreActions),
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.more_horiz_rounded,
                        size: 20,
                        color: ThemeColors.textSecondary(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '更多',
                        style: TextStyle(
                          fontSize: 11,
                          color: ThemeColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (detail.isDraft) ...[
            Expanded(
              child: ImSoftButton(
                label: '删除',
                foregroundColor:
                    ImBrandColors.textColor(context, ImBrandColors.danger),
                backgroundColor: ImBrandColors.danger.withValues(alpha: 0.1),
                onPressed: busy ? null : onDelete,
              ),
            ),
            if (onSaveDraft != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: ImSoftButton(
                  label: '存草稿',
                  onPressed: busy ? null : onSaveDraft,
                ),
              ),
            ],
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: ImPrimaryButton(
                label: '发起审批',
                loading: busy,
                onPressed: busy ? null : onResubmit,
              ),
            ),
          ] else if (detail.isReturnedToInitiator) ...[
            if (detail.allowDelete) ...[
              Expanded(
                child: ImSoftButton(
                  label: '删除',
                  foregroundColor:
                      ImBrandColors.textColor(context, ImBrandColors.danger),
                  backgroundColor: ImBrandColors.danger.withValues(alpha: 0.1),
                  onPressed: busy ? null : onDelete,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: ImPrimaryButton(
                label: '重新提交',
                loading: busy,
                onPressed: busy ? null : onResubmit,
              ),
            ),
          ] else if (detail.canApprove) ...[
            if (detail.allowRejection) ...[
              Expanded(
                child: ImSoftButton(
                  label: '驳回',
                  foregroundColor:
                      ImBrandColors.textColor(context, ImBrandColors.warning),
                  backgroundColor: ImBrandColors.warning.withValues(alpha: 0.12),
                  onPressed: busy ? null : onRejection,
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (detail.allowRefuse) ...[
              Expanded(
                child: ImSoftButton(
                  label: '拒绝',
                  foregroundColor:
                      ImBrandColors.textColor(context, ImBrandColors.danger),
                  backgroundColor: ImBrandColors.danger.withValues(alpha: 0.1),
                  onPressed: busy ? null : onRefuse,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              flex: 2,
              child: ImPrimaryButton(
                label: '同意',
                loading: busy,
                onPressed: busy ? null : onConsent,
              ),
            ),
          ] else if (detail.isRunning && detail.allowReclaim) ...[
            Expanded(
              child: ImSoftButton(
                label: '撤销申请',
                onPressed: busy ? null : onRevoke,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ImPrimaryButton(
                label: '催办',
                loading: busy,
                onPressed: busy ? null : onUrge,
              ),
            ),
          ] else ...[
            Expanded(
              child: ImSoftButton(
                label: '发表评论',
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: busy ? null : onComment,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SheetAction {
  const _SheetAction(
    this.label,
    this.icon,
    this.onTap,
  );

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}
