import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/chat_entry_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/forward_target_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/providers/chat_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/domain/entities/conversation.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/providers/conversation_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/states/conversation_list_state.dart';
import 'package:shengyu_ui_admin_im/features/im/favorite/presentation/providers/favorite_providers.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/enums/conversation_type.dart';
import 'package:shengyu_ui_admin_im/shared/utils/im_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/group_avatar.dart';

class ForwardTargetPage extends ConsumerStatefulWidget {
  const ForwardTargetPage({super.key, required this.args});

  final ForwardTargetRouteArgs args;

  @override
  ConsumerState<ForwardTargetPage> createState() => _ForwardTargetPageState();
}

class _ForwardTargetPageState extends ConsumerState<ForwardTargetPage> {
  static const int _maxForwardMessageCount = 50;
  static const int _maxTargetCount = 20;
  static const Uuid _uuid = Uuid();

  late final TextEditingController _keywordController;
  String _keyword = '';
  var _forwardType = 1;
  var _submitting = false;
  var _multiSelectMode = false;
  final List<Conversation> _selectedTargets = <Conversation>[];

  @override
  void initState() {
    super.initState();
    _keywordController = TextEditingController();
    _forwardType = widget.args.initialForwardType == 2 ? 2 : 1;
    Future.microtask(() async {
      if (widget.args.messageIds.length > _maxForwardMessageCount) {
        if (!mounted) {
          return;
        }
        final strings = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.chatMaxSelectReached(_maxForwardMessageCount),
            ),
          ),
        );
        Navigator.of(context).maybePop();
        return;
      }
      final state = ref.read(conversationListControllerProvider);
      if (state.conversations.isNotEmpty) {
        return;
      }
      await ref.read(conversationListControllerProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // 精确订阅：仅需要 conversations 和 status 字段
    final conversations = ref.watch(
      conversationListControllerProvider.select((state) => state.conversations),
    );
    final listStatus = ref.watch(
      conversationListControllerProvider.select((state) => state.status),
    );
    final filtered = _filteredConversations(conversations);
    final isFavoriteMode = widget.args.isFavoriteMode;
    final isContactCardMode = widget.args.isContactCardMode;
    final isSendMode = isFavoriteMode || isContactCardMode;
    final messageCount = isSendMode ? 1 : widget.args.messageIds.length;
    final showForwardType = !isSendMode && messageCount > 1;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const AppIcon(
                AppIconKind.chevronLeft,
                size: 20,
                color: Color(0xFF202531),
              ),
              onPressed: _submitting
                  ? null
                  : () => Navigator.of(context).maybePop(),
            ),
            titleSpacing: 0,
            centerTitle: true,
            title: Text(
              strings.chatForwardTargetTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF202531),
              ),
            ),
            actions: [
              if (!isSendMode)
                TextButton(
                  onPressed: _submitting
                      ? null
                      : () => setState(() {
                          _multiSelectMode = !_multiSelectMode;
                          if (!_multiSelectMode) {
                            _selectedTargets.clear();
                          }
                        }),
                  child: Text(
                    _multiSelectMode ? strings.cancelAction : '多选',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF246BFD),
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      const AppIcon(
                        AppIconKind.search,
                        size: 16,
                        color: Color(0xFF98A1B2),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _keywordController,
                          onChanged: (value) {
                            setState(() {
                              _keyword = value.trim();
                            });
                          },
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            isCollapsed: true,
                            hintText: strings.searchHint,
                            hintStyle: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF98A1B2),
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF202531),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (messageCount > 0)
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Text(
                    '${isSendMode ? strings.chatForwardTargetSummarySend : strings.chatForwardTargetSummaryForward} '
                    '${strings.chatForwardTargetMessageCount(messageCount)} '
                    '${strings.chatForwardTargetSummaryTo}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF667085),
                    ),
                  ),
                ),
              if (showForwardType)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ForwardTypeButton(
                          active: _forwardType == 1,
                          label: strings.chatForwardTargetSingleForward,
                          onTap: _submitting
                              ? null
                              : () => setState(() {
                                  _forwardType = 1;
                                }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ForwardTypeButton(
                          active: _forwardType == 2,
                          label: strings.chatForwardTargetCombineForward,
                          onTap: _submitting
                              ? null
                              : () => setState(() {
                                  _forwardType = 2;
                                }),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child:
                    listStatus == ConversationListStatus.loading &&
                        conversations.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                    ? Center(
                        child: Text(
                          strings.chatForwardEmptyTarget,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF98A1B2),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isSelected = _selectedTargets.any(
                            (selected) => selected.chatId == item.chatId,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ForwardConversationTile(
                              conversation: item,
                              multiSelectMode: _multiSelectMode && !isSendMode,
                              selected: isSelected,
                              onTap: _submitting
                                  ? null
                                  : () => _multiSelectMode && !isSendMode
                                      ? _toggleTargetSelection(item)
                                      : _handleSelectConversation(
                                          context,
                                          item,
                                        ),
                            ),
                          );
                        },
                      ),
              ),
              if (_multiSelectMode && !isSendMode)
                SafeArea(
                  top: false,
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedTargets.isEmpty
                                ? '请选择聊天'
                                : '已选 ${_selectedTargets.length} 个聊天',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF667085),
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _submitting || _selectedTargets.isEmpty
                              ? null
                              : () => _handleSubmitTargets(
                                  context,
                                  List<Conversation>.from(_selectedTargets),
                                ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF07C160),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFD0D5DD),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                          ),
                          child: Text(
                            _selectedTargets.isEmpty
                                ? strings.chatForwardDialogSend
                                : '${strings.chatForwardDialogSend}(${_selectedTargets.length})',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_submitting) ...[
          const ModalBarrier(dismissible: false, color: Color(0x26000000)),
          Center(
            child: Container(
              width: 120,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xCC111111),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    strings.chatForwardTargetSending,
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Conversation> _filteredConversations(List<Conversation> items) {
    final keyword = _keyword.trim().toLowerCase();
    if (keyword.isEmpty) {
      return items;
    }
    return items
        .where((item) {
          final title = _displayConversationTitle(item).toLowerCase();
          return title.contains(keyword);
        })
        .toList(growable: false);
  }

  void _toggleTargetSelection(Conversation conversation) {
    final existingIndex = _selectedTargets.indexWhere(
      (item) => item.chatId == conversation.chatId,
    );
    if (existingIndex >= 0) {
      setState(() {
        _selectedTargets.removeAt(existingIndex);
      });
      return;
    }
    if (_selectedTargets.length >= _maxTargetCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).chatMaxSelectReached(_maxTargetCount),
          ),
        ),
      );
      return;
    }
    setState(() {
      _selectedTargets.add(conversation);
    });
  }

  Future<({bool confirmed, String? comment})> _showForwardConfirmDialog(
    BuildContext context, {
    required List<Conversation> targets,
    required int messageCount,
  }) async {
    final strings = AppLocalizations.of(context);
    final commentController = TextEditingController();
    final targetNames = targets.map(_displayConversationTitle).toList();
    final targetSummary = targets.length == 1
        ? targetNames.first
        : '${targetNames.take(3).join('、')}${targets.length > 3 ? ' 等${targets.length}个聊天' : ''}';
    final forwardModeLabel = _forwardType == 2
        ? strings.chatForwardTargetCombineForward
        : strings.chatForwardTargetSingleForward;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            targets.length == 1 ? '发送给：' : '分别发送给：',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                targetSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF202531),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '[$forwardModeLabel] ${strings.chatForwardTargetMessageCount(messageCount)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF667085),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentController,
                maxLength: 200,
                maxLines: 2,
                minLines: 1,
                decoration: const InputDecoration(
                  hintText: '给朋友留言',
                  isDense: true,
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.cancelAction),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF07C160),
                foregroundColor: Colors.white,
              ),
              child: Text(
                targets.length > 1
                    ? '${strings.chatForwardDialogSend}(${targets.length})'
                    : strings.chatForwardDialogSend,
              ),
            ),
          ],
        );
      },
    );
    final comment = commentController.text.trim();
    commentController.dispose();
    return (
      confirmed: confirmed == true,
      comment: comment.isEmpty ? null : comment,
    );
  }

  Future<void> _handleSubmitTargets(
    BuildContext context,
    List<Conversation> targets,
  ) async {
    if (targets.isEmpty) {
      return;
    }
    final strings = AppLocalizations.of(context);
    final rawIds = widget.args.messageIds;
    final messageIds = rawIds
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty && item != '0')
        .toList(growable: false);
    if (messageIds.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.chatChooseForwardMessage)));
      return;
    }
    if (messageIds.length > _maxForwardMessageCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.chatMaxSelectReached(_maxForwardMessageCount)),
        ),
      );
      return;
    }
    final confirmResult = await _showForwardConfirmDialog(
      context,
      targets: targets,
      messageCount: messageIds.length,
    );
    if (!confirmResult.confirmed || !context.mounted) {
      return;
    }
    setState(() {
      _submitting = true;
    });
    try {
      final targetChatIds = targets
          .map((item) => item.chatId.trim())
          .where((id) => id.isNotEmpty && id != '0')
          .toList(growable: false);
      final expectedCount =
          (_forwardType == 2 ? 1 : messageIds.length) * targetChatIds.length;
      final successCount = await ref
          .read(messageRepositoryProvider)
          .forwardMessages(
            targetChatId: targetChatIds.first,
            targetChatIds: targetChatIds,
            messageIds: messageIds,
            forwardType: _forwardType,
            comment: confirmResult.comment,
          );
      await ref
          .read(conversationListControllerProvider.notifier)
          .syncIncrementally();
      if (!context.mounted) {
        return;
      }
      final resolvedSuccessCount = successCount ?? expectedCount;
      if (resolvedSuccessCount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.chatForwardTargetForwardFailed)),
        );
        return;
      }
      final notice = resolvedSuccessCount < expectedCount
          ? strings.chatForwardTargetPartialSuccess(
              resolvedSuccessCount,
              expectedCount,
            )
          : strings.chatForwardTargetForwarded;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(notice)));
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.chatForwardTargetForwardFailed)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  Future<void> _handleSelectConversation(
    BuildContext context,
    Conversation conversation,
  ) async {
    final isFavoriteMode = widget.args.isFavoriteMode;
    final isContactCardMode = widget.args.isContactCardMode;
    if (!isFavoriteMode && !isContactCardMode) {
      await _handleSubmitTargets(context, <Conversation>[conversation]);
      return;
    }
    final strings = AppLocalizations.of(context);
    final favoriteId = widget.args.favoriteId?.trim() ?? '';
    final contactCardPayload = widget.args.contactCardPayload;
    setState(() {
      _submitting = true;
    });
    try {
      if (isFavoriteMode) {
        await ref
            .read(favoriteRepositoryProvider)
            .resendFavorite(
              favoriteId: favoriteId,
              targetChatId: conversation.chatId,
            );
        await ref
            .read(conversationListControllerProvider.notifier)
            .syncIncrementally();
        if (!context.mounted) {
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.chatForwardTargetSent)));
        final entryArgs = ChatEntryArgs.latest(
          chatId: conversation.chatId,
          conversationType: conversation.conversationType,
          targetId: conversation.targetId,
          title: _displayConversationTitle(conversation),
        );
        context.pushReplacementNamed(RouteNames.chat, extra: entryArgs);
        return;
      }
      if (isContactCardMode && contactCardPayload != null) {
        await ref
            .read(messageRepositoryProvider)
            .sendContactCardMessage(
              chatId: conversation.chatId,
              payload: contactCardPayload,
              clientMessageId: _uuid.v4(),
              receiverId:
                  conversation.conversationType == ConversationType.direct
                  ? conversation.targetId
                  : null,
              groupId: conversation.conversationType == ConversationType.group
                  ? conversation.targetId
                  : null,
            );
        await ref
            .read(conversationListControllerProvider.notifier)
            .syncIncrementally();
        if (!context.mounted) {
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.chatForwardTargetSent)));
        final entryArgs = ChatEntryArgs.latest(
          chatId: conversation.chatId,
          conversationType: conversation.conversationType,
          targetId: conversation.targetId,
          title: _displayConversationTitle(conversation),
        );
        context.pushReplacementNamed(RouteNames.chat, extra: entryArgs);
        return;
      }
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.chatForwardTargetForwardFailed)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }
}

String _displayConversationTitle(Conversation conversation) {
  final title = conversation.title.trim();
  if (title.isNotEmpty) {
    return title;
  }
  final targetId = conversation.targetId?.trim() ?? '';
  if (targetId.isNotEmpty) {
    return targetId;
  }
  return conversation.chatId;
}

String _displayConversationPreview(Conversation conversation) {
  final preview = conversation.lastMessagePreview.trim().replaceAll(
    RegExp(r'\r?\n+'),
    ' ',
  );
  return preview.isEmpty ? '-' : preview;
}

class _ForwardTypeButton extends StatelessWidget {
  const _ForwardTypeButton({
    required this.active,
    required this.label,
    required this.onTap,
  });

  final bool active;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        height: 34,
        decoration: BoxDecoration(
          color: active ? const Color(0x243370FF) : const Color(0xFFF3F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: active ? const Color(0xFF246BFD) : const Color(0xFF667085),
          ),
        ),
      ),
    );
  }
}

class _ForwardConversationTile extends StatelessWidget {
  const _ForwardConversationTile({
    required this.conversation,
    required this.onTap,
    this.multiSelectMode = false,
    this.selected = false,
  });

  final Conversation conversation;
  final VoidCallback? onTap;
  final bool multiSelectMode;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final title = _displayConversationTitle(conversation);
    final preview = _displayConversationPreview(conversation);
    final isGroup = conversation.conversationType == ConversationType.group;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (multiSelectMode) ...[
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: selected
                      ? const Color(0xFF07C160)
                      : const Color(0xFFB8C0CC),
                ),
                const SizedBox(width: 10),
              ],
              if (isGroup)
                GroupAvatarWidget.fromMembers(
                  avatarUrl: conversation.targetAvatar,
                  fallbackName: title,
                  fallbackSeed: conversation.targetId ?? conversation.chatId,
                  members: conversation.groupMemberItems
                      .map(
                        (item) => GroupAvatarMember(
                          userId: item.userId ?? '',
                          name: item.name ?? '',
                          avatarUrl: item.avatar,
                        ),
                      )
                      .toList(),
                  size: 44,
                  borderRadius: 10,
                )
              else
                AppAvatar(
                  name: title,
                  avatarUrl: conversation.targetAvatar,
                  seed: conversation.targetId,
                  backgroundColor: getUserAvatarColor(
                    conversation.targetId ?? '',
                  ),
                  size: 44,
                  borderRadius: 10,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111111),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF666666),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
