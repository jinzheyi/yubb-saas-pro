import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/notice/data/notice_api_client.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

enum _NoticeFilter { all, unread, announcement, notification }

class NoticeListPage extends ConsumerStatefulWidget {
  const NoticeListPage({super.key});

  @override
  ConsumerState<NoticeListPage> createState() => _NoticeListPageState();
}

class _NoticeListPageState extends ConsumerState<NoticeListPage> {
  final _searchCtrl = TextEditingController();
  _NoticeFilter _filter = _NoticeFilter.all;
  bool _loading = true;
  bool _loadingMore = false;
  int _pageNo = 1;
  int _total = 0;
  Object? _error;
  List<NoticeItem> _items = const [];

  static const _filterOptions = <ImFilterOption<_NoticeFilter>>[
    ImFilterOption(value: _NoticeFilter.all, label: '全部'),
    ImFilterOption(value: _NoticeFilter.unread, label: '未读'),
    ImFilterOption(value: _NoticeFilter.announcement, label: '公告'),
    ImFilterOption(value: _NoticeFilter.notification, label: '通知'),
  ];

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int? get _typeParam => switch (_filter) {
        _NoticeFilter.announcement => 2,
        _NoticeFilter.notification => 1,
        _ => null,
      };

  bool get _onlyUnread => _filter == _NoticeFilter.unread;

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _pageNo = 1;
      });
    } else {
      if (_loadingMore || _items.length >= _total) return;
      setState(() => _loadingMore = true);
    }
    try {
      final res = await ref.read(noticeApiClientProvider).fetchNoticePage(
            pageNo: reset ? 1 : _pageNo + 1,
            pageSize: 20,
            type: _typeParam,
            title: _searchCtrl.text,
            onlyUnread: _onlyUnread,
          );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items = res.list;
          _pageNo = 1;
        } else {
          _items = [..._items, ...res.list];
          _pageNo += 1;
        }
        _total = res.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: const ImSubPageAppBar(title: '企业公告', showBottomBorder: false),
      body: Column(
        children: [
          Container(
            color: ThemeColors.surface(context),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                ImSearchField(
                  controller: _searchCtrl,
                  hintText: '搜索公告标题',
                  onSubmitted: (_) => _load(reset: true),
                  onClear: () => _load(reset: true),
                ),
                const SizedBox(height: 10),
                ImSegmentFilterBar<_NoticeFilter>(
                  options: _filterOptions,
                  selected: _filter,
                  onSelected: (val) {
                    setState(() => _filter = val);
                    _load(reset: true);
                  },
                ),
              ],
            ),
          ),
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: ThemeColors.divider(context).withValues(alpha: 0.7),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ImPageStateView.error(
                        error: _error!,
                        onRetry: () => _load(reset: true),
                      )
                    : _items.isEmpty
                        ? ImPageStateView.empty(
                            icon: Icons.campaign_outlined,
                            message: '暂无企业公告',
                          )
                        : RefreshIndicator(
                            onRefresh: () => _load(reset: true),
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (n) {
                                if (n.metrics.pixels >=
                                    n.metrics.maxScrollExtent - 160) {
                                  _load(reset: false);
                                }
                                return false;
                              },
                              child: ListView(
                                padding: const EdgeInsets.only(top: 10, bottom: 24),
                                children: [
                                  ImGroupedSection(
                                    dividerIndent: 16,
                                    children: [
                                      for (final item in _items)
                                        _buildNoticeItem(context, item),
                                    ],
                                  ),
                                  if (_loadingMore)
                                    const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoticeItem(BuildContext context, NoticeItem item) {
    return InkWell(
      onTap: () async {
        await context.push(RoutePaths.noticeDetail, extra: item.id);
        if (!mounted) return;
        ref.read(workbenchHomeProvider.notifier).refresh();
        _load(reset: true);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!item.readFlag)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: const BoxDecoration(
                      color: ImBrandColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          item.readFlag ? FontWeight.w400 : FontWeight.w600,
                      color: item.readFlag
                          ? ThemeColors.textSecondary(context)
                          : ThemeColors.textPrimary(context),
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: ThemeColors.chevronColor(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ImStatusBadge(
                  label: item.typeLabel,
                  color: ImBrandColors.primary,
                ),
                if (item.createTime != null && item.createTime!.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Text(
                    item.createTime!,
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemeColors.emptyText(context),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
