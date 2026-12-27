import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/notice/data/notice_api_client.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

class NoticeDetailPage extends ConsumerStatefulWidget {
  const NoticeDetailPage({super.key, required this.noticeId});

  final String noticeId;

  @override
  ConsumerState<NoticeDetailPage> createState() => _NoticeDetailPageState();
}

class _NoticeDetailPageState extends ConsumerState<NoticeDetailPage> {
  NoticeItem? _notice;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ref
          .read(noticeApiClientProvider)
          .fetchNoticeDetail(widget.noticeId);
      if (!mounted) return;
      setState(() {
        _notice = detail;
        _loading = false;
      });
      unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
      ref.read(badgeServiceProvider.notifier).forceRefresh();
      unawaited(
        ref
            .read(badgeServiceProvider.notifier)
            .initBadgeData(ref.read(dioProvider)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  String _stripHtml(String raw) {
    return raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColors.surface(context),
      appBar: const ImSubPageAppBar(title: '公告详情'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ImPageStateView.error(error: _error!, onRetry: _load)
              : _notice == null
                  ? ImPageStateView.empty(
                      icon: Icons.article_outlined,
                      message: '公告不存在或已关闭',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                      children: [
                        Text(
                          _notice!.title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: ThemeColors.textPrimary(context),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            ImStatusBadge(
                              label: _notice!.typeLabel,
                              color: ImBrandColors.primary,
                            ),
                            if (_notice!.createTime != null &&
                                _notice!.createTime!.isNotEmpty) ...[
                              const SizedBox(width: 10),
                              Text(
                                _notice!.createTime!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ThemeColors.emptyText(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Divider(
                            height: 0.5,
                            thickness: 0.5,
                            color: ThemeColors.divider(context)
                                .withValues(alpha: 0.7),
                          ),
                        ),
                        SelectableText(
                          _stripHtml(_notice!.content),
                          style: TextStyle(
                            fontSize: 15.5,
                            color: ThemeColors.textPrimary(context),
                            height: 1.75,
                          ),
                        ),
                      ],
                    ),
    );
  }
}
