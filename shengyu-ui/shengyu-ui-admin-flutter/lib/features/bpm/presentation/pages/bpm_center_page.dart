import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';

class BpmCenterPage extends ConsumerStatefulWidget {
  const BpmCenterPage({
    super.key,
    this.initialTab = BpmTabKind.pending,
  });

  final BpmTabKind initialTab;

  @override
  ConsumerState<BpmCenterPage> createState() => _BpmCenterPageState();
}

class _BpmCenterPageState extends ConsumerState<BpmCenterPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: BpmTabKind.values.length,
      vsync: this,
      initialIndex: BpmTabKind.values.indexOf(widget.initialTab),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pendingCountAsync = ref.watch(bpmPendingCountProvider);
    final pendingCount = pendingCountAsync.valueOrNull ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('审批中心'),
        actions: [
          IconButton(
            tooltip: '转办配置',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => context.push(RoutePaths.bpmDelegation),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: BpmTabKind.values.map((tab) {
            if (tab == BpmTabKind.pending && pendingCount > 0) {
              return Tab(text: '${tab.label} ($pendingCount)');
            }
            return Tab(text: tab.label);
          }).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: BpmTabKind.values.map((tab) => _BpmTaskTabView(tab: tab)).toList(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RoutePaths.bpmStart),
        icon: const Icon(Icons.add),
        label: const Text('发起审批'),
      ),
    );
  }
}

class _BpmTaskTabView extends ConsumerWidget {
  const _BpmTaskTabView({required this.tab});

  final BpmTabKind tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPage = ref.watch(bpmTaskListProvider(tab));
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(bpmTaskListProvider(tab));
        ref.invalidate(bpmPendingCountProvider);
        await ref.read(bpmTaskListProvider(tab).future);
      },
      child: asyncPage.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, size: 42, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('加载失败: $err', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.invalidate(bpmTaskListProvider(tab)),
                      child: const Text('重试'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        data: (page) {
          if (page.records.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 140),
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
                      SizedBox(height: 10),
                      Text('暂无审批记录', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: page.records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = page.records[index];
              return _BpmTaskCard(item: item, tab: tab);
            },
          );
        },
      ),
    );
  }
}

class _BpmTaskCard extends ConsumerWidget {
  const _BpmTaskCard({
    required this.item,
    required this.tab,
  });

  final BpmTaskItem item;
  final BpmTabKind tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusLabel = item.statusName ?? _fallbackStatusName(item.status);
    final statusColor = _statusColor(item.status);

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          await context.push(
            RoutePaths.bpmDetail,
            extra: (instanceId: item.instanceId, taskId: item.taskId),
          );
          ref.invalidate(bpmTaskListProvider(tab));
          ref.invalidate(bpmPendingCountProvider);
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.displayTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(fontSize: 11, color: statusColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (item.applicantName != null && item.applicantName!.isNotEmpty)
                Text(
                  '发起人：${item.applicantName}',
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              if (item.currentNodeName != null && item.currentNodeName!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '当前节点：${item.currentNodeName}',
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
              if (item.createTime != null && item.createTime!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    item.createTime!,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _fallbackStatusName(int? status) {
    return switch (status) {
      0 => '审批中',
      1 => '已通过',
      2 => '已拒绝',
      3 => '已撤销',
      _ => '处理中',
    };
  }

  Color _statusColor(int? status) {
    return switch (status) {
      1 => const Color(0xFF2BC98F),
      2 => const Color(0xFFE5484D),
      3 => Colors.grey,
      _ => const Color(0xFFFF8F2C),
    };
  }
}
