import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_status.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';

/// 消息状态页脚组件（发送中/已发送/已读/失败等）
///
/// 对标微信发送体验：
/// - 在消息发送的前 1000ms 内，若未传自定义进度标签（如上传进度），
///   隐藏“发送中”转圈圈与文本，实现无感秒发体验；
/// - 若超过 1000ms 仍处于 sending 状态（弱网/大文件/服务端慢），平滑显现转圈圈提示。
class MessageStatusFooter extends StatefulWidget {
  const MessageStatusFooter({
    super.key,
    required this.message,
    required this.onRetryMessage,
    this.onOpenReadReceipt,
    this.enableReadReceiptEntry = false,
    this.showOutgoingStatusFooter = true,
    this.outgoingFooterLabel,
  });

  final Message message;
  final ValueChanged<Message> onRetryMessage;
  final ValueChanged<Message>? onOpenReadReceipt;
  final bool enableReadReceiptEntry;
  final bool showOutgoingStatusFooter;
  final String? outgoingFooterLabel;

  @override
  State<MessageStatusFooter> createState() => _MessageStatusFooterState();
}

class _MessageStatusFooterState extends State<MessageStatusFooter> {
  static const Duration _sendingIndicatorDelay = Duration(milliseconds: 1000);
  Timer? _delayTimer;
  bool _showSendingIndicator = false;

  @override
  void initState() {
    super.initState();
    _syncSendingTimer();
  }

  @override
  void didUpdateWidget(covariant MessageStatusFooter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message.status != widget.message.status ||
        oldWidget.message.clientMessageId != widget.message.clientMessageId ||
        oldWidget.message.messageId != widget.message.messageId ||
        oldWidget.outgoingFooterLabel != widget.outgoingFooterLabel) {
      _syncSendingTimer();
    }
  }

  void _syncSendingTimer() {
    _delayTimer?.cancel();
    _delayTimer = null;

    if (widget.message.status != MessageStatus.sending ||
        widget.outgoingFooterLabel != null) {
      _showSendingIndicator = widget.message.status == MessageStatus.sending;
      return;
    }

    final elapsed = DateTime.now().difference(widget.message.sentAt);
    if (elapsed >= _sendingIndicatorDelay) {
      _showSendingIndicator = true;
      return;
    }

    _showSendingIndicator = false;
    final remaining = _sendingIndicatorDelay - elapsed;
    _delayTimer = Timer(remaining, () {
      if (!mounted) return;
      if (widget.message.status == MessageStatus.sending) {
        setState(() {
          _showSendingIndicator = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showOutgoingStatusFooter || !widget.message.isOutgoing) {
      return const SizedBox.shrink();
    }

    // 在延迟窗口内且无自定义进度标签时，先隐藏发送中状态，避免秒发时闪烁转圈
    final isSilentSendingWindow =
        widget.message.status == MessageStatus.sending &&
        !_showSendingIndicator &&
        widget.outgoingFooterLabel == null;

    if (isSilentSendingWindow) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        _OutgoingStatusRow(
          message: widget.message,
          onRetryMessage: widget.onRetryMessage,
        ),
        const SizedBox(height: 4),
        _StatusLabel(
          message: widget.message,
          onOpenReadReceipt: widget.onOpenReadReceipt,
          enableReadReceiptEntry: widget.enableReadReceiptEntry,
          outgoingFooterLabel: widget.outgoingFooterLabel,
        ),
      ],
    );
  }
}

class _OutgoingStatusRow extends StatelessWidget {
  const _OutgoingStatusRow({
    required this.message,
    required this.onRetryMessage,
  });

  final Message message;
  final ValueChanged<Message> onRetryMessage;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.status == MessageStatus.sending)
          SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(
              strokeWidth: 1.2,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF98A1B2),
              ),
            ),
          ),
        if (message.status == MessageStatus.failed)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onRetryMessage(message),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: AppIcon(
                AppIconKind.error,
                size: 14,
                color: Color(0xFFF54A45),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({
    required this.message,
    required this.onOpenReadReceipt,
    required this.enableReadReceiptEntry,
    this.outgoingFooterLabel,
  });

  final Message message;
  final ValueChanged<Message>? onOpenReadReceipt;
  final bool enableReadReceiptEntry;
  final String? outgoingFooterLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppLocalizations.of(context);

    return GestureDetector(
      onTap:
          enableReadReceiptEntry &&
              message.status != MessageStatus.sending &&
              message.status != MessageStatus.failed
          ? () => onOpenReadReceipt?.call(message)
          : null,
      child: Text(
        outgoingFooterLabel ?? _statusLabel(strings),
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: 10,
          color: _statusColor(theme),
        ),
      ),
    );
  }

  String _statusLabel(AppLocalizations strings) {
    return switch (message.status) {
      MessageStatus.sending => strings.messageSending,
      MessageStatus.sent => strings.messageSent,
      MessageStatus.delivered => strings.messageDelivered,
      MessageStatus.read => strings.messageRead,
      MessageStatus.recalled => strings.chatPreviewRecalled,
      MessageStatus.failed => strings.messageFailed,
    };
  }

  Color _statusColor(ThemeData theme) {
    if (outgoingFooterLabel != null) {
      return const Color(0xFF98A1B2);
    }
    return switch (message.status) {
      MessageStatus.failed => theme.colorScheme.error,
      MessageStatus.read => theme.colorScheme.primary,
      MessageStatus.recalled => const Color(0xFF98A1B2),
      _ => const Color(0xFF98A1B2),
    };
  }
}
