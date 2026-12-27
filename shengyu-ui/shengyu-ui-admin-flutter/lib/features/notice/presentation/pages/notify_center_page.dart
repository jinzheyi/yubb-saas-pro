import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/notice/data/notice_api_client.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

class NotifyCenterPage extends ConsumerStatefulWidget {
  const NotifyCenterPage({super.key});

  @override
  ConsumerState<NotifyCenterPage> createState() => _NotifyCenterPageState();
}

class _NotifyCenterPageState extends ConsumerState<NotifyCenterPage> {
  bool? _readStatusFilter;
  bool _loading = true;
  bool _loadingMore = false;
  int _pageNo = 1;
  int _total = 0;
  Object? _error;
  List<NotifyMessageItem> _items = const [];

  static const _filterOptions = <ImFilterOption<bool?>>[
    ImFilterOption(value: null, label: '全部'),
    ImFilterOption(value: false, label: '未读'),
    ImFilterOption(value: true, label: '已读'),
  ];

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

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
      final res = await ref.read(noticeApiClientProvider).fetchNotifyPage(
            pageNo: reset ? 1 : _pageNo + 1,
            pageSize: 20,
            readStatus: _readStatusFilter,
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

  void _syncBadges() {
    unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
    ref.read(badgeServiceProvider.notifier).forceRefresh();
    unawaited(
      ref
          .read(badgeServiceProvider.notifier)
          .initBadgeData(ref.read(dioProvider)),
    );
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(noticeApiClientProvider).markAllNotifyRead();
      if (!mounted) return;
      _syncBadges();
      showImSnackBar(context, '已全部标记为已读');
      await _load(reset: true);
    } catch (e) {
      if (!mounted) return;
      if (!imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    }
  }

  Future<void> _onTapItem(NotifyMessageItem item) async {
    if (!item.readStatus) {
      try {
        await ref.read(noticeApiClientProvider).markNotifyRead([item.id]);
        _syncBadges();
      } catch (_) {}
    }
    if (!mounted) return;
    if (item.isBpmMessage) {
      final instanceId = item.bpmInstanceId;
      if (instanceId != null && instanceId.isNotEmpty) {
        await context.push(
          RoutePaths.bpmDetail,
          extra: (instanceId: instanceId, taskId: item.bpmTaskId),
        );
      } else {
        await context.push(RoutePaths.bpmCenter, extra: BpmTabKind.pending);
      }
    } else {
      final title = item.templateNickname?.isNotEmpty == true
          ? item.templateNickname!
          : '系统通知';
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.createTime != null && item.createTime!.isNotEmpty) ...[
                  Text(
                    item.createTime!,
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemeColors.emptyText(ctx),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SelectableText(
                  item.templateContent,
                  style: const TextStyle(fontSize: 14, height: 1.55),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('知道了'),
            ),
          ],
        ),
      );
    }
    if (mounted) {
      await _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(
        title: '站内通知',
        showBottomBorder: false,
        actions: [
          TextButton(
            onPressed: _markAllRead,
            style: TextButton.styleFrom(
              foregroundColor: ThemeColors.textSecondary(context),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: const Text('全部已读', style: TextStyle(fontSize: 14)),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: ThemeColors.surface(context),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: ImSegmentFilterBar<bool?>(
              options: _filterOptions,
              selected: _readStatusFilter,
              onSelected: (val) {
                setState(() => _readStatusFilter = val);
                _load(reset: true);
              },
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
                            icon: Icons.notifications_none_rounded,
                            message: '暂无站内通知',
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
                                        _buildNotifyItem(context, item),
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

  Widget _buildNotifyItem(BuildContext context, NotifyMessageItem item) {
    final title = item.templateNickname?.isNotEmpty == true
        ? item.templateNickname!
        : (item.isBpmMessage ? '审批通知' : '系统通知');
    return InkWell(
      onTap: () => _onTapItem(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!item.readStatus)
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
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          item.readStatus ? FontWeight.w400 : FontWeight.w600,
                      color: item.readStatus
                          ? ThemeColors.textSecondary(context)
                          : ThemeColors.textPrimary(context),
                    ),
                  ),
                ),
                if (item.createTime != null && item.createTime!.isNotEmpty) ...[
                  const SizedBox(width: 8),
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
            const SizedBox(height: 6),
            Text(
              item.templateContent,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                color: ThemeColors.textSecondary(context),
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
