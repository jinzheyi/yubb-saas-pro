import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/camera_capture_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/responsive/app_breakpoints.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_hybrid_form_renderer.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/pages/tenant_switch_page.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/launchers/workbench_app_launcher.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/primary_page_scaffold.dart';

/// IM 端工作台：严格复用消息 / 通讯录 / 我页面的 `PrimaryPageScaffold`、
/// `PrimarySearchBar`、`PrimaryActionButton`、`PrimarySectionCard` 与 `ThemeColors` 设计规范。
class WorkbenchPage extends ConsumerWidget {
  const WorkbenchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      BpmHybridWebViewPool.instance.prewarm();
    });
    final state = ref.watch(workbenchHomeProvider);
    final snapshot = state.snapshot;
    final isWide = context.isWideLayout;
    final lang = Localizations.localeOf(context).languageCode;
    final tenantName = snapshot?.tenantName.isNotEmpty == true
        ? snapshot!.tenantName
        : '工作台';

    return SafeArea(
      bottom: false,
      child: PrimaryPageScaffold(
        title: tenantName,
        actions: [
          _TenantSwitchAction(
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TenantSwitchPage(),
                ),
              );
            },
          ),
          PrimaryActionButton(
            icon: AppIconKind.qr,
            onTap: () => context.push(
              RoutePaths.chatCameraCapture,
              extra: const CameraCaptureRouteArgs(
                initialMode: CameraCaptureMode.qrScan,
              ),
            ),
          ),
          _NotifyActionButton(
            unreadCount: snapshot?.summary.unreadNotifyCount ?? 0,
            onTap: () async {
              await context.push(RoutePaths.notifyCenter);
              ref.read(workbenchHomeProvider.notifier).refresh();
            },
          ),
        ],
        searchBar: PrimarySearchBar(
          hintText: '搜索应用、审批、公告',
          onTap: () => context.push(RoutePaths.workbenchSearch),
        ),
        body: state.isLoading && snapshot == null
            ? const Center(child: CircularProgressIndicator())
            : snapshot == null
                ? ImPageStateView(
                    icon: Icons.cloud_off_rounded,
                    message: state.errorMessage?.isNotEmpty == true
                        ? state.errorMessage!
                        : '加载失败，请检查网络',
                    actionLabel: '重新加载',
                    onAction: () =>
                        ref.read(workbenchHomeProvider.notifier).refresh(),
                  )
                : RefreshIndicator(
                    onRefresh: () =>
                        ref.read(workbenchHomeProvider.notifier).refresh(),
                    child: isWide
                        ? _WideWorkbenchBody(
                            snapshot: snapshot,
                            languageCode: lang,
                          )
                        : _MobileWorkbenchBody(
                            snapshot: snapshot,
                            languageCode: lang,
                          ),
                  ),
      ),
    );
  }
}

class _TenantSwitchAction extends StatelessWidget {
  const _TenantSwitchAction({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ThemeColors.surface(context),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: ThemeColors.divider(context).withValues(alpha: 0.85),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.swap_horiz_rounded,
                size: 15,
                color: ThemeColors.textPrimary(context),
              ),
              const SizedBox(width: 4),
              Text(
                '切换',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotifyActionButton extends StatelessWidget {
  const _NotifyActionButton({
    required this.unreadCount,
    required this.onTap,
  });

  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: ThemeColors.surface(context),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: ThemeColors.divider(context).withValues(alpha: 0.85),
                    width: 0.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: 18,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
            ),
          ),
          if (unreadCount > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                constraints: const BoxConstraints(minWidth: 15),
                decoration: BoxDecoration(
                  color: const Color(0xFFF54A45),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MobileWorkbenchBody extends StatelessWidget {
  const _MobileWorkbenchBody({
    required this.snapshot,
    required this.languageCode,
  });

  final WorkbenchHomeSnapshot snapshot;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _ApprovalSummarySection(summary: snapshot.summary),
        if (snapshot.recentNotices.isNotEmpty) ...[
          const SizedBox(height: 12),
          _NoticeStripSection(notices: snapshot.recentNotices),
        ],
        if (snapshot.quickProcesses.isNotEmpty) ...[
          const SizedBox(height: 12),
          _QuickLaunchSection(processes: snapshot.quickProcesses),
        ],
        const SizedBox(height: 12),
        _AppGridSection(
          title: '常用应用',
          items: snapshot.commonApps,
          languageCode: languageCode,
          emptyHint: '点击右上角编辑添加常用应用',
          trailing: TextButton(
            onPressed: () => context.push(RoutePaths.workbenchEdit),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              foregroundColor: ThemeColors.textSecondary(context),
            ),
            child: const Text('编辑', style: TextStyle(fontSize: 13)),
          ),
        ),
        for (final group in snapshot.groups)
          if (group.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            _AppGridSection(
              title: group.localizedName(languageCode),
              items: group.items,
              languageCode: languageCode,
            ),
          ],
      ],
    );
  }
}

class _WideWorkbenchBody extends StatelessWidget {
  const _WideWorkbenchBody({
    required this.snapshot,
    required this.languageCode,
  });

  final WorkbenchHomeSnapshot snapshot;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ApprovalSummarySection(summary: snapshot.summary),
                if (snapshot.quickProcesses.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _QuickLaunchSection(processes: snapshot.quickProcesses),
                ],
                const SizedBox(height: 12),
                _AppGridSection(
                  title: '常用应用',
                  items: snapshot.commonApps,
                  languageCode: languageCode,
                  crossAxisCount: 5,
                  emptyHint: '点击右上角编辑添加常用应用',
                  trailing: TextButton(
                    onPressed: () => context.push(RoutePaths.workbenchEdit),
                    child: const Text('编辑'),
                  ),
                ),
                for (final group in snapshot.groups)
                  if (group.items.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _AppGridSection(
                      title: group.localizedName(languageCode),
                      items: group.items,
                      languageCode: languageCode,
                      crossAxisCount: 5,
                    ),
                  ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WideNoticePanel(notices: snapshot.recentNotices),
                const SizedBox(height: 12),
                _WideQuickEntryCard(summary: snapshot.summary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovalSummarySection extends ConsumerWidget {
  const _ApprovalSummarySection({required this.summary});

  final WorkbenchSummary summary;

  Future<void> _openBpmTab(
    BuildContext context,
    WidgetRef ref,
    BpmTabKind tab,
  ) async {
    await context.push(RoutePaths.bpmCenter, extra: tab);
    if (context.mounted) {
      ref.read(workbenchHomeProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dividerColor = ThemeColors.divider(context).withValues(alpha: 0.45);
    return PrimarySectionCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _SummaryMetric(
              label: '待我审批',
              count: summary.pendingApprovalCount,
              primaryHighlight: summary.pendingApprovalCount > 0,
              onTap: () => _openBpmTab(context, ref, BpmTabKind.pending),
            ),
            VerticalDivider(width: 1, thickness: 1, color: dividerColor),
            _SummaryMetric(
              label: '我发起的',
              count: summary.myApplicationCount,
              onTap: () => _openBpmTab(context, ref, BpmTabKind.myApplication),
            ),
            VerticalDivider(width: 1, thickness: 1, color: dividerColor),
            _SummaryMetric(
              label: '抄送我的',
              count: summary.ccCount,
              onTap: () => _openBpmTab(context, ref, BpmTabKind.cc),
            ),
            VerticalDivider(width: 1, thickness: 1, color: dividerColor),
            _SummaryMetric(
              label: '草稿箱',
              count: summary.draftCount,
              onTap: () => _openBpmTab(context, ref, BpmTabKind.draft),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.count,
    required this.onTap,
    this.primaryHighlight = false,
  });

  final String label;
  final int count;
  final VoidCallback onTap;
  final bool primaryHighlight;

  @override
  Widget build(BuildContext context) {
    final numberColor = primaryHighlight
        ? Theme.of(context).colorScheme.primary
        : ThemeColors.textPrimary(context);

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: numberColor,
                      height: 1.2,
                    ),
                  ),
                  if (primaryHighlight)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(left: 3, bottom: 10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF54A45),
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: ThemeColors.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeStripSection extends ConsumerWidget {
  const _NoticeStripSection({required this.notices});

  final List<WorkbenchNoticeBrief> notices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final first = notices.first;
    return PrimarySectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          await context.push(RoutePaths.noticeDetail, extra: first.id);
          if (context.mounted) {
            ref.read(workbenchHomeProvider.notifier).refresh();
          }
        },
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: ThemeColors.noticeBg(context),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '公告',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: ThemeColors.noticeText(context),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (!first.readFlag)
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(right: 6),
                decoration: const BoxDecoration(
                  color: Color(0xFFF54A45),
                  shape: BoxShape.circle,
                ),
              ),
            Expanded(
              child: Text(
                first.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
            ),
            GestureDetector(
              onTap: () => context.push(RoutePaths.noticeList),
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '全部',
                      style: TextStyle(
                        fontSize: 12,
                        color: ThemeColors.textSecondary(context),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: ThemeColors.chevronColor(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickLaunchSection extends StatelessWidget {
  const _QuickLaunchSection({required this.processes});

  final List<WorkbenchQuickProcess> processes;

  @override
  Widget build(BuildContext context) {
    return PrimarySectionCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '常用审批',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () async {
                  await context.push(RoutePaths.bpmStart);
                  if (context.mounted) {
                    ProviderScope.containerOf(context, listen: false)
                        .read(workbenchHomeProvider.notifier)
                        .refresh();
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '全部流程',
                      style: TextStyle(
                        fontSize: 12,
                        color: ThemeColors.textSecondary(context),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: ThemeColors.chevronColor(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: processes.map((proc) {
              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () async {
                  await context.push(
                    RoutePaths.bpmStartForm,
                    extra: BpmProcessItem(
                      id: proc.processId,
                      name: proc.processName,
                      icon: proc.processIcon,
                      remark: proc.remark,
                    ),
                  );
                  if (context.mounted) {
                    ProviderScope.containerOf(context, listen: false)
                        .read(workbenchHomeProvider.notifier)
                        .refresh();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: ThemeColors.surfaceDim(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (proc.favorite)
                        const Padding(
                          padding: EdgeInsets.only(right: 5),
                          child: Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      Text(
                        proc.processName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: ThemeColors.textPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _AppGridSection extends StatelessWidget {
  const _AppGridSection({
    required this.title,
    required this.items,
    required this.languageCode,
    this.crossAxisCount = 4,
    this.trailing,
    this.emptyHint,
  });

  final String title;
  final List<WorkbenchAppItem> items;
  final String languageCode;
  final int crossAxisCount;
  final Widget? trailing;
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    return PrimarySectionCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
              const Spacer(),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Text(
                  emptyHint ?? '暂无应用',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: ThemeColors.emptyText(context),
                  ),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 12,
                crossAxisSpacing: 8,
                childAspectRatio: 0.95,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final app = items[index];
                return _WorkbenchAppTile(
                  app: app,
                  label: app.localizedName(languageCode),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _WorkbenchAppTile extends ConsumerWidget {
  const _WorkbenchAppTile({
    required this.app,
    required this.label,
  });

  final WorkbenchAppItem app;
  final String label;

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return const Color(0xFF246BFD);
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse(
      cleaned.length == 6 ? 'FF$cleaned' : cleaned,
      radix: 16,
    );
    return value != null ? Color(value) : const Color(0xFF246BFD);
  }

  IconData _resolveIcon(String? key) {
    return switch (key) {
      'approval' => Icons.fact_check_outlined,
      'launch' => Icons.edit_document,
      'delegation' => Icons.swap_horiz_rounded,
      'notice' => Icons.article_outlined,
      'notify' => Icons.notifications_none_rounded,
      'files' => Icons.folder_open_rounded,
      'meeting' => Icons.videocam_outlined,
      'scan' => Icons.qr_code_scanner_rounded,
      'plugin' => Icons.extension_outlined,
      _ => Icons.apps_rounded,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = _parseColor(app.iconColor);
    final isExpired = app.plugStatusTag == 'EXPIRED';

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        await WorkbenchAppLauncher.launch(context, app);
        if (context.mounted) {
          ref.read(workbenchHomeProvider.notifier).refresh();
        }
      },
      child: Opacity(
        opacity: isExpired ? 0.5 : 1.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_resolveIcon(app.iconKey), color: color, size: 21),
                ),
                if (app.badgeCount > 0)
                  Positioned(
                    right: -6,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(minWidth: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF54A45),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        app.badgeCount > 99 ? '99+' : '${app.badgeCount}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (app.plugStatusTag != null)
                  Positioned(
                    right: -8,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isExpired
                            ? Colors.grey.shade700
                            : const Color(0xFFF59E0B),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isExpired ? '已到期' : '将到期',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: ThemeColors.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WideNoticePanel extends StatelessWidget {
  const _WideNoticePanel({required this.notices});

  final List<WorkbenchNoticeBrief> notices;

  @override
  Widget build(BuildContext context) {
    return PrimarySectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '企业公告',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ThemeColors.textPrimary(context),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.push(RoutePaths.noticeList),
                child: const Text('查看全部'),
              ),
            ],
          ),
          if (notices.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  '暂无公告',
                  style: TextStyle(color: ThemeColors.emptyText(context)),
                ),
              ),
            )
          else
            for (final notice in notices)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.circle,
                  size: 7,
                  color: notice.readFlag
                      ? ThemeColors.chevronColor(context)
                      : const Color(0xFFF54A45),
                ),
                title: Text(
                  notice.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: ThemeColors.textPrimary(context)),
                ),
                subtitle: notice.createTime != null
                    ? Text(
                        notice.createTime!,
                        style: TextStyle(
                          fontSize: 11,
                          color: ThemeColors.textSecondary(context),
                        ),
                      )
                    : null,
                onTap: () async {
                  await context.push(RoutePaths.noticeDetail, extra: notice.id);
                  if (context.mounted) {
                    ProviderScope.containerOf(context, listen: false)
                        .read(workbenchHomeProvider.notifier)
                        .refresh();
                  }
                },
              ),
        ],
      ),
    );
  }
}

class _WideQuickEntryCard extends StatelessWidget {
  const _WideQuickEntryCard({required this.summary});

  final WorkbenchSummary summary;

  @override
  Widget build(BuildContext context) {
    return PrimarySectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '快捷协同',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: ThemeColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.notifications_none_rounded,
              color: ThemeColors.textPrimary(context),
            ),
            title: Text(
              '站内通知中心',
              style: TextStyle(color: ThemeColors.textPrimary(context)),
            ),
            trailing: summary.unreadNotifyCount > 0
                ? Badge.count(count: summary.unreadNotifyCount)
                : Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: ThemeColors.chevronColor(context),
                  ),
            onTap: () async {
              await context.push(RoutePaths.notifyCenter);
              if (context.mounted) {
                ProviderScope.containerOf(context, listen: false)
                    .read(workbenchHomeProvider.notifier)
                    .refresh();
              }
            },
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.folder_open_rounded,
              color: ThemeColors.textPrimary(context),
            ),
            title: Text(
              '企业文件汇总',
              style: TextStyle(color: ThemeColors.textPrimary(context)),
            ),
            trailing: Icon(
              Icons.chevron_right,
              size: 18,
              color: ThemeColors.chevronColor(context),
            ),
            onTap: () => context.push(RoutePaths.enterpriseFiles),
          ),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.videocam_outlined,
              color: ThemeColors.textPrimary(context),
            ),
            title: Text(
              '发起即时会议',
              style: TextStyle(color: ThemeColors.textPrimary(context)),
            ),
            trailing: Icon(
              Icons.chevron_right,
              size: 18,
              color: ThemeColors.chevronColor(context),
            ),
            onTap: () => context.push(RoutePaths.instantMeeting),
          ),
        ],
      ),
    );
  }
}
