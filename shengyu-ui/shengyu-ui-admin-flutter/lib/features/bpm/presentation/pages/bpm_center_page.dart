import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/pages/bpm_detail_page.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

/// 审批办理中心：严格对齐 Web 5 大页签（待我审批 / 我发起的 / 抄送我的 / 我已审批 / 草稿箱）
/// 采用企微/钉钉级干净审批单卡片与圣钰 IM 统一视觉规范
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
  /// Tab 0 = 发起流程（1:1 对齐 Web `approve/center/index.vue` 6 大页签），Tab 1..5 对应 BpmTabKind.values
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _launchSearchCtrl = TextEditingController();
  Timer? _searchDebounce;
  String _keyword = '';
  String _launchKeyword = '';
  String _selectedLaunchCategory = 'ALL';
  String _createBy = '';
  int? _instanceState;
  String? _processCategoryId;
  DateTime? _beginDate;
  DateTime? _endDate;
  bool _timeoutOnly = false;
  bool _batchMode = false;
  bool _batchExecuting = false;
  final Set<String> _selectedTaskIds = {};

  ({String instanceId, String? taskId})? _selectedDetail;

  final Map<BpmTabKind, _TabPageState> _tabStates = {
    for (final tab in BpmTabKind.values) tab: _TabPageState(),
  };

  final Map<BpmTabKind, int> _tabCounts = {
    for (final tab in BpmTabKind.values) tab: 0,
  };

  bool get _isLaunchTab => _tabController.index == 0;
  BpmTabKind get _currentTab => _isLaunchTab
      ? BpmTabKind.pending
      : BpmTabKind.values[_tabController.index - 1];

  int get _activeFilterCount {
    var count = 0;
    if (_createBy.trim().isNotEmpty && _currentTab != BpmTabKind.myApplication) {
      count++;
    }
    if (_instanceState != null && _currentTab != BpmTabKind.draft) count++;
    if (_processCategoryId != null && _processCategoryId!.isNotEmpty) count++;
    if (_beginDate != null || _endDate != null) count++;
    if (_timeoutOnly) count++;
    return count;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: BpmTabKind.values.length + 1,
      vsync: this,
      initialIndex: BpmTabKind.values.indexOf(widget.initialTab) + 1,
    );
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      if (_isLaunchTab) {
        if (_batchMode) {
          setState(() {
            _batchMode = false;
            _selectedTaskIds.clear();
          });
        } else {
          setState(() {});
        }
        return;
      }
      final tab = _currentTab;
      if (tab != BpmTabKind.pending && _batchMode) {
        setState(() {
          _batchMode = false;
          _selectedTaskIds.clear();
        });
      }
      final st = _tabStates[tab]!;
      if (!st.loadedOnce && !st.loading) {
        _loadTab(tab, refresh: true);
      } else {
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTab(_currentTab, refresh: true);
      _refreshAllTabCounts();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _launchSearchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  String _fmtDateTime(DateTime d, {required bool endOfDay}) {
    String p2(int v) => v.toString().padLeft(2, '0');
    final suffix = endOfDay ? '23:59:59' : '00:00:00';
    return '${d.year}-${p2(d.month)}-${p2(d.day)} $suffix';
  }

  String _fmtDateShort(DateTime d) {
    String p2(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${p2(d.month)}-${p2(d.day)}';
  }

  Future<void> _refreshAllTabCounts() async {
    final api = ref.read(bpmApiClientProvider);
    await Future.wait(
      BpmTabKind.values.map((tab) async {
        try {
          final page = await api.fetchTaskPage(tab, pageNum: 1, pageSize: 1);
          if (mounted) {
            setState(() => _tabCounts[tab] = page.total);
            if (tab == BpmTabKind.pending) {
              ref
                  .read(badgeServiceProvider.notifier)
                  .syncBpmPendingCount(page.total);
            }
          }
        } catch (_) {}
      }),
    );
  }

  void _syncGlobalBadges() {
    ref.invalidate(bpmPendingCountProvider);
    unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
    ref.read(badgeServiceProvider.notifier).forceRefresh();
    unawaited(
      ref
          .read(badgeServiceProvider.notifier)
          .initBadgeData(ref.read(dioProvider)),
    );
  }

  Future<void> _loadTab(BpmTabKind tab, {bool refresh = false}) async {
    final st = _tabStates[tab]!;
    if (refresh) {
      if (st.loading) return;
      setState(() {
        st.loading = true;
        st.error = null;
      });
    } else {
      if (st.loading || st.loadingMore || !st.hasMore) return;
      setState(() => st.loadingMore = true);
    }

    final targetPage = refresh ? 1 : st.page + 1;
    try {
      final result = await ref.read(bpmApiClientProvider).fetchTaskPage(
            tab,
            pageNum: targetPage,
            pageSize: 20,
            keyword: _keyword,
            createBy: tab == BpmTabKind.myApplication ? null : _createBy,
            instanceState: tab == BpmTabKind.draft ? -1 : _instanceState,
            processCategoryId: _processCategoryId,
            beginTime:
                _beginDate != null ? _fmtDateTime(_beginDate!, endOfDay: false) : null,
            endTime:
                _endDate != null ? _fmtDateTime(_endDate!, endOfDay: true) : null,
            timeoutOnly: _timeoutOnly,
          );
      if (!mounted) return;
      setState(() {
        if (refresh) {
          st.items = List<BpmTaskItem>.from(result.records);
        } else {
          st.items = [...st.items, ...result.records];
        }
        st.page = targetPage;
        st.total = result.total;
        if (_keyword.isEmpty && _activeFilterCount == 0) {
          _tabCounts[tab] = result.total;
        }
        st.loadedOnce = true;
        st.loading = false;
        st.loadingMore = false;
        st.error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        st.loading = false;
        st.loadingMore = false;
        st.error = e;
      });
    }
  }

  void _invalidateOtherTabsCache() {
    for (final entry in _tabStates.entries) {
      if (entry.key != _currentTab) {
        entry.value.loadedOnce = false;
      }
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _keyword = value.trim();
        _invalidateOtherTabsCache();
      });
      _loadTab(_currentTab, refresh: true);
    });
  }

  Future<void> _executeBatch(String action) async {
    if (_selectedTaskIds.isEmpty || _batchExecuting) return;
    final isAgree = action == 'agree';
    final label = isAgree ? '批量同意' : '批量拒绝';
    final opinionCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$label（${_selectedTaskIds.length} 条）'),
        content: TextField(
          controller: opinionCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: isAgree ? '审批意见（选填）' : '请填写拒绝原因',
            filled: true,
            fillColor: ThemeColors.searchBarBg(ctx),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: isAgree
                  ? ImBrandColors.primary
                  : ImBrandColors.danger,
            ),
            child: const Text('确定', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (!isAgree && opinionCtrl.text.trim().isEmpty) {
      showImSnackBar(context, '批量拒绝必须填写审批意见');
      return;
    }

    setState(() => _batchExecuting = true);
    try {
      final result = await ref.read(bpmApiClientProvider).batchExecuteTasks(
            taskIds: _selectedTaskIds.toList(),
            action: action,
            opinion: opinionCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _batchMode = false;
        _selectedTaskIds.clear();
      });
      _syncGlobalBadges();
      await _loadTab(BpmTabKind.pending, refresh: true);
      unawaited(_refreshAllTabCounts());

      if (!mounted) return;
      if (result.skippedCount > 0) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              '成功 ${result.successCount} 条，跳过 ${result.skippedCount} 条',
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: result.skippedDetails
                    .map(
                      (d) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $d', style: const TextStyle(fontSize: 13)),
                      ),
                    )
                    .toList(),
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
      } else {
        showImSnackBar(context, '$label成功（${result.successCount} 条）');
      }
    } catch (e) {
      if (mounted && !imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _batchExecuting = false);
    }
  }

  Future<void> _deleteDraft(BpmTaskItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除草稿'),
        content: Text('确认删除「${item.displayTitle}」？删除后无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: ImBrandColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('删除', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(bpmApiClientProvider).removeInstances([item.instanceId]);
      unawaited(ref.read(workbenchHomeProvider.notifier).refresh());
      await _loadTab(BpmTabKind.draft, refresh: true);
      if (mounted) {
        showImSnackBar(context, '草稿已删除');
      }
    } catch (e) {
      if (mounted && !imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    }
  }

  void _openItem(BpmTaskItem item, bool isWide) {
    final actorId = item.hisTaskActorId;
    if (_currentTab == BpmTabKind.cc &&
        actorId != null &&
        actorId.isNotEmpty) {
      unawaited(
        ref.read(bpmApiClientProvider).markCcViewed(actorId).catchError(
              (_) => false,
            ),
      );
    }
    final args = (instanceId: item.instanceId, taskId: item.taskId);
    if (isWide) {
      setState(() => _selectedDetail = args);
      return;
    }
    context.push(RoutePaths.bpmDetail, extra: args).then((changed) {
      if (changed == true && mounted) {
        _invalidateOtherTabsCache();
        _loadTab(_currentTab, refresh: true);
        unawaited(_refreshAllTabCounts());
      }
    });
  }

  Future<void> _openFilterSheet() async {
    final categories =
        ref.read(bpmLaunchCategoriesProvider).valueOrNull ??
            const <BpmProcessCategory>[];
    final createByCtrl = TextEditingController(text: _createBy);
    int? draftState = _instanceState;
    String? draftCatId = _processCategoryId;
    DateTime? draftBegin = _beginDate;
    DateTime? draftEnd = _endDate;
    bool draftTimeout = _timeoutOnly;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              MediaQuery.viewInsetsOf(ctx).bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '筛选条件',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: ThemeColors.textPrimary(ctx),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            createByCtrl.clear();
                            draftState = null;
                            draftCatId = null;
                            draftBegin = null;
                            draftEnd = null;
                            draftTimeout = false;
                          });
                        },
                        child: const Text('重置'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_currentTab != BpmTabKind.myApplication) ...[
                    TextField(
                      controller: createByCtrl,
                      decoration: const InputDecoration(
                        labelText: '发起人',
                        hintText: '输入发起人姓名',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_currentTab != BpmTabKind.draft) ...[
                    DropdownButtonFormField<int?>(
                      initialValue: draftState,
                      decoration: const InputDecoration(
                        labelText: '流程状态',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('全部状态')),
                        DropdownMenuItem(value: 0, child: Text('审批中')),
                        DropdownMenuItem(value: 1, child: Text('已通过')),
                        DropdownMenuItem(value: 2, child: Text('不通过')),
                        DropdownMenuItem(value: 3, child: Text('已撤销')),
                        DropdownMenuItem(value: 4, child: Text('超时结束')),
                        DropdownMenuItem(value: 5, child: Text('强制终止')),
                      ],
                      onChanged: (v) => setSheetState(() => draftState = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (categories.isNotEmpty) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: draftCatId,
                      decoration: const InputDecoration(
                        labelText: '流程分类',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('全部分类')),
                        ...categories.map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) => setSheetState(() => draftCatId = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: draftBegin ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setSheetState(() => draftBegin = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_outlined, size: 15),
                          label: Text(
                            draftBegin != null
                                ? _fmtDateShort(draftBegin!)
                                : '发起开始日期',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('至', style: TextStyle(fontSize: 12)),
                      ),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: draftEnd ?? draftBegin ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setSheetState(() => draftEnd = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_outlined, size: 15),
                          label: Text(
                            draftEnd != null ? _fmtDateShort(draftEnd!) : '发起结束日期',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('仅看超时', style: TextStyle(fontSize: 14)),
                    value: draftTimeout,
                    onChanged: (v) => setSheetState(() => draftTimeout = v),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ImPrimaryButton(
                      label: '应用筛选',
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (applied == true && mounted) {
      setState(() {
        _createBy = createByCtrl.text.trim();
        _instanceState = draftState;
        _processCategoryId = draftCatId;
        _beginDate = draftBegin;
        _endDate = draftEnd;
        _timeoutOnly = draftTimeout;
        _invalidateOtherTabsCache();
      });
      _loadTab(_currentTab, refresh: true);
    }
    createByCtrl.dispose();
  }

  Widget _buildLaunchTabBody() {
    final catsAsync = ref.watch(bpmLaunchCategoriesProvider);
    return catsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ImPageStateView.error(
        error: e,
        onRetry: () => ref.invalidate(bpmLaunchCategoriesProvider),
      ),
      data: (categories) {
        final kw = _launchKeyword.trim().toLowerCase();
        final totalCount =
            categories.fold<int>(0, (sum, c) => sum + c.items.length);
        final filteredCats = categories
            .where((c) =>
                _selectedLaunchCategory == 'ALL' ||
                c.name == _selectedLaunchCategory)
            .map((c) {
              final procs = kw.isEmpty
                  ? c.items
                  : c.items
                      .where((p) =>
                          p.name.toLowerCase().contains(kw) ||
                          (p.remark?.toLowerCase().contains(kw) ?? false))
                      .toList();
              return BpmProcessCategory(
                id: c.id,
                name: c.name,
                items: procs,
              );
            })
            .where((c) => c.items.isNotEmpty)
            .toList();

        return Column(
          children: [
            Container(
              color: ThemeColors.surface(context),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Column(
                children: [
                  ImSearchField(
                    controller: _launchSearchCtrl,
                    hintText: '搜索可发起的流程',
                    onChanged: (v) => setState(() => _launchKeyword = v),
                    onClear: () => setState(() => _launchKeyword = ''),
                  ),
                  if (categories.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 30,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ChoiceChip(
                            label: Text(
                              '全部 ($totalCount)',
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: _selectedLaunchCategory == 'ALL',
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) =>
                                setState(() => _selectedLaunchCategory = 'ALL'),
                          ),
                          ...categories.map(
                            (c) => Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(
                                  '${c.name} (${c.items.length})',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                selected: _selectedLaunchCategory == c.name,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _selectedLaunchCategory = c.name,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Divider(
              height: 0.5,
              thickness: 0.5,
              color: ThemeColors.divider(context).withValues(alpha: 0.7),
            ),
            Expanded(
              child: filteredCats.isEmpty
                  ? ImPageStateView.empty(
                      icon: Icons.send_outlined,
                      message: '暂无匹配的流程模板',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: filteredCats.length,
                      itemBuilder: (_, idx) {
                        final cat = filteredCats[idx];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                    left: 4, bottom: 8),
                                child: Text(
                                  '${cat.name} (${cat.items.length})',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: ThemeColors.textSecondary(context),
                                  ),
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: ThemeColors.surface(context),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: ThemeColors.divider(context)
                                        .withValues(alpha: 0.55),
                                    width: 0.5,
                                  ),
                                ),
                                child: Column(
                                  children: cat.items
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                    final pIdx = entry.key;
                                    final proc = entry.value;
                                    return Column(
                                      children: [
                                        ListTile(
                                          leading: Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: ImBrandColors.primary
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Icon(
                                              Icons.description_outlined,
                                              size: 19,
                                              color: ImBrandColors.primary,
                                            ),
                                          ),
                                          title: Text(
                                            proc.name,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          subtitle: proc.remark != null &&
                                                  proc.remark!.isNotEmpty
                                              ? Text(
                                                  proc.remark!,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 12),
                                                )
                                              : null,
                                          trailing: const Icon(
                                            Icons.chevron_right_rounded,
                                            size: 20,
                                          ),
                                          onTap: () => context
                                              .push(
                                                RoutePaths.bpmStartForm,
                                                extra: proc,
                                              )
                                              .then((_) {
                                            if (mounted) {
                                              unawaited(_refreshAllTabCounts());
                                            }
                                          }),
                                        ),
                                        if (pIdx != cat.items.length - 1)
                                          Divider(
                                            height: 0.5,
                                            thickness: 0.5,
                                            indent: 64,
                                            color: ThemeColors.divider(context)
                                                .withValues(alpha: 0.6),
                                          ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final launchCats =
        ref.watch(bpmLaunchCategoriesProvider).valueOrNull ??
            const <BpmProcessCategory>[];
    final launchTotal =
        launchCats.fold<int>(0, (sum, c) => sum + c.items.length);

    final listColumn = Column(
      children: [
        if (!_isLaunchTab) ...[
          Container(
            color: ThemeColors.surface(context),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: ImSearchField(
                    controller: _searchCtrl,
                    hintText: '搜索流程业务名称',
                    onChanged: _onSearchChanged,
                    onClear: () {
                      setState(() => _keyword = '');
                      _loadTab(_currentTab, refresh: true);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _openFilterSheet,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _activeFilterCount > 0
                          ? ImBrandColors.primary.withValues(alpha: 0.12)
                          : ThemeColors.searchBarBg(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: _activeFilterCount > 0
                              ? ImBrandColors.primary
                              : ThemeColors.textSecondary(context),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _activeFilterCount > 0
                              ? '筛选($_activeFilterCount)'
                              : '筛选',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: _activeFilterCount > 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: _activeFilterCount > 0
                                ? ImBrandColors.primary
                                : ThemeColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_currentTab == BpmTabKind.pending) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _batchMode = !_batchMode;
                        if (!_batchMode) _selectedTaskIds.clear();
                      });
                    },
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _batchMode
                            ? ImBrandColors.primary.withValues(alpha: 0.12)
                            : ThemeColors.searchBarBg(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _batchMode ? '完成' : '批量',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              _batchMode ? FontWeight.w600 : FontWeight.w400,
                          color: _batchMode
                              ? ImBrandColors.primary
                              : ThemeColors.textSecondary(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: ThemeColors.divider(context).withValues(alpha: 0.7),
          ),
        ],
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildLaunchTabBody(),
              ...BpmTabKind.values.map((tab) {
                return _buildTabBody(tab, isWide);
              }),
            ],
          ),
        ),
        if (_batchMode && _currentTab == BpmTabKind.pending)
          ImBottomActionBar(
            child: Row(
              children: [
                Text(
                  '已选 ${_selectedTaskIds.length} 项',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ThemeColors.textPrimary(context),
                  ),
                ),
                const Spacer(),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 96),
                  child: ImSoftButton(
                    label: '批量拒绝',
                    foregroundColor:
                        ImBrandColors.textColor(context, ImBrandColors.danger),
                    backgroundColor:
                        ImBrandColors.danger.withValues(alpha: 0.1),
                    onPressed: _selectedTaskIds.isEmpty || _batchExecuting
                        ? null
                        : () => _executeBatch('reject'),
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 96),
                  child: ImPrimaryButton(
                    label: '批量同意',
                    loading: _batchExecuting,
                    onPressed: _selectedTaskIds.isEmpty || _batchExecuting
                        ? null
                        : () => _executeBatch('agree'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(
        title: '审批',
        showBottomBorder: false,
        actions: [
          IconButton(
            tooltip: '工作委托',
            icon: Icon(
              Icons.assignment_ind_outlined,
              size: 21,
              color: ThemeColors.textPrimary(context),
            ),
            onPressed: () => context.push(RoutePaths.bpmDelegation),
          ),
          TextButton(
            onPressed: () => context.push(RoutePaths.bpmStart).then((_) {
              if (mounted) _loadTab(_currentTab, refresh: true);
            }),
            style: TextButton.styleFrom(
              foregroundColor: ImBrandColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: const Text(
              '发起',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(42),
          child: Container(
            color: ThemeColors.surface(context),
            alignment: Alignment.centerLeft,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: ImBrandColors.primary,
              indicatorWeight: 2.5,
              indicatorSize: TabBarIndicatorSize.label,
              dividerColor:
                  ThemeColors.divider(context).withValues(alpha: 0.65),
              dividerHeight: 0.5,
              labelColor: ImBrandColors.primary,
              unselectedLabelColor: ThemeColors.textSecondary(context),
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
              tabs: [
                Tab(text: '发起流程 ($launchTotal)'),
                ...BpmTabKind.values
                    .map((e) => Tab(text: '${e.label} (${_tabCounts[e] ?? 0})')),
              ],
            ),
          ),
        ),
      ),
      body: isWide
          ? Row(
              children: [
                SizedBox(width: 400, child: listColumn),
                VerticalDivider(
                  width: 0.5,
                  thickness: 0.5,
                  color: ThemeColors.divider(context),
                ),
                Expanded(
                  child: _selectedDetail == null
                      ? ImPageStateView.empty(
                          icon: Icons.fact_check_outlined,
                          message: '从左侧选择审批单查看详情',
                        )
                      : BpmDetailPage(
                          key: ValueKey(
                            '${_selectedDetail!.instanceId}_${_selectedDetail!.taskId}',
                          ),
                          instanceId: _selectedDetail!.instanceId,
                          taskId: _selectedDetail!.taskId,
                          embedded: true,
                          onActionCompleted: () {
                            _invalidateOtherTabsCache();
                            _loadTab(_currentTab, refresh: true);
                            _refreshAllTabCounts();
                          },
                        ),
                ),
              ],
            )
          : listColumn,
    );
  }

  Widget _buildTabBody(BpmTabKind tab, bool isWide) {
    final st = _tabStates[tab]!;
    if (st.loading && st.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (st.error != null && st.items.isEmpty) {
      return ImPageStateView.error(
        error: st.error!,
        onRetry: () => _loadTab(tab, refresh: true),
      );
    }
    if (st.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadTab(tab, refresh: true),
        child: ListView(
          children: [
            SizedBox(
              height: 360,
              child: ImPageStateView.empty(
                icon: Icons.inbox_outlined,
                message: '暂无${tab.label}',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadTab(tab, refresh: true),
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          if (scroll.metrics.pixels >= scroll.metrics.maxScrollExtent - 160 &&
              st.hasMore &&
              !st.loadingMore) {
            _loadTab(tab, refresh: false);
          }
          return false;
        },
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
          itemCount: st.items.length + (st.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, idx) {
            if (idx >= st.items.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            }
            final item = st.items[idx];
            final isSelected = isWide &&
                _selectedDetail?.instanceId == item.instanceId &&
                _selectedDetail?.taskId == item.taskId;
            final batchChecked =
                item.taskId != null && _selectedTaskIds.contains(item.taskId);

            return _TaskCard(
              item: item,
              selected: isSelected,
              batchMode: _batchMode && tab == BpmTabKind.pending,
              batchChecked: batchChecked,
              onBatchToggle: (v) {
                if (item.taskId == null) return;
                setState(() {
                  if (v) {
                    _selectedTaskIds.add(item.taskId!);
                  } else {
                    _selectedTaskIds.remove(item.taskId!);
                  }
                });
              },
              onDeleteDraft:
                  tab == BpmTabKind.draft ? () => _deleteDraft(item) : null,
              onTap: () => _openItem(item, isWide),
            );
          },
        ),
      ),
    );
  }
}

class _TabPageState {
  List<BpmTaskItem> items = const [];
  int page = 0;
  int total = 0;
  bool loadedOnce = false;
  bool loading = false;
  bool loadingMore = false;
  Object? error;

  bool get hasMore => items.length < total;
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.item,
    required this.selected,
    required this.batchMode,
    required this.batchChecked,
    required this.onBatchToggle,
    required this.onTap,
    this.onDeleteDraft,
  });

  final BpmTaskItem item;
  final bool selected;
  final bool batchMode;
  final bool batchChecked;
  final ValueChanged<bool> onBatchToggle;
  final VoidCallback onTap;
  final VoidCallback? onDeleteDraft;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (item.status) {
      -1 => const Color(0xFF64748B),
      0 => ImBrandColors.primary,
      1 => ImBrandColors.success,
      2 || 3 => ImBrandColors.danger,
      _ => const Color(0xFF64748B),
    };

    return Material(
      color: selected
          ? ImBrandColors.primary.withValues(alpha: 0.06)
          : ThemeColors.surface(context),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: batchMode ? () => onBatchToggle(!batchChecked) : onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? ImBrandColors.primary
                  : ThemeColors.divider(context).withValues(alpha: 0.55),
              width: selected ? 1 : 0.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (batchMode)
                Padding(
                  padding: const EdgeInsets.only(right: 8, top: 2),
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: batchChecked,
                      activeColor: ImBrandColors.primary,
                      onChanged: item.taskId == null
                          ? null
                          : (v) => onBatchToggle(v ?? false),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (item.urgent) ...[
                          const ImStatusBadge(
                            label: '加急',
                            color: ImBrandColors.danger,
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (item.isTimeout) ...[
                          const ImStatusBadge(
                            label: '超时',
                            color: ImBrandColors.warning,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            item.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: ThemeColors.textPrimary(context),
                            ),
                          ),
                        ),
                        if (item.statusName != null &&
                            item.statusName!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          ImStatusBadge(
                            label: item.statusName!,
                            color: statusColor,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (item.applicantName != null &&
                        item.applicantName!.isNotEmpty)
                      _MetaLine(label: '发起人', value: item.applicantName!),
                    if (item.currentNodeName != null &&
                        item.currentNodeName!.isNotEmpty)
                      _MetaLine(
                        label: '当前节点',
                        value: item.performTypeLabel != null
                            ? '${item.currentNodeName} · ${item.performTypeLabel}'
                            : item.currentNodeName!,
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.createTime ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: ThemeColors.textSecondary(context),
                            ),
                          ),
                        ),
                        if (onDeleteDraft != null)
                          Semantics(
                            button: true,
                            label: '删除草稿 ${item.displayTitle}',
                            child: TextButton(
                              onPressed: onDeleteDraft,
                              style: TextButton.styleFrom(
                                foregroundColor: ImBrandColors.textColor(
                                  context,
                                  ImBrandColors.danger,
                                ),
                                minimumSize: const Size(44, 36),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text(
                                '删除',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                      ],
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

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 62),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: ThemeColors.textSecondary(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: ThemeColors.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
