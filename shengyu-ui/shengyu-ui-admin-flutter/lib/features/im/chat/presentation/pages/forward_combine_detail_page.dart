import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/chat_entry_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/file_preview_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/forward_combine_detail_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/video_player_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/providers/chat_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/providers/conversation_providers.dart';
import 'package:shengyu_ui_admin_im/infrastructure/cache/im_cache_manager.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';
import 'package:shengyu_ui_admin_im/shared/enums/conversation_type.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';

class ForwardCombineDetailPage extends ConsumerStatefulWidget {
  const ForwardCombineDetailPage({super.key, required this.args});

  final ForwardCombineDetailRouteArgs args;

  @override
  ConsumerState<ForwardCombineDetailPage> createState() =>
      _ForwardCombineDetailPageState();
}

class _ForwardCombineDetailPageState
    extends ConsumerState<ForwardCombineDetailPage> {
  static const int _maxDepth = 20;

  bool _loading = true;
  String _title = '';
  String _comment = '';
  String _dateRangeLabel = '';
  String _emptyText = '';
  List<_ForwardCombineItem> _items = const <_ForwardCombineItem>[];
  bool _initializedWithLocal = false;

  @override
  void initState() {
    super.initState();
    _title = widget.args.initialTitle?.trim() ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final strings = AppLocalizations.of(context);
    final messageId = widget.args.messageId.trim();
    if (messageId.isEmpty || messageId == '0') {
      setState(() {
        _loading = false;
        _emptyText = strings.chatForwardCombineDetailInvalidParams;
        _items = const <_ForwardCombineItem>[];
      });
      return;
    }
    if (widget.args.depth > _maxDepth) {
      setState(() {
        _loading = false;
        _emptyText = strings.chatForwardCombineDetailQuoteTooDeep;
        _items = const <_ForwardCombineItem>[];
      });
      return;
    }

    // 性能优化：若对话时间线已携带完整 content，先 0ms 本地解析渲染，避免白屏转圈
    final initialContent = widget.args.initialContent?.trim() ?? '';
    var hasLocalItems = false;
    var needsAvatarRefresh = false;
    if (initialContent.isNotEmpty) {
      final localBody = _parseForwardCombineBody(initialContent);
      if (localBody != null) {
        final localItems = _buildItemsFromBody(localBody, strings);
        if (localItems.isNotEmpty) {
          hasLocalItems = true;
          _initializedWithLocal = true;
          needsAvatarRefresh = localItems.any(
            (e) => e.senderAvatar.isEmpty && e.senderId.isNotEmpty,
          );
          setState(() {
            _loading = false;
            _title = localBody['title']?.toString().trim() ?? _title;
            _comment = localBody['comment']?.toString() ?? '';
            _items = localItems;
            _dateRangeLabel = _buildDateRangeLabel(localItems);
            _emptyText = '';
          });
        }
      }
    }

    if (hasLocalItems && !needsAvatarRefresh) {
      return;
    }

    if (!hasLocalItems) {
      setState(() {
        _loading = true;
        _emptyText = '';
      });
    }

    try {
      final detail = await ref
          .read(messageRepositoryProvider)
          .getMessageDetail(messageId: messageId);
      final body = _parseForwardCombineBody(detail.content);
      if (!mounted) {
        return;
      }
      if (body == null) {
        if (!hasLocalItems) {
          setState(() {
            _loading = false;
            _emptyText = strings.chatForwardCombineDetailContentUnavailable;
            _items = const <_ForwardCombineItem>[];
          });
        }
        return;
      }
      final list = _buildItemsFromBody(body, strings);
      setState(() {
        _loading = false;
        _title = body['title']?.toString().trim() ?? _title;
        _comment = body['comment']?.toString() ?? '';
        _items = list;
        _dateRangeLabel = _buildDateRangeLabel(list);
        _emptyText = list.isEmpty ? strings.chatForwardCombineDetailEmpty : '';
      });
    } catch (_) {
      if (!mounted || _initializedWithLocal) {
        return;
      }
      setState(() {
        _loading = false;
        _emptyText = strings.chatForwardCombineDetailLoadFailed;
        _items = const <_ForwardCombineItem>[];
      });
      _showError(strings.chatForwardCombineDetailLoadFailed);
    }
  }

  List<_ForwardCombineItem> _buildItemsFromBody(
    Map<String, dynamic> body,
    AppLocalizations strings,
  ) {
    final rawItems = body['messages'];
    if (rawItems is! List || rawItems.isEmpty) {
      return const <_ForwardCombineItem>[];
    }
    final list = <_ForwardCombineItem>[];
    String? prevSenderKey;
    for (final item in rawItems) {
      if (item is! Map) {
        continue;
      }
      final map = item.map((key, value) => MapEntry(key.toString(), value));
      final rawMsgType = map['messageType'];
      final parsedMsgType = rawMsgType is num
          ? rawMsgType.toInt()
          : int.tryParse(rawMsgType?.toString() ?? '') ?? 0;
      final senderId = map['senderId']?.toString().trim() ?? '';
      final senderName = map['senderName']?.toString().trim() ?? '';
      final senderAvatar =
          (map['senderAvatar']?.toString() ??
                  map['avatarUrl']?.toString() ??
                  map['avatar']?.toString() ??
                  '')
              .trim();
      final rawTime =
          map['sendTime']?.toString() ?? map['timestamp']?.toString();
      final parsedTime = rawTime != null
          ? DateTime.tryParse(rawTime.trim())?.toLocal()
          : null;
      final senderKey = senderId.isNotEmpty ? senderId : senderName;
      final showAvatar = senderKey.isEmpty || senderKey != prevSenderKey;
      prevSenderKey = senderKey;

      list.add(
        _ForwardCombineItem(
          messageId: map['messageId']?.toString() ?? '',
          sourceChatId: map['sourceChatId']?.toString() ?? '',
          sourceSequence: map['sourceSequence']?.toString(),
          senderId: senderId,
          senderName: senderName,
          senderAvatar: senderAvatar,
          sendTime: _formatEnterpriseTime(rawTime),
          sentAt: parsedTime,
          showAvatar: showAvatar,
          preview: _buildPreview(strings, map['messageType'], map['content']),
          refMessageId: map['refMessageId']?.toString() ?? '',
          messageType: parsedMsgType,
          rawContent: map['content'],
          rawExtra: map['extra'],
        ),
      );
    }
    return list;
  }

  String _buildDateRangeLabel(List<_ForwardCombineItem> items) {
    final dates = items.map((e) => e.sentAt).whereType<DateTime>().toList();
    if (dates.isEmpty) {
      return '';
    }
    dates.sort();
    final first = dates.first;
    final last = dates.last;
    String fmt(DateTime dt) =>
        '${dt.year}年${dt.month.toString().padLeft(2, '0')}月${dt.day.toString().padLeft(2, '0')}日';
    if (first.year == last.year &&
        first.month == last.month &&
        first.day == last.day) {
      return fmt(first);
    }
    if (first.year == last.year) {
      return '${fmt(first)} - ${last.month.toString().padLeft(2, '0')}月${last.day.toString().padLeft(2, '0')}日';
    }
    return '${fmt(first)} - ${fmt(last)}';
  }

  Map<String, dynamic>? _parseForwardCombineBody(String raw) {
    final decoded = _decodeJson(raw);
    if (decoded is Map<String, dynamic> &&
        decoded['type']?.toString() == 'FORWARD_COMBINE') {
      return decoded;
    }
    if (decoded is Map<String, dynamic>) {
      final nestedContent = _decodeJson(decoded['content']);
      if (nestedContent is Map<String, dynamic> &&
          nestedContent['type']?.toString() == 'FORWARD_COMBINE') {
        return nestedContent;
      }
      final nestedBody = _decodeJson(decoded['body']);
      if (nestedBody is Map<String, dynamic> &&
          nestedBody['type']?.toString() == 'FORWARD_COMBINE') {
        return nestedBody;
      }
    }
    return null;
  }

  Object? _decodeJson(Object? raw) {
    if (raw is Map<String, dynamic>) {
      return raw;
    }
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    if (raw is! String) {
      return null;
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if ((!trimmed.startsWith('{') || !trimmed.endsWith('}')) &&
        (!trimmed.startsWith('[') || !trimmed.endsWith(']'))) {
      return null;
    }
    try {
      return jsonDecode(trimmed);
    } catch (_) {
      return null;
    }
  }

  String _buildPreview(
    AppLocalizations strings,
    Object? rawType,
    Object? content,
  ) {
    final messageType = rawType is num
        ? rawType.toInt()
        : int.tryParse(rawType?.toString() ?? '') ?? 0;
    if (messageType == 1 || messageType == 100 || messageType == 205) {
      final parsed = _decodeJson(content);
      if (parsed is Map<String, dynamic>) {
        final replyContent = parsed['replyContent']?.toString().trim() ?? '';
        if (replyContent.isNotEmpty) {
          return replyContent;
        }
        final nestedContent = parsed['content']?.toString().trim() ?? '';
        if (nestedContent.isNotEmpty) {
          return nestedContent;
        }
      }
      return content?.toString() ?? strings.chatPreviewMessage;
    }
    if (messageType == 9 || messageType == 106) {
      final parsed = _decodeJson(content);
      if (parsed is Map<String, dynamic>) {
        final innerType = parsed['type']?.toString() ?? '';
        if (innerType == 'FORWARD_COMBINE') {
          return strings.chatForwardCombine;
        }
        if (innerType == 'STICKER') {
          return strings.chatPreviewSticker;
        }
        if (innerType == 'CONTACT_CARD') {
          return strings.chatPreviewContactCard;
        }
      }
      return strings.chatPreviewMessage;
    }
    return switch (messageType) {
      2 || 101 => strings.chatPreviewImage,
      3 || 102 => strings.chatPreviewVoice,
      4 || 103 => strings.chatPreviewVideo,
      5 || 104 => strings.chatPreviewFile,
      6 || 105 => strings.chatPreviewLocation,
      7 || 107 => strings.chatPreviewEmoji,
      8 || 108 => strings.chatPreviewSticker,
      11 || 209 => '[通话记录]',
      _ => strings.chatPreviewMessage,
    };
  }

  String _formatEnterpriseTime(String? raw) {
    final strings = AppLocalizations.of(context);
    if (raw == null || raw.trim().isEmpty) {
      return '';
    }
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) {
      return raw.trim();
    }
    final local = parsed.toLocal();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final thatStart = DateTime(local.year, local.month, local.day);
    final diffDays = todayStart.difference(thatStart).inDays;
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    if (diffDays == 0) {
      return strings.chatForwardCombineDetailTodayAt('$hh:$mm');
    }
    if (diffDays == 1) {
      return strings.chatForwardCombineDetailYesterdayAt('$hh:$mm');
    }
    final mon = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    if (local.year == now.year) {
      return '$mon-$day $hh:$mm';
    }
    return '${local.year}-$mon-$day $hh:$mm';
  }

  Map<String, dynamic>? _mergeContentAndExtra(_ForwardCombineItem item) {
    final parsedContent = _decodeJson(item.rawContent);
    final parsedExtra = _decodeJson(item.rawExtra);
    if (parsedContent is Map<String, dynamic> &&
        parsedExtra is Map<String, dynamic>) {
      return <String, dynamic>{...parsedExtra, ...parsedContent};
    }
    if (parsedContent is Map<String, dynamic>) {
      return parsedContent;
    }
    if (parsedExtra is Map<String, dynamic>) {
      return parsedExtra;
    }
    return null;
  }

  Future<void> _openItem(_ForwardCombineItem item) async {
    final strings = AppLocalizations.of(context);
    final refMessageId = item.refMessageId.trim();
    if (refMessageId.isNotEmpty && refMessageId != '0') {
      final nextDepth = widget.args.depth + 1;
      if (nextDepth > _maxDepth) {
        _showError(strings.chatForwardCombineDetailQuoteTooDeep);
        return;
      }
      if (widget.args.trace.contains(refMessageId)) {
        _showError(strings.chatForwardCombineDetailCircularReference);
        return;
      }
      if (!mounted) {
        return;
      }
      final nestedTargetId = await context.pushNamed<String>(
        RouteNames.chatForwardCombineDetail,
        extra: ForwardCombineDetailRouteArgs(
          messageId: refMessageId,
          depth: nextDepth,
          trace: <String>[...widget.args.trace, refMessageId],
          currentChatId: widget.args.currentChatId,
        ),
      );
      if (nestedTargetId != null && nestedTargetId.trim().isNotEmpty && mounted) {
        Navigator.of(context).pop(nestedTargetId.trim());
      }
      return;
    }

    final contentMap = _mergeContentAndExtra(item);
    if (item.messageType == 2 || item.messageType == 101) {
      final imageUrl = _resolveImageUrl(item, contentMap);
      if (imageUrl.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => Dialog(
            backgroundColor: Colors.black,
            insetPadding: EdgeInsets.zero,
            child: Stack(
              children: [
                InteractiveViewer(
                  child: Center(
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      cacheManager: ImCacheManager.instance,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                Positioned(
                  top: 36,
                  right: 16,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ),
              ],
            ),
          ),
        );
        return;
      }
    }
    if (item.messageType == 4 || item.messageType == 103) {
      final videoUrl =
          contentMap?['url']?.toString().trim() ??
          contentMap?['videoUrl']?.toString().trim() ??
          (item.rawContent is String &&
                  item.rawContent.toString().trim().startsWith('http')
              ? item.rawContent.toString().trim()
              : '');
      final fileId = contentMap?['fileId']?.toString().trim() ?? '';
      if (videoUrl.isNotEmpty || fileId.isNotEmpty) {
        context.pushNamed(
          RouteNames.chatVideoPlayer,
          extra: VideoPlayerRouteArgs(
            url: videoUrl,
            fileId: fileId,
            title: contentMap?['fileName']?.toString().trim(),
          ),
        );
        return;
      }
    }
    if (item.messageType == 5 || item.messageType == 104) {
      final fileId = contentMap?['fileId']?.toString().trim() ?? '';
      final fileUrl =
          contentMap?['url']?.toString().trim() ??
          contentMap?['fileUrl']?.toString().trim() ??
          '';
      if (fileId.isNotEmpty || fileUrl.isNotEmpty) {
        final rawSize = contentMap?['fileSize'] ?? contentMap?['size'];
        final fileSize = rawSize is num
            ? rawSize.toInt()
            : int.tryParse(rawSize?.toString() ?? '') ?? 0;
        context.pushNamed(
          RouteNames.filePreview,
          extra: FilePreviewRouteArgs(
            fileId: fileId,
            fileName:
                contentMap?['fileName']?.toString().trim() ??
                contentMap?['name']?.toString().trim() ??
                strings.chatPreviewFile,
            mimeType: contentMap?['mimeType']?.toString().trim() ?? '',
            fileSize: fileSize,
            fileUrl: fileUrl.isEmpty ? null : fileUrl,
            sourceType: 'chat',
          ),
        );
        return;
      }
    }

    if ((item.messageType == 9 || item.messageType == 106) &&
        contentMap?['type']?.toString().trim().toUpperCase() == 'CONTACT_CARD') {
      final userId =
          contentMap?['userId']?.toString().trim() ??
          contentMap?['contactUserId']?.toString().trim() ??
          '';
      if (userId.isNotEmpty) {
        context.pushNamed(
          RouteNames.contactsProfile,
          pathParameters: <String, String>{'userId': userId},
          extra: <String, String>{
            'name':
                contentMap?['displayName']?.toString().trim() ??
                item.senderName,
            'departmentName': contentMap?['deptName']?.toString().trim() ?? '',
          },
        );
        return;
      }
    }

    final sourceChatId = item.sourceChatId.trim();
    final messageId = item.messageId.trim();
    if (sourceChatId.isEmpty || messageId.isEmpty) {
      _showError(strings.chatForwardCombineDetailInvalidParams);
      return;
    }

    // 若来源会话就是当前已打开的会话，直接返回该 ChatPage 并定位高亮，避免同 chatId 双实例状态冲突
    final currentChatId = widget.args.currentChatId?.trim() ?? '';
    if (currentChatId.isNotEmpty && currentChatId == sourceChatId) {
      Navigator.of(context).pop(messageId);
      return;
    }

    var conversation = ref
        .read(conversationListControllerProvider)
        .conversations
        .where((item) => item.chatId == sourceChatId)
        .firstOrNull;
    if (conversation == null) {
      await ref
          .read(conversationListControllerProvider.notifier)
          .syncIncrementally();
      if (!mounted) {
        return;
      }
      conversation = ref
          .read(conversationListControllerProvider)
          .conversations
          .where((item) => item.chatId == sourceChatId)
          .firstOrNull;
    }
    final entryArgs = ChatEntryArgs(
      chatId: sourceChatId,
      conversationType:
          conversation?.conversationType ?? ConversationType.direct,
      targetId: conversation?.targetId,
      title: conversation?.title,
      entryMode: ChatEntryMode.anchor,
      anchorSequence: item.sourceSequence?.trim().isNotEmpty == true
          ? item.sourceSequence!.trim()
          : null,
      anchorMessageId: item.sourceSequence?.trim().isNotEmpty == true
          ? null
          : messageId,
      highlightedMessageId: messageId,
    );
    if (!mounted) {
      return;
    }
    context.pushNamed(RouteNames.chat, extra: entryArgs);
  }

  String _resolveImageUrl(
    _ForwardCombineItem item,
    Map<String, dynamic>? contentMap,
  ) {
    final fromMap =
        contentMap?['thumbnailUrl']?.toString().trim() ??
        contentMap?['url']?.toString().trim() ??
        contentMap?['imageUrl']?.toString().trim() ??
        contentMap?['originUrl']?.toString().trim() ??
        '';
    if (fromMap.isNotEmpty) {
      return fromMap;
    }
    final raw = item.rawContent?.toString().trim() ?? '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    return '';
  }

  void _showError(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final hasHeader = _dateRangeLabel.isNotEmpty || _comment.trim().isNotEmpty;
    final headerCount = hasHeader ? 1 : 0;

    return Scaffold(
      appBar: ImSubPageAppBar(
        title: _title.isNotEmpty
            ? _title
            : strings.chatForwardCombineDetailTitle,
      ),
      backgroundColor: ThemeColors.surface(context),
      body: _loading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(
                    strings.chatForwardCombineDetailLoading,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF98A1B2),
                    ),
                  ),
                ],
              ),
            )
          : _items.isEmpty
          ? Center(
              child: Text(
                _emptyText,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF98A1B2),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: _items.length + headerCount,
              itemBuilder: (context, index) {
                if (hasHeader && index == 0) {
                  return _buildTopHeader();
                }
                final itemIndex = index - headerCount;
                final item = _items[itemIndex];
                final isLast = itemIndex == _items.length - 1;
                final nextShowsAvatar =
                    !isLast && _items[itemIndex + 1].showAvatar;
                return _buildWeChatRecordRow(
                  context,
                  item,
                  strings,
                  showDivider: !isLast && nextShowsAvatar,
                );
              },
            ),
    );
  }

  Widget _buildTopHeader() {
    return Column(
      children: [
        if (_dateRangeLabel.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Divider(height: 0.5, color: Color(0xFFE5E6EB)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    _dateRangeLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF86909C),
                    ),
                  ),
                ),
                const Expanded(
                  child: Divider(height: 0.5, color: Color(0xFFE5E6EB)),
                ),
              ],
            ),
          ),
        if (_comment.trim().isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F8FA),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE5E6EB)),
            ),
            child: Text(
              _comment.trim(),
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1F2329),
                height: 1.45,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWeChatRecordRow(
    BuildContext context,
    _ForwardCombineItem item,
    AppLocalizations strings, {
    required bool showDivider,
  }) {
    final displayName = item.senderName.isEmpty
        ? strings.chatPreviewUnknownSender
        : item.senderName;
    return InkWell(
      onTap: () => _openItem(item),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          item.showAvatar ? 12 : 4,
          16,
          showDivider ? 0 : 8,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.showAvatar)
              AppAvatar(
                name: displayName,
                avatarUrl: item.senderAvatar,
                seed: item.senderId.isNotEmpty ? item.senderId : displayName,
                size: 38,
                borderRadius: 6,
                fontSize: 15,
              )
            else
              const SizedBox(width: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.showAvatar) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6B7380),
                            ),
                          ),
                        ),
                        if (item.sendTime.isNotEmpty)
                          Text(
                            item.sendTime,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF98A1B2),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                  ],
                  _buildItemBody(context, item, strings),
                  if (showDivider) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 0.5, color: Color(0xFFECEEF2)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemBody(
    BuildContext context,
    _ForwardCombineItem item,
    AppLocalizations strings,
  ) {
    final contentMap = _mergeContentAndExtra(item);

    // 嵌套聊天记录
    if (item.refMessageId.trim().isNotEmpty &&
        item.refMessageId.trim() != '0') {
      return _buildMiniCard(
        icon: Icons.chat_bubble_outline_rounded,
        title: strings.chatForwardCombine,
        subtitle: strings.chatClickToViewDetail,
      );
    }

    // 图片消息
    if (item.messageType == 2 || item.messageType == 101) {
      final imageUrl = _resolveImageUrl(item, contentMap);
      if (imageUrl.isNotEmpty) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180, maxHeight: 200),
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              cacheManager: ImCacheManager.instance,
              memCacheWidth: 400,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                width: 140,
                height: 110,
                color: const Color(0xFFF3F4F6),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.image_outlined,
                  color: Color(0xFFB0B7C3),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                width: 140,
                height: 110,
                color: const Color(0xFFF3F4F6),
                alignment: Alignment.center,
                child: Text(
                  strings.chatPreviewImage,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF86909C),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    // 视频消息
    if (item.messageType == 4 || item.messageType == 103) {
      final fileName = contentMap?['fileName']?.toString().trim() ?? '';
      return _buildMiniCard(
        icon: Icons.play_circle_outline_rounded,
        title: fileName.isNotEmpty ? fileName : strings.chatPreviewVideo,
        subtitle: strings.chatPreviewVideo,
      );
    }

    // 文件消息
    if (item.messageType == 5 || item.messageType == 104) {
      final fileName =
          contentMap?['fileName']?.toString().trim() ??
          contentMap?['name']?.toString().trim() ??
          strings.chatPreviewFile;
      final rawSize = contentMap?['fileSize'] ?? contentMap?['size'];
      final sizeBytes = rawSize is num
          ? rawSize.toInt()
          : int.tryParse(rawSize?.toString() ?? '') ?? 0;
      return _buildMiniCard(
        icon: Icons.insert_drive_file_outlined,
        title: fileName,
        subtitle: sizeBytes > 0
            ? _formatFileSize(sizeBytes)
            : strings.chatPreviewFile,
      );
    }

    // 位置消息
    if (item.messageType == 6 || item.messageType == 105) {
      final locName =
          contentMap?['name']?.toString().trim() ??
          contentMap?['locationName']?.toString().trim() ??
          strings.chatPreviewLocation;
      final address =
          contentMap?['address']?.toString().trim() ??
          contentMap?['locationAddress']?.toString().trim() ??
          '';
      return _buildMiniCard(
        icon: Icons.location_on_outlined,
        title: locName,
        subtitle: address.isNotEmpty ? address : strings.chatPreviewLocation,
      );
    }

    // 贴纸
    if (item.messageType == 8 ||
        item.messageType == 108 ||
        (contentMap?['type']?.toString().toUpperCase() == 'STICKER')) {
      final stickerUrl =
          contentMap?['url']?.toString().trim() ??
          contentMap?['thumbUrl']?.toString().trim() ??
          '';
      if (stickerUrl.isNotEmpty) {
        return CachedNetworkImage(
          imageUrl: stickerUrl,
          cacheManager: ImCacheManager.instance,
          width: 84,
          height: 84,
          memCacheWidth: 180,
          fit: BoxFit.contain,
          errorWidget: (context, url, error) => Text(strings.chatPreviewSticker),
        );
      }
    }

    // 文本 / 引用回复
    if (item.messageType == 1 ||
        item.messageType == 100 ||
        item.messageType == 205) {
      final quotedSender =
          contentMap?['quotedSenderName']?.toString().trim() ??
          contentMap?['quoteSenderName']?.toString().trim() ??
          '';
      final quotedContent =
          contentMap?['quotedContent']?.toString().trim() ??
          contentMap?['quoteContent']?.toString().trim() ??
          '';
      final bodyText = item.preview.trim().isEmpty
          ? strings.chatPreviewMessage
          : item.preview.trim();
      if (quotedContent.isNotEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                quotedSender.isNotEmpty
                    ? '$quotedSender: $quotedContent'
                    : quotedContent,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF6B7380),
                  height: 1.35,
                ),
              ),
            ),
            Text(
              bodyText,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF1F2329),
                height: 1.45,
              ),
            ),
          ],
        );
      }
      return Text(
        bodyText,
        style: const TextStyle(
          fontSize: 15,
          color: Color(0xFF1F2329),
          height: 1.45,
        ),
      );
    }

    return Text(
      item.preview.trim().isEmpty
          ? strings.chatPreviewMessage
          : item.preview.trim(),
      style: const TextStyle(
        fontSize: 14,
        color: Color(0xFF4E5969),
        height: 1.45,
      ),
    );
  }

  Widget _buildMiniCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E6EB)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 24, color: const Color(0xFF4E5969)),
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
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1F2329),
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF86909C),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}

class _ForwardCombineItem {
  const _ForwardCombineItem({
    required this.messageId,
    required this.sourceChatId,
    required this.sourceSequence,
    required this.senderId,
    required this.senderName,
    required this.senderAvatar,
    required this.sendTime,
    required this.sentAt,
    required this.showAvatar,
    required this.preview,
    required this.refMessageId,
    required this.messageType,
    this.rawContent,
    this.rawExtra,
  });

  final String messageId;
  final String sourceChatId;
  final String? sourceSequence;
  final String senderId;
  final String senderName;
  final String senderAvatar;
  final String sendTime;
  final DateTime? sentAt;
  final bool showAvatar;
  final String preview;
  final String refMessageId;
  final int messageType;
  final Object? rawContent;
  final Object? rawExtra;
}
