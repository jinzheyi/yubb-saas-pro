import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/platform/media_picker_service.dart';
import 'package:shengyu_ui_admin_im/core/responsive/app_breakpoints.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/meme_item.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/sticker_item.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/sticker_payload.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/upload_purpose.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/upload_scope.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/repositories/file_repository.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/repositories/sticker_repository.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/models/chat_message_action.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/models/chat_more_panel_action.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/emoji/chat_emoji_catalog.dart';
import 'package:shengyu_ui_admin_im/shared/icons/shengyu_icon_font.dart';
import 'package:shengyu_ui_admin_im/shared/utils/im_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';

class ChatPageHeader extends StatelessWidget {
  const ChatPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.onInitiateGroup,
    this.onOpenSettings,
    required this.onBack,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onInitiateGroup;
  final VoidCallback? onOpenSettings;
  final VoidCallback onBack;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 44,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: ThemeColors.scaffoldBg(context),
      surfaceTintColor: ThemeColors.scaffoldBg(context),
      shape: Border(
        bottom: BorderSide(color: ThemeColors.divider(context), width: 0.5),
      ),
      automaticallyImplyLeading: false,
      leadingWidth: showBack ? 74 : 0,
      centerTitle: showBack,
      leading: showBack
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onBack,
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIconKind.chevronLeft,
                      size: 18,
                      color: ThemeColors.headerIcon(context),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      AppLocalizations.of(context).backAction,
                      style: TextStyle(
                        fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: ThemeColors.headerIcon(context),
                ),
              ),
            ],
          ),
        ),
      )
          : null,
      titleSpacing: showBack ? 0 : 16,
      title: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment:
            showBack ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: ThemeColors.textPrimary(context),
            ),
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: ThemeColors.textSecondary(context)),
            ),
          ],
        ],
      ),
      actions: [
        IconButton(
          visualDensity: VisualDensity.compact,
          splashRadius: 17,
          onPressed: onInitiateGroup,
          icon: Icon(
            ShengyuIconFont.duihua,
            size: 21,
            color: ThemeColors.headerIcon(context),
          ),
        ),
        if (onOpenSettings != null)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: IconButton(
              visualDensity: VisualDensity.compact,
              splashRadius: 17,
              onPressed: onOpenSettings,
              icon: AppIcon(
                AppIconKind.more,
                size: 21,
                color: ThemeColors.headerIcon(context),
              ),
            ),
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class ChatGroupNoticeBanner extends StatelessWidget {
  const ChatGroupNoticeBanner({
    super.key,
    required this.notice,
    required this.onTap,
    required this.onDismiss,
  });

  final String notice;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFFAF0),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE3B2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppLocalizations.of(context).chatHeaderGroupNotice,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF9A5B00),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  notice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF7A4A00),
                  ),
                ),
              ),
              GestureDetector(
                onTap: onDismiss,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: AppIcon(
                    AppIconKind.close,
                    size: 12,
                    color: Color(0xFFB77A1A),
                  ),
                ),
              ),
              const AppIcon(
                AppIconKind.chevronRight,
                size: 14,
                color: Color(0xFFB77A1A),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChatMorePanel extends StatelessWidget {
  const ChatMorePanel({
    super.key,
    required this.strings,
    required this.onExecuteAction,
  });

  final AppLocalizations strings;
  final Future<void> Function(ChatMorePanelAction action) onExecuteAction;

  @override
  Widget build(BuildContext context) {
    final items = [
      _AttachmentAction(
        action: ChatMorePanelAction.album,
        icon: AppIconKind.photo,
        label: strings.attachImageAction,
        color: const Color(0xFFEEF3FF),
        iconColor: const Color(0xFF2F6BFF),
      ),
      _AttachmentAction(
        action: ChatMorePanelAction.camera,
        icon: AppIconKind.camera,
        label: strings.chatMoreActionCamera,
        color: const Color(0xFFEEF4FF),
        iconColor: const Color(0xFF2F6BFF),
      ),
      _AttachmentAction(
        action: ChatMorePanelAction.location,
        icon: AppIconKind.location,
        label: strings.chatMoreActionLocation,
        color: const Color(0xFFFFF2DE),
        iconColor: const Color(0xFFFFA940),
      ),
      _AttachmentAction(
        action: ChatMorePanelAction.file,
        icon: AppIconKind.folder,
        label: strings.attachFileAction,
        color: const Color(0xFFE8FAF3),
        iconColor: const Color(0xFF25B67B),
      ),
      _AttachmentAction(
        action: ChatMorePanelAction.contact,
        icon: AppIconKind.badge,
        label: strings.chatMoreActionContactCard,
        color: const Color(0xFFFFF2DE),
        iconColor: const Color(0xFFFFA940),
      ),
      _AttachmentAction(
        action: ChatMorePanelAction.favorite,
        icon: AppIconKind.starOutline,
        label: strings.chatActionFavorite,
        color: const Color(0xFFFFF2DE),
        iconColor: const Color(0xFFFFA940),
      ),
      _AttachmentAction(
        action: ChatMorePanelAction.call,
        icon: AppIconKind.mic,
        label: strings.contactsDetailCall,
        color: const Color(0xFFE8FAF3),
        iconColor: const Color(0xFF25B67B),
      ),
    ];

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        color: ThemeColors.surfaceDim(context),
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = context.responsiveGridColumns(
              constraints.maxWidth,
              compact: 4,
              medium: 6,
              expanded: 8,
            );
            final itemWidth = (constraints.maxWidth - 24) / columns;
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Wrap(
                spacing: 0,
                runSpacing: 18,
                children: [
                  for (final item in items)
                    SizedBox(
                      width: itemWidth,
                      child: _AttachmentActionButton(
                        action: item,
                        onTap: () => onExecuteAction(item.action),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class ChatMessageActionSheet extends StatelessWidget {
  const ChatMessageActionSheet({
    super.key,
    required this.actions,
    required this.onSelectAction,
    this.compact = false,
    this.darkPopover = false,
    this.crossAxisCount,
  });

  final List<({ChatMessageAction action, Object icon, String label})> actions;
  final Future<void> Function(ChatMessageAction action) onSelectAction;
  final bool compact;
  final bool darkPopover;
  final int? crossAxisCount;

  static const double compactItemWidth = 58.0;
  static const double compactItemHeight = 54.0;
  static const double compactHorizontalPadding = 8.0;
  static const double compactVerticalPadding = 6.0;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) {
      return compact
          ? const SizedBox.shrink()
          : const SafeArea(child: SizedBox.shrink());
    }

    final itemWidth = compact ? compactItemWidth : 70.0;
    final itemHeight = compact ? compactItemHeight : 70.0;
    final iconSize = compact ? 20.0 : 22.0;
    final labelGap = compact ? 4.0 : 6.0;
    final labelSize = compact ? 11.5 : 12.0;
    final normalColor = darkPopover
        ? const Color(0xFFF5F5F7)
        : ThemeColors.textPrimary(context);
    final deleteColor = darkPopover
        ? const Color(0xFFFF6B6B)
        : ThemeColors.errorText(context);
    final feedbackColor = darkPopover
        ? Colors.white.withValues(alpha: 0.12)
        : ThemeColors.textPrimary(context).withValues(alpha: 0.06);

    final effectiveColumns = crossAxisCount;
    final content = Container(
      width: effectiveColumns != null
          ? effectiveColumns * itemWidth +
              (compact ? compactHorizontalPadding * 2 : 24.0)
          : (compact ? null : double.infinity),
      decoration: darkPopover
          ? null
          : BoxDecoration(
              color: ThemeColors.dialogBg(context),
              borderRadius: compact
                  ? BorderRadius.zero
                  : const BorderRadius.vertical(top: Radius.circular(12)),
            ),
      padding: compact
          ? const EdgeInsets.symmetric(
              horizontal: compactHorizontalPadding,
              vertical: compactVerticalPadding,
            )
          : const EdgeInsets.fromLTRB(12, 14, 12, 18),
      child: Wrap(
        spacing: 0,
        runSpacing: compact ? 2 : 0,
        children: [
          for (var index = 0; index < actions.length; index++)
            SizedBox(
              width: itemWidth,
              height: itemHeight,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onSelectAction(actions[index].action),
                  hoverColor: feedbackColor,
                  splashColor: feedbackColor,
                  highlightColor: feedbackColor,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _chatPanelIconWidget(
                          actions[index].icon,
                          size: iconSize,
                          color: actions[index].action == ChatMessageAction.delete
                              ? deleteColor
                              : normalColor,
                        ),
                        SizedBox(height: labelGap),
                        Text(
                          actions[index].label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: labelSize,
                            height: 1.15,
                            fontWeight: FontWeight.w400,
                            color:
                                actions[index].action ==
                                    ChatMessageAction.delete
                                ? deleteColor
                                : normalColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return compact ? content : SafeArea(child: content);
  }
}

enum ChatPopoverArrowDirection { up, down, none }

/// 对标微信长按消息气泡定位浮层容器（圆角矩形 + 动态指向小三角箭头）。
class ChatPopoverMenuFrame extends StatelessWidget {
  const ChatPopoverMenuFrame({
    super.key,
    required this.child,
    required this.arrowDirection,
    required this.arrowCenterX,
    this.backgroundColor,
    this.borderRadius = 10.0,
    this.arrowWidth = 14.0,
    this.arrowHeight = 7.0,
  });

  final Widget child;
  final ChatPopoverArrowDirection arrowDirection;
  final double arrowCenterX;
  final Color? backgroundColor;
  final double borderRadius;
  final double arrowWidth;
  final double arrowHeight;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedBg =
        backgroundColor ??
        (isDark ? const Color(0xFF3A3A3C) : const Color(0xFF2C2C2E));

    return CustomPaint(
      painter: _ChatPopoverBubblePainter(
        backgroundColor: resolvedBg,
        arrowDirection: arrowDirection,
        arrowCenterX: arrowCenterX,
        borderRadius: borderRadius,
        arrowWidth: arrowWidth,
        arrowHeight: arrowHeight,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          top: arrowDirection == ChatPopoverArrowDirection.up ? arrowHeight : 0,
          bottom: arrowDirection == ChatPopoverArrowDirection.down
              ? arrowHeight
              : 0,
        ),
        child: child,
      ),
    );
  }
}

class _ChatPopoverBubblePainter extends CustomPainter {
  const _ChatPopoverBubblePainter({
    required this.backgroundColor,
    required this.arrowDirection,
    required this.arrowCenterX,
    required this.borderRadius,
    required this.arrowWidth,
    required this.arrowHeight,
  });

  final Color backgroundColor;
  final ChatPopoverArrowDirection arrowDirection;
  final double arrowCenterX;
  final double borderRadius;
  final double arrowWidth;
  final double arrowHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final topInset = arrowDirection == ChatPopoverArrowDirection.up
        ? arrowHeight
        : 0.0;
    final bottomInset = arrowDirection == ChatPopoverArrowDirection.down
        ? arrowHeight
        : 0.0;
    final bodyRect = Rect.fromLTWH(
      0,
      topInset,
      size.width,
      (size.height - topInset - bottomInset).clamp(0.0, size.height),
    );
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(bodyRect, Radius.circular(borderRadius)),
      );

    final minArrowCenter = borderRadius + arrowWidth / 2 + 2;
    final maxArrowCenter = size.width - borderRadius - arrowWidth / 2 - 2;
    final safeCenterX = maxArrowCenter > minArrowCenter
        ? arrowCenterX.clamp(minArrowCenter, maxArrowCenter)
        : size.width / 2;

    if (arrowDirection == ChatPopoverArrowDirection.down) {
      final arrowPath = Path()
        ..moveTo(safeCenterX - arrowWidth / 2, bodyRect.bottom - 0.5)
        ..lineTo(safeCenterX, size.height)
        ..lineTo(safeCenterX + arrowWidth / 2, bodyRect.bottom - 0.5)
        ..close();
      path.addPath(arrowPath, Offset.zero);
    } else if (arrowDirection == ChatPopoverArrowDirection.up) {
      final arrowPath = Path()
        ..moveTo(safeCenterX - arrowWidth / 2, bodyRect.top + 0.5)
        ..lineTo(safeCenterX, 0)
        ..lineTo(safeCenterX + arrowWidth / 2, bodyRect.top + 0.5)
        ..close();
      path.addPath(arrowPath, Offset.zero);
    }

    canvas.drawShadow(path, const Color(0x55000000), 10, true);
    final paint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ChatPopoverBubblePainter oldDelegate) {
    return oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.arrowDirection != arrowDirection ||
        oldDelegate.arrowCenterX != arrowCenterX ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class ChatMultiSelectToolbar extends StatelessWidget {
  const ChatMultiSelectToolbar({
    super.key,
    required this.onForward,
    required this.onDelete,
    this.onFavorite,
  });

  final VoidCallback onForward;
  final VoidCallback onDelete;
  final VoidCallback? onFavorite;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: ThemeColors.surface(context),
          border: Border(top: BorderSide(color: ThemeColors.divider(context))),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 8,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _BottomToolbarAction(
                icon: AppIconKind.redo,
                label: strings.chatForwardMenu,
                onTap: onForward,
              ),
            ),
            if (onFavorite != null)
              Expanded(
                child: _BottomToolbarAction(
                  icon: AppIconKind.starOutline,
                  label: strings.chatActionFavorite,
                  onTap: onFavorite!,
                ),
              ),
            Expanded(
              child: _BottomToolbarAction(
                icon: AppIconKind.delete,
                label: strings.chatActionDelete,
                onTap: onDelete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatReadonlyFooter extends StatelessWidget {
  const ChatReadonlyFooter({super.key, required this.hintText});

  final String hintText;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: ThemeColors.surface(context),
          border: Border(top: BorderSide(color: ThemeColors.divider(context))),
        ),
        child: Text(
          hintText,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: ThemeColors.textSecondary(context)),
        ),
      ),
    );
  }
}

class ChatMentionPanel extends StatelessWidget {
  const ChatMentionPanel({
    super.key,
    required this.searchController,
    required this.items,
    required this.loading,
    required this.canMentionAll,
    required this.onKeywordChanged,
    required this.onClose,
    required this.onSelectAll,
    required this.onSelectItem,
  });

  final TextEditingController searchController;
  final List<ChatMentionPanelItem> items;
  final bool loading;
  final bool canMentionAll;
  final ValueChanged<String> onKeywordChanged;
  final VoidCallback onClose;
  final VoidCallback onSelectAll;
  final ValueChanged<ChatMentionPanelItem> onSelectItem;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Container(
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: ThemeColors.surface(context),
        border: Border(top: BorderSide(color: ThemeColors.divider(context))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: ThemeColors.inputFill(context),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    child: Row(
                      children: [
                        AppIcon(
                          AppIconKind.search,
                          size: 18,
                          color: ThemeColors.searchIcon(context),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: searchController,
                            onChanged: onKeywordChanged,
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: strings.chatMentionSearchPlaceholder,
                              hintStyle: TextStyle(
                                color: ThemeColors.searchHint(context),
                                fontSize: 14,
                              ),
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              color: ThemeColors.searchText(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: onClose,
                  child: Text(
                    strings.chatMentionClose,
                    style: TextStyle(
                      fontSize: 13,
                      color: ThemeColors.noticeText(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: loading
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        strings.chatMentionLoading,
                        style: TextStyle(
                          fontSize: 13,
                          color: ThemeColors.textSecondary(context),
                        ),
                      ),
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      if (canMentionAll)
                        _MentionMemberTile.atAll(callback: onSelectAll),
                      for (final item in items)
                        _MentionMemberTile(
                          item: item,
                          onTap: () => onSelectItem(item),
                        ),
                      if (!canMentionAll && items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              strings.chatMentionEmpty,
                              style: TextStyle(
                                fontSize: 13,
                                color: ThemeColors.textSecondary(context),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class ChatMentionPanelItem {
  const ChatMentionPanelItem({
    required this.userId,
    required this.displayName,
    required this.mentionName,
    required this.userName,
    this.avatarUrl,
  });

  final String userId;
  final String displayName;
  final String mentionName;
  final String userName;
  final String? avatarUrl;
}

class ChatEmojiStickerPanel extends StatefulWidget {
  const ChatEmojiStickerPanel({
    super.key,
    required this.stickerRepository,
    required this.fileRepository,
    required this.mediaPickerService,
    required this.currentUserId,
    required this.maxStickerCount,
    required this.onManage,
    required this.onInsertEmoji,
    required this.onDeleteEmoji,
    required this.onSendSticker,
    required this.onShowNotice,
    required this.onShowSuccessNotice,
  });

  final StickerRepository stickerRepository;
  final FileRepository fileRepository;
  final MediaPickerService mediaPickerService;
  final String currentUserId;
  final int maxStickerCount;
  final VoidCallback onManage;
  final ValueChanged<String> onInsertEmoji;
  final VoidCallback onDeleteEmoji;
  final Future<bool> Function(StickerPayload payload) onSendSticker;
  final ValueChanged<String> onShowNotice;
  final ValueChanged<String> onShowSuccessNotice;

  @override
  State<ChatEmojiStickerPanel> createState() => _ChatEmojiStickerPanelState();
}

class _ChatEmojiStickerPanelState extends State<ChatEmojiStickerPanel> {
  static const _recentEmojiStorageKey = 'im_chat_recent_emoji_v1';
  static final List<String> _emojiItems = ChatEmojiCatalog.codes;

  String _tab = 'emoji';
  bool _loading = true;
  bool _uploadingSticker = false;
  String? _error;
  List<String> _recentEmojis = const <String>[];
  List<StickerItem> _recent = const <StickerItem>[];
  List<StickerItem> _favorites = const <StickerItem>[];

  // 斗图相关状态
  static const int _memePageSize = 30;
  final TextEditingController _memeSearchController = TextEditingController();
  final ScrollController _memeScrollController = ScrollController();
  String _memeSearchQuery = '';
  List<MemeItem> _memeItems = const [];
  bool _loadingMemes = false;
  bool _loadingMoreMemes = false;
  bool _hasMoreMemes = true;
  int _memePageNo = 1;
  String? _memeError;
  Timer? _memeDebounceTimer;

  @override
  void initState() {
    super.initState();
    _loadRecentEmojis();
    _loadStickers();
    _searchMemes();
  }

  @override
  void dispose() {
    _memeSearchController.dispose();
    _memeScrollController.dispose();
    _memeDebounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _searchMemes({String? keyword}) async {
    final effectiveKeyword = keyword ?? _memeSearchQuery;
    setState(() {
      _loadingMemes = true;
      _loadingMoreMemes = false;
      _hasMoreMemes = true;
      _memePageNo = 1;
      _memeError = null;
    });
    try {
      final results = await widget.stickerRepository.searchMemes(
        keyword: effectiveKeyword,
        pageNo: 1,
        pageSize: _memePageSize,
      );
      if (!mounted) return;
      setState(() {
        _memeItems = results;
        _hasMoreMemes = results.length >= _memePageSize;
        _loadingMemes = false;
      });
      _scheduleFillViewportIfNeeded();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _memeError = e.toString();
        _loadingMemes = false;
      });
    }
  }

  Future<void> _loadMoreMemes() async {
    if (_loadingMemes || _loadingMoreMemes || !_hasMoreMemes) {
      return;
    }
    setState(() {
      _loadingMoreMemes = true;
    });
    final nextPage = _memePageNo + 1;
    try {
      final results = await widget.stickerRepository.searchMemes(
        keyword: _memeSearchQuery,
        pageNo: nextPage,
        pageSize: _memePageSize,
      );
      if (!mounted) return;
      final existingIds = _memeItems.map((e) => e.id).toSet();
      final appended = results.where((e) => !existingIds.contains(e.id)).toList();
      setState(() {
        _memeItems = [..._memeItems, ...appended];
        _memePageNo = nextPage;
        _hasMoreMemes = results.length >= _memePageSize;
        _loadingMoreMemes = false;
      });
      _scheduleFillViewportIfNeeded();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMoreMemes = false;
      });
    }
  }

  void _scheduleFillViewportIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hasMoreMemes || _loadingMoreMemes || _loadingMemes) {
        return;
      }
      if (_memeScrollController.hasClients &&
          _memeScrollController.position.maxScrollExtent <= 20) {
        _loadMoreMemes();
      }
    });
  }

  void _onMemeSearchChanged(String value) {
    _memeSearchQuery = value;
    _memeDebounceTimer?.cancel();
    _memeDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      _searchMemes(keyword: _memeSearchQuery);
    });
  }

  Future<void> _sendMeme(MemeItem item) async {
    try {
      final sent = await widget.onSendSticker(
        StickerPayload(
          stickerId: item.id.hashCode.abs().toString(),
          fileId: '',
          url: item.url,
          thumbUrl: item.thumbUrl,
          md5: '',
          width: item.width,
          height: item.height,
          mimeType: item.url.toLowerCase().endsWith('.gif')
              ? 'image/gif'
              : 'image/jpeg',
        ),
      );
      if (!sent && mounted) {
        widget.onShowNotice('发送表情包失败');
      }
    } catch (error) {
      if (mounted) {
        widget.onShowNotice(error.toString());
      }
    }
  }

  Future<void> _collectMeme(MemeItem item) async {
    final strings = AppLocalizations.of(context);
    try {
      await widget.stickerRepository.uploadSticker(
        fileId: '',
        url: item.url,
        name: item.title.isNotEmpty ? item.title : '表情',
        mimeType: item.url.toLowerCase().endsWith('.gif')
            ? 'image/gif'
            : 'image/jpeg',
      );
      await _loadStickers();
      if (mounted) {
        widget.onShowSuccessNotice(strings.chatStickerAdded);
      }
    } catch (e) {
      if (mounted) {
        widget.onShowNotice('收藏失败: $e');
      }
    }
  }

  void _showMemeOptions(MemeItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: ThemeColors.divider(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: AppIcon(
                  AppIconKind.redo,
                  size: 20,
                  color: ThemeColors.textPrimary(context),
                ),
                title: Text(
                  '发送此表情',
                  style: TextStyle(
                    color: ThemeColors.textPrimary(context),
                    fontSize: 16,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _sendMeme(item);
                },
              ),
              ListTile(
                leading: AppIcon(
                  AppIconKind.starOutline,
                  size: 20,
                  color: ThemeColors.textPrimary(context),
                ),
                title: Text(
                  '添加到我的表情',
                  style: TextStyle(
                    color: ThemeColors.textPrimary(context),
                    fontSize: 16,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _collectMeme(item);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _loadRecentEmojis() async {
    final prefs = await SharedPreferences.getInstance();
    final stored =
        prefs.getStringList(_recentEmojiStorageKey) ?? const <String>[];
    if (!mounted) {
      return;
    }
    setState(() {
      _recentEmojis = stored
          .where((item) => _emojiItems.contains(item))
          .toList(growable: false);
    });
  }

  Future<void> _touchRecentEmoji(String emojiCode) async {
    final next = <String>[
      emojiCode,
      ..._recentEmojis.where((item) => item != emojiCode),
    ];
    if (next.length > 24) {
      next.removeRange(24, next.length);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentEmojiStorageKey, next);
    if (!mounted) {
      return;
    }
    setState(() {
      _recentEmojis = next;
    });
  }

  Future<void> _loadStickers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final catalog = await widget.stickerRepository.getStickerCatalog();
      if (!mounted) {
        return;
      }
      setState(() {
        _recent = catalog.recent;
        _favorites = catalog.favorites;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _sendSticker(StickerItem item) async {
    try {
      try {
        await widget.stickerRepository.recordRecentUse(
          stickerId: item.stickerId,
        );
      } catch (_) {
        // 老项目这里是附加链路，失败不阻断发送。
      }
      try {
        await _loadStickers();
      } catch (_) {
        // ignore
      }
      final sent = await widget.onSendSticker(
        StickerPayload(
          stickerId: item.stickerId,
          fileId: item.fileId ?? '',
          url: item.url,
          thumbFileId: item.thumbFileId,
          thumbUrl: item.thumbUrl,
          md5: item.md5,
          width: item.width ?? 0,
          height: item.height ?? 0,
          mimeType: item.mimeType,
        ),
      );
      if (!mounted || !sent) {
        return;
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      widget.onShowNotice(error.toString());
    }
  }

  Future<void> _uploadSticker() async {
    if (_uploadingSticker || widget.currentUserId.trim().isEmpty) {
      return;
    }
    final strings = AppLocalizations.of(context);
    final currentCount = _buildStickerList().length;
    if (currentCount >= widget.maxStickerCount) {
      widget.onShowNotice(
        strings.chatMaxStickerReached(widget.maxStickerCount),
      );
      return;
    }
    setState(() {
      _uploadingSticker = true;
    });
    try {
      final picked = await widget.mediaPickerService.pickImage();
      if (picked == null) {
        return;
      }
      final upload = await widget.fileRepository.uploadAndCreateFile(
        taskId: DateTime.now().microsecondsSinceEpoch.toString(),
        purpose: UploadPurpose.stickerOriginal,
        scope: UploadScope.sticker(userId: widget.currentUserId),
        localUri: picked.path,
        displayName: picked.name.trim().isEmpty ? 'sticker' : picked.name,
        mimeType: picked.mimeType,
        bytes: picked.bytes,
      );
      final uploaded = await widget.stickerRepository.uploadSticker(
        fileId: upload.file.fileId,
        url: upload.file.url,
        name: upload.file.name,
        md5: upload.file.md5 ?? '',
        mimeType: upload.file.mimeType,
      );
      await _loadStickers();
      if (!mounted) {
        return;
      }
      widget.onShowSuccessNotice(strings.chatStickerAdded);
      await _sendSticker(uploaded);
    } catch (error) {
      if (mounted) {
        widget.onShowNotice(error.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingSticker = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final allStickers = _buildStickerList();
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ThemeColors.surfaceDim(context),
        border: Border(top: BorderSide(color: ThemeColors.divider(context))),
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: _tab == 'emoji'
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_recentEmojis.isNotEmpty) ...[
                              Text(
                                strings.chatEmojiRecent,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: ThemeColors.textSecondary(context),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _EmojiGrid(
                                items: _recentEmojis,
                                onTap: (emojiCode) async {
                                  await _touchRecentEmoji(emojiCode);
                                  widget.onInsertEmoji(emojiCode);
                                },
                              ),
                              const SizedBox(height: 12),
                            ],
                            Text(
                              strings.chatEmojiAll,
                              style: TextStyle(
                                fontSize: 13,
                                color: ThemeColors.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _EmojiGrid(
                              items: _emojiItems,
                              onTap: (emojiCode) async {
                                await _touchRecentEmoji(emojiCode);
                                widget.onInsertEmoji(emojiCode);
                              },
                            ),
                          ],
                        ),
                      )
                    : _tab == 'meme'
                    ? _buildMemeTab()
                    : Builder(
                        builder: (context) {
                          if (_loading) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (_error != null) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: ThemeColors.textSecondary(context),
                                  ),
                                ),
                              ),
                            );
                          }
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = context.responsiveGridColumns(
                                constraints.maxWidth,
                                compact: 4,
                                medium: 6,
                                expanded: 8,
                              );
                              return GridView.builder(
                                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.85,
                                ),
                                itemCount: allStickers.length + 2,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return _StickerActionTile(
                                  icon: AppIconKind.add,
                                  label: _uploadingSticker
                                      ? strings.chatUploading
                                      : strings.chatStickerAdd,
                                  onTap: _uploadingSticker
                                      ? null
                                      : _uploadSticker,
                                );
                              }
                              if (index == 1) {
                                return _StickerActionTile(
                                  icon: AppIconKind.tune,
                                  label: strings.chatEmojiManage,
                                  onTap: widget.onManage,
                                );
                              }
                              final item = allStickers[index - 2];
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _sendSticker(item),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                    ),
                                    child: Image.network(
                                      item.url,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Center(
                                              child: AppIcon(
                                                AppIconKind.smile,
                                                size: 28,
                                                color: ThemeColors.textSecondary(context),
                                              ),
                                            );
                                          },
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                            },
                          );
                        },
                      ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: ThemeColors.surface(context),
                    border: Border(top: BorderSide(color: ThemeColors.divider(context))),
                  ),
                  child: Row(
                    children: [
                      _BottomTabIcon(
                        icon: AppIconKind.smile,
                        active: _tab == 'emoji',
                        onTap: () => setState(() => _tab = 'emoji'),
                      ),
                      const SizedBox(width: 8),
                      _BottomTabIcon(
                        icon: AppIconKind.collections,
                        active: _tab == 'sticker',
                        onTap: () => setState(() => _tab = 'sticker'),
                      ),
                      const SizedBox(width: 8),
                      _BottomTabIcon(
                        icon: AppIconKind.search,
                        active: _tab == 'meme',
                        onTap: () {
                          setState(() => _tab = 'meme');
                          if (_memeItems.isEmpty) {
                            _searchMemes();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_tab == 'emoji')
            Positioned(
              right: 16,
              bottom: 58,
              child: InkWell(
                onTap: widget.onDeleteEmoji,
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  width: 42,
                  height: 34,
                  decoration: BoxDecoration(
                    color: ThemeColors.textPrimary(context).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: ThemeColors.divider(context).withValues(alpha: 0.08)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: AppIcon(
                    AppIconKind.backspace,
                    size: 18,
                    color: ThemeColors.chevronColor(context),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMemeTab() {
    return Column(
      children: [
        // 搜索框
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Container(
            height: 36,
            decoration: BoxDecoration(
              color: ThemeColors.surface(context),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ThemeColors.divider(context)),
            ),
            child: TextField(
              controller: _memeSearchController,
              textInputAction: TextInputAction.search,
              onChanged: _onMemeSearchChanged,
              onSubmitted: (val) => _searchMemes(keyword: val),
              style: TextStyle(
                fontSize: 14,
                color: ThemeColors.textPrimary(context),
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                hintText: '搜索表情包 / 斗图 (如: 摸鱼, 收到, 哈哈)',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: ThemeColors.textSecondary(context),
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 10, right: 6),
                  child: AppIcon(
                    AppIconKind.search,
                    size: 16,
                    color: ThemeColors.textSecondary(context),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                suffixIcon: _memeSearchQuery.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _memeSearchController.clear();
                          _onMemeSearchChanged('');
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.cancel,
                            size: 16,
                            color: ThemeColors.textSecondary(context),
                          ),
                        ),
                      )
                    : null,
                suffixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                border: InputBorder.none,
              ),
            ),
          ),
        ),
        // 表情网格
        Expanded(
          child: _loadingMemes
              ? const Center(child: CircularProgressIndicator())
              : _memeError != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '加载表情包失败',
                            style: TextStyle(
                              color: ThemeColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => _searchMemes(),
                            child: const Text('重试'),
                          ),
                        ],
                      ),
                    )
                  : _memeItems.isEmpty
                      ? Center(
                          child: Text(
                            '未搜索到相关表情，换个词试试~',
                            style: TextStyle(
                              color: ThemeColors.textSecondary(context),
                            ),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = context.responsiveGridColumns(
                              constraints.maxWidth,
                              compact: 4,
                              medium: 6,
                              expanded: 8,
                            );
                            return NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification.metrics.pixels >=
                                    notification.metrics.maxScrollExtent - 120) {
                                  _loadMoreMemes();
                                }
                                return false;
                              },
                              child: GridView.builder(
                                controller: _memeScrollController,
                                padding:
                                    const EdgeInsets.fromLTRB(12, 4, 12, 12),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: 8,
                                  crossAxisSpacing: 8,
                                  childAspectRatio: 1.0,
                                ),
                                itemCount: _memeItems.length +
                                    (_loadingMoreMemes ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index >= _memeItems.length) {
                                    return const Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    );
                                  }
                                  final item = _memeItems[index];
                                return Tooltip(
                                  message: '点击发送，长按添加表情',
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => _sendMeme(item),
                                    onLongPress: () => _showMemeOptions(item),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        border: Border.all(
                                          color: ThemeColors.divider(context)
                                              .withValues(alpha: 0.15),
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x0A000000),
                                            blurRadius: 4,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.network(
                                            item.thumbUrl.isNotEmpty
                                                ? item.thumbUrl
                                                : item.url,
                                            fit: BoxFit.contain,
                                            loadingBuilder: (context, child,
                                                progress) {
                                              if (progress == null) {
                                                return child;
                                              }
                                              return const Center(
                                                child: SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                  ),
                                                ),
                                              );
                                            },
                                            errorBuilder: (context, error,
                                                stackTrace) {
                                              return Center(
                                                child: AppIcon(
                                                  AppIconKind.smile,
                                                  size: 24,
                                                  color:
                                                      ThemeColors.textSecondary(
                                                    context,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          if (item.url
                                              .toLowerCase()
                                              .endsWith('.gif'))
                                            Positioned(
                                              right: 4,
                                              bottom: 4,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 1,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.55),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: const Text(
                                                  'GIF',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            );
                          },
                        ),
        ),
      ],
    );
  }

  List<StickerItem> _buildStickerList() {
    final seen = <String>{};
    final merged = <StickerItem>[];
    for (final item in [..._recent, ..._favorites]) {
      if (item.stickerId.isEmpty || seen.contains(item.stickerId)) {
        continue;
      }
      seen.add(item.stickerId);
      merged.add(item);
    }
    return merged;
  }
}

class _BottomTabIcon extends StatelessWidget {
  const _BottomTabIcon({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final Object icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 44,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border(
            bottom: BorderSide(
              color: active ? const Color(0xFF246BFD) : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: _chatPanelIconWidget(
          icon,
          size: 20,
          color: active ? const Color(0xFF246BFD) : ThemeColors.textSecondary(context),
        ),
      ),
    );
  }
}

class _StickerActionTile extends StatelessWidget {
  const _StickerActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Object icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ThemeColors.divider(context)),
            ),
            alignment: Alignment.center,
            child: _chatPanelIconWidget(
              icon,
              size: 30,
              color: ThemeColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 65,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: ThemeColors.textSecondary(context)),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmojiGrid extends StatelessWidget {
  const _EmojiGrid({required this.items, required this.onTap});

  final List<String> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = context.responsiveGridColumns(
          constraints.maxWidth,
          compact: 7,
          medium: 10,
          expanded: 12,
        );
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 0,
            crossAxisSpacing: 0,
            mainAxisExtent: 48,
          ),
          itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final asset = ChatEmojiCatalog.assetFor(item);
        if (asset == null || asset.isEmpty) {
          return const SizedBox.shrink();
        }
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onTap(item),
          child: SizedBox.expand(
            child: Center(
              child: SizedBox(
                width: 30,
                height: 30,
                child: Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
        );
      },
    );
      },
    );
  }
}

class _AttachmentAction {
  const _AttachmentAction({
    required this.action,
    required this.icon,
    required this.label,
    required this.color,
    required this.iconColor,
  });

  final ChatMorePanelAction action;
  final Object icon;
  final String label;
  final Color color;
  final Color iconColor;
}

class _MentionMemberTile extends StatelessWidget {
  const _MentionMemberTile({this.item, this.onTap}) : isAtAll = false;

  const _MentionMemberTile.atAll({required VoidCallback callback})
    : item = null,
      onTap = callback,
      isAtAll = true;

  final ChatMentionPanelItem? item;
  final VoidCallback? onTap;
  final bool isAtAll;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final displayName = isAtAll
        ? '@${strings.chatMentionAllMembers}'
        : item!.displayName;
    final desc = isAtAll
        ? strings.chatMentionAllMembersHint
        : item!.userName.trim().isNotEmpty &&
              item!.userName.trim() != item!.mentionName
        ? item!.userName.trim()
        : item!.mentionName != item!.displayName
        ? item!.mentionName
        : null;
    final avatarText = isAtAll
        ? '@'
        : (displayName.isEmpty ? '?' : displayName.substring(0, 1));
    final avatarColor = isAtAll
        ? const Color(0xFF3370FF)
        : getUserAvatarColor(item!.userId);

    return Material(
      color: ThemeColors.surface(context),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
          child: Row(
            children: [
              isAtAll
                  ? Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: avatarColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        avatarText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : AppAvatar(
                      name: displayName,
                      avatarUrl: item!.avatarUrl,
                      seed: item!.userId,
                      backgroundColor: avatarColor,
                      size: 36,
                      borderRadius: 18,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        color: ThemeColors.textPrimary(context),
                      ),
                    ),
                    if (desc != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        desc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: ThemeColors.textSecondary(context),
                        ),
                      ),
                    ],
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

class _BottomToolbarAction extends StatelessWidget {
  const _BottomToolbarAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Object icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _chatPanelIconWidget(
              icon,
              size: 22,
              color: ThemeColors.textPrimary(context),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: ThemeColors.textSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentActionButton extends StatelessWidget {
  const _AttachmentActionButton({required this.action, required this.onTap});

  final _AttachmentAction action;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: ThemeColors.surface(context),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: _chatPanelIconWidget(
              action.icon,
              color: action.iconColor,
              size: 26,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            action.label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: ThemeColors.textSecondary(context)),
          ),
        ],
      ),
    );
  }
}

Widget _chatPanelIconWidget(
  Object icon, {
  required double size,
  required Color color,
}) {
  if (icon is AppIconKind) {
    return AppIcon(icon, size: size, color: color);
  }
  if (icon is IconData) {
    return Icon(icon, size: size, color: color);
  }
  return SizedBox(width: size, height: size);
}
