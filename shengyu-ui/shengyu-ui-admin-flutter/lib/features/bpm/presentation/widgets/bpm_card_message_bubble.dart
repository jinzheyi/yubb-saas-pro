import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/core/responsive/app_breakpoints.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_card_payload.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/message_status_footer.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';

/// 办公助手服务号 & 审批流 CUSTOM(9) 交互式审批卡片气泡
class BpmCardMessageBubble extends ConsumerStatefulWidget {
  const BpmCardMessageBubble({
    super.key,
    required this.message,
    required this.card,
    required this.onRetryMessage,
    this.onLongPressMessage,
    this.onOpenReadReceipt,
    this.enableReadReceiptEntry = false,
    this.showOutgoingStatusFooter = true,
    this.outgoingFooterLabel,
  });

  final Message message;
  final BpmCardPayload card;
  final ValueChanged<Message> onRetryMessage;
  final void Function(Message, Offset globalPosition)? onLongPressMessage;
  final ValueChanged<Message>? onOpenReadReceipt;
  final bool enableReadReceiptEntry;
  final bool showOutgoingStatusFooter;
  final String? outgoingFooterLabel;

  @override
  ConsumerState<BpmCardMessageBubble> createState() =>
      _BpmCardMessageBubbleState();
}

class _BpmCardMessageBubbleState extends ConsumerState<BpmCardMessageBubble> {
  BpmCardPayload? _localOverride;
  bool _submitting = false;

  BpmCardPayload get _effectiveCard {
    final override = _localOverride;
    if (override != null && override.rev >= widget.card.rev) {
      return override;
    }
    return widget.card;
  }

  @override
  void didUpdateWidget(covariant BpmCardMessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.instanceId != widget.card.instanceId ||
        (_localOverride != null && widget.card.rev >= _localOverride!.rev)) {
      _localOverride = null;
    }
  }

  void _openDetail() {
    final card = _effectiveCard;
    if (card.instanceId.isEmpty) return;
    context.push(
      RoutePaths.bpmDetail,
      extra: (instanceId: card.instanceId, taskId: card.taskId),
    );
  }

  Future<void> _handleQuickApprove() async {
    final card = _effectiveCard;
    if (_submitting || !card.canQuickApprove) return;
    setState(() => _submitting = true);
    try {
      await ref.read(bpmApiClientProvider).consentTask(
            taskId: card.taskId!,
            content: '同意',
          );
      if (!mounted) return;
      setState(() {
        _localOverride = card.applyStateUpdate({
          'cardState': 'APPROVED',
          'cardStateText': '已同意',
          'allowQuickApprove': false,
          'rev': card.rev + 1,
        });
      });
      ref.invalidate(bpmPendingCountProvider);
      unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
      ref.read(badgeServiceProvider.notifier).forceRefresh();
      unawaited(
        ref
            .read(badgeServiceProvider.notifier)
            .initBadgeData(ref.read(dioProvider)),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已同意该审批')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('快捷同意失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleQuickRefuse() async {
    final card = _effectiveCard;
    if (_submitting || !card.canQuickApprove) return;
    String? reason;
    final ctrl = TextEditingController();
    try {
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('拒绝审批'),
          content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: '请填写拒绝原因',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () {
                final text = ctrl.text.trim();
                if (text.isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('请填写拒绝原因')),
                  );
                  return;
                }
                Navigator.of(ctx).pop(text);
              },
              child: const Text('确认拒绝'),
            ),
          ],
        ),
      );
    } finally {
      ctrl.dispose();
    }
    if (reason == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      await ref.read(bpmApiClientProvider).refuseTask(
            taskId: card.taskId!,
            content: reason,
          );
      if (!mounted) return;
      setState(() {
        _localOverride = card.applyStateUpdate({
          'cardState': 'REFUSED',
          'cardStateText': '已拒绝',
          'allowQuickApprove': false,
          'rev': card.rev + 1,
        });
      });
      ref.invalidate(bpmPendingCountProvider);
      unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
      ref.read(badgeServiceProvider.notifier).forceRefresh();
      unawaited(
        ref
            .read(badgeServiceProvider.notifier)
            .initBadgeData(ref.read(dioProvider)),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已拒绝该审批')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('快捷拒绝失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Color _accentColor(BpmCardPayload card) {
    if (card.urgent && card.isPending) return const Color(0xFFE5484D);
    return switch (card.cardState) {
      'PENDING' => const Color(0xFF246BFD),
      'APPROVED' => const Color(0xFF10B981),
      'REJECTED' || 'REFUSED' => const Color(0xFFE5484D),
      'URGE' => const Color(0xFFF59E0B),
      'CC' => const Color(0xFF6366F1),
      _ => Colors.blueGrey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final card = _effectiveCard;
    final accent = _accentColor(card);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor = ThemeColors.divider(context).withValues(alpha: 0.6);

    return Column(
      crossAxisAlignment: widget.message.isOutgoing
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onLongPressStart: widget.onLongPressMessage == null
              ? null
              : (details) => widget.onLongPressMessage!(
                    widget.message,
                    details.globalPosition,
                  ),
          child: InkWell(
            onTap: _openDetail,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: context.isWideLayout ? 360 : 286,
              ),
              decoration: BoxDecoration(
                color: ThemeColors.chatBubbleIncoming(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: dividerColor,
                  width: 0.8,
                ),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 极简企业级左侧状态色条
                    Container(width: 3, color: accent),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 顶部单据类型 + 紧凑状态标签
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    card.processName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: ThemeColors.textSecondary(context),
                                    ),
                                  ),
                                ),
                                if (card.urgent)
                                  Container(
                                    margin: const EdgeInsets.only(right: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE5484D),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      '加急',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    card.cardStateText,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Divider(height: 1, thickness: 0.6, color: dividerColor),

                          // 正文摘要
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  card.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: ThemeColors.textPrimary(context),
                                    height: 1.35,
                                  ),
                                ),
                                if (card.applicantName.isNotEmpty ||
                                    card.nodeName.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    [
                                      if (card.applicantName.isNotEmpty)
                                        '发起人：${card.applicantName}',
                                      if (card.nodeName.isNotEmpty)
                                        '当前节点：${card.nodeName}',
                                    ].join('  ·  '),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: ThemeColors.textSecondary(context),
                                    ),
                                  ),
                                ],
                        if (card.fields.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...card.fields.take(4).map(
                                (f) => Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 68,
                                        child: Text(
                                          f.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          f.value.replaceFirstMapped(
                                            RegExp(
                                                r'^(\d{4}-\d{2}-\d{2})T(\d{2}:\d{2}:\d{2}).*$'),
                                            (m) => '${m[1]} ${m[2]}',
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                        if (card.remark != null &&
                            card.remark!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            card.remark!.trim(),
                            style: const TextStyle(
                                fontSize: 12, color: Colors.blueGrey),
                          ),
                        ],
                        if (card.expireTime != null &&
                            card.expireTime!.trim().isNotEmpty &&
                            card.isPending) ...[
                          const SizedBox(height: 6),
                          Text(
                            '截止时间：${card.expireTime}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  // 底部交互区
                  if (card.canQuickApprove)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.redAccent,
                                side: const BorderSide(color: Colors.redAccent),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                              onPressed:
                                  _submitting ? null : _handleQuickRefuse,
                              child: const Text('拒绝',
                                  style: TextStyle(fontSize: 13)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                              onPressed:
                                  _submitting ? null : _handleQuickApprove,
                              child: _submitting
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('同意',
                                      style: TextStyle(fontSize: 13)),
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                            ),
                            onPressed: _openDetail,
                            child: const Text('详情',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    )
                  else
                    InkWell(
                      onTap: _openDetail,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                (!card.isPending &&
                                        card.processedBy != null &&
                                        card.processedBy!.isNotEmpty)
                                    ? '${card.cardStateText} · ${card.processedBy}'
                                    : '查看审批详情',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: card.isPending
                                      ? const Color(0xFF246BFD)
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                size: 16, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        MessageStatusFooter(
          message: widget.message,
          onRetryMessage: widget.onRetryMessage,
          onOpenReadReceipt: widget.onOpenReadReceipt,
          enableReadReceiptEntry: widget.enableReadReceiptEntry,
          showOutgoingStatusFooter: widget.showOutgoingStatusFooter,
          outgoingFooterLabel: widget.outgoingFooterLabel,
        ),
      ],
    );
  }
}
