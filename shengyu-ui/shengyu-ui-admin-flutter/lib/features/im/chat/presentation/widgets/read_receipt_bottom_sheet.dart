import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/read_receipt_detail_item.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/read_receipt_summary.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/repositories/message_repository.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/utils/im_avatar.dart';

/// 消息已读回执底部弹窗
class ReadReceiptBottomSheet extends StatefulWidget {
  const ReadReceiptBottomSheet({
    super.key,
    required this.messageId,
    required this.chatTitle,
    required this.messagePreview,
    required this.isVoiceMessage,
    this.initialSummary,
    required this.repository,
    required this.onSummaryLoaded,
    required this.onShowNotice,
  });

  final String messageId;
  final String chatTitle;
  final String messagePreview;
  final bool isVoiceMessage;
  final ReadReceiptSummary? initialSummary;
  final MessageRepository repository;
  final ValueChanged<ReadReceiptSummary?> onSummaryLoaded;
  final ValueChanged<String> onShowNotice;

  @override
  State<ReadReceiptBottomSheet> createState() => _ReadReceiptBottomSheetState();
}

class _ReadReceiptBottomSheetState extends State<ReadReceiptBottomSheet> {
  static const int _pageSize = 20;

  ReadReceiptSummary? _summary;
  List<ReadReceiptDetailItem> _items = const <ReadReceiptDetailItem>[];
  final Map<String, List<ReadReceiptDetailItem>> _tabItemsCache =
      <String, List<ReadReceiptDetailItem>>{};
  final Map<String, bool> _tabHasMoreCache = <String, bool>{};
  final Map<String, int> _tabPageNoCache = <String, int>{};
  String _selectedTab = 'read';
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _pageNo = 1;
  String? _error;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_handleScroll);
    _load();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadingMore = false;
      _hasMore = true;
      _pageNo = 1;
      _selectedTab = 'read';
      _error = null;
      _summary = widget.initialSummary;
    });
    try {
      // 移除人工 200ms 延迟；无初始摘要时并行请求摘要与首屏已读列表，缩短弹窗首屏耗时
      final ReadReceiptSummary? summary;
      final List<ReadReceiptDetailItem> items;
      if (widget.initialSummary != null) {
        summary = widget.initialSummary;
        items = await widget.repository.getReadReceiptDetail(
          messageId: widget.messageId,
          status: 'read',
          pageNo: 1,
          pageSize: _pageSize,
        );
      } else {
        final results = await Future.wait<Object?>([
          widget.repository.getReadReceiptSummary(
            messageId: widget.messageId,
          ),
          widget.repository.getReadReceiptDetail(
            messageId: widget.messageId,
            status: 'read',
            pageNo: 1,
            pageSize: _pageSize,
          ),
        ]);
        summary = results[0] as ReadReceiptSummary?;
        items = results[1] as List<ReadReceiptDetailItem>;
      }
      if (summary == null) {
        if (!mounted) {
          return;
        }
        widget.onSummaryLoaded(null);
        widget.onShowNotice(
          AppLocalizations.of(context).chatReadReceiptDataLoading,
        );
        Navigator.of(context).pop();
        return;
      }
      widget.onSummaryLoaded(summary);
      if (!mounted) {
        return;
      }
      final total = summary.readCount;
      final hasMore = items.length < total;
      final nextPageNo = items.isNotEmpty ? 2 : 1;
      _tabItemsCache['read'] = items;
      _tabHasMoreCache['read'] = hasMore;
      _tabPageNoCache['read'] = nextPageNo;
      setState(() {
        _summary = summary;
        _selectedTab = 'read';
        _items = items;
        _hasMore = hasMore;
        _pageNo = nextPageNo;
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

  Future<void> _switchTab(String value) async {
    if (_selectedTab == value) {
      return;
    }
    final cachedItems = _tabItemsCache[value];
    if (cachedItems != null) {
      setState(() {
        _selectedTab = value;
        _items = cachedItems;
        _hasMore = _tabHasMoreCache[value] ?? false;
        _pageNo = _tabPageNoCache[value] ?? 1;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _selectedTab = value;
      _loading = true;
      _loadingMore = false;
      _hasMore = true;
      _pageNo = 1;
      _error = null;
    });
    try {
      final items = await widget.repository.getReadReceiptDetail(
        messageId: widget.messageId,
        status: value,
        pageNo: 1,
        pageSize: _pageSize,
      );
      if (!mounted) {
        return;
      }
      final total = value == 'read'
          ? (_summary?.readCount ?? 0)
          : (_summary?.unreadCount ?? 0);
      final hasMore = items.length < total;
      final nextPageNo = items.isNotEmpty ? 2 : 1;
      _tabItemsCache[value] = items;
      _tabHasMoreCache[value] = hasMore;
      _tabPageNoCache[value] = nextPageNo;
      setState(() {
        _items = items;
        _hasMore = hasMore;
        _pageNo = nextPageNo;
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

  void _handleScroll() {
    if (!_scrollController.hasClients ||
        _loading ||
        _loadingMore ||
        !_hasMore ||
        _error != null) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - 48) {
      return;
    }
    _loadMore();
  }

  Future<void> _loadMore() async {
    setState(() {
      _loadingMore = true;
    });
    try {
      final items = await widget.repository.getReadReceiptDetail(
        messageId: widget.messageId,
        status: _selectedTab,
        pageNo: _pageNo,
        pageSize: _pageSize,
      );
      if (!mounted) {
        return;
      }
      final total = _selectedTab == 'read'
          ? (_summary?.readCount ?? 0)
          : (_summary?.unreadCount ?? 0);
      final merged = <ReadReceiptDetailItem>[..._items, ...items];
      final nextPageNo = items.isNotEmpty ? _pageNo + 1 : _pageNo;
      final hasMore = merged.length < total && items.isNotEmpty;
      _tabItemsCache[_selectedTab] = merged;
      _tabHasMoreCache[_selectedTab] = hasMore;
      _tabPageNoCache[_selectedTab] = nextPageNo;
      setState(() {
        _items = merged;
        _pageNo = nextPageNo;
        _hasMore = hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingMore = false;
        _hasMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final viewInsets = MediaQuery.of(context).viewInsets;
    final readCount = _summary?.readCount ?? 0;
    final unreadCount = _summary?.unreadCount ?? 0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: Container(
          height: 428,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.chatReadReceiptTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ThemeColors.textPrimary(context),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          strings.chatReadReceiptClose,
                          style: TextStyle(
                            fontSize: 14,
                            color: ThemeColors.textSecondary(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 0.5, color: ThemeColors.divider(context)),
              if (widget.isVoiceMessage)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      strings.chatReadReceiptVoiceHint,
                      style: TextStyle(
                        fontSize: 11,
                        height: 16 / 11,
                        color: ThemeColors.textSecondary(context),
                      ),
                    ),
                  ),
                ),
              Container(
                margin: EdgeInsets.fromLTRB(
                  16,
                  widget.isVoiceMessage ? 6 : 10,
                  16,
                  0,
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 120,
                      child: ReadReceiptTabSummary(
                        label: strings.chatReadReceiptReadLabel,
                        count: readCount,
                        active: _selectedTab == 'read',
                        onTap: () => _switchTab('read'),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 28,
                      color: ThemeColors.divider(context),
                    ),
                    SizedBox(
                      width: 120,
                      child: ReadReceiptTabSummary(
                        label: strings.chatReadReceiptUnreadTab,
                        count: unreadCount,
                        active: _selectedTab == 'unread',
                        onTap: () => _switchTab('unread'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Builder(
                  builder: (context) {
                    if (_loading) {
                      return Center(
                        child: Text(
                          strings.chatReadReceiptLoading,
                          style: TextStyle(
                            fontSize: 12,
                            color: ThemeColors.textSecondary(context),
                          ),
                        ),
                      );
                    }
                    if (_error != null) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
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
                    if (_items.isEmpty) {
                      return Center(
                        child: Text(
                          _selectedTab == 'read'
                              ? strings.chatReadReceiptEmptyRead
                              : strings.chatReadReceiptEmptyUnread,
                          style: TextStyle(
                            color: ThemeColors.textSecondary(context),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(0, 4, 0, 12),
                      itemBuilder: (context, index) {
                        if (index == _items.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Center(
                              child: Text(
                                _loadingMore
                                    ? strings.chatReadReceiptLoading
                                    : strings.chatReadReceiptNoMore,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ThemeColors.textSecondary(context),
                                ),
                              ),
                            ),
                          );
                        }
                        final item = _items[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: item.avatar.trim().isEmpty
                                      ? DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: getUserAvatarColor(
                                              item.userId,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              getAvatarText(item.userName),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        )
                                      : Image.network(
                                          item.avatar,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.userName.trim().isEmpty
                                          ? item.userId
                                          : item.userName,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: ThemeColors.textPrimary(context),
                                      ),
                                    ),
                                    if (_selectedTab == 'read' &&
                                        _buildReadTime(item).isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        _buildReadTime(item),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: ThemeColors.textSecondary(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 0),
                      itemCount:
                          _items.length +
                          ((_loadingMore || !_hasMore) && _items.isNotEmpty
                              ? 1
                              : 0),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _buildReadTime(ReadReceiptDetailItem item) {
    if (_selectedTab != 'read') {
      return '';
    }
    final time = item.readTime;
    if (time == null) {
      return '';
    }
    final strings = AppLocalizations.of(context);
    final now = DateTime.now();
    final diff = now.difference(time);
    if (!diff.isNegative && diff < const Duration(minutes: 1)) {
      return strings.chatReadReceiptJustNow;
    }
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(time.year, time.month, time.day);
    final days = today.difference(messageDay).inDays;
    if (days == 0) {
      return strings.chatReadReceiptTodayAt('$hh:$mm');
    }
    if (days == 1) {
      return strings.chatReadReceiptYesterdayAt('$hh:$mm');
    }
    final yyyy = time.year.toString().padLeft(4, '0');
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    return '$yyyy-$month-$day $hh:$mm';
  }
}

class ReadReceiptTabSummary extends StatelessWidget {
  const ReadReceiptTabSummary({
    super.key,
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: ThemeColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active
                  ? const Color(0xFF246BFD)
                  : ThemeColors.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}
