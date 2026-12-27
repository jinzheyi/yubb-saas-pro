import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

/// 发起审批门户：搜索 + 分类切换 + 收藏/最近 + 通栏分组流程列表
class BpmStartListPage extends ConsumerStatefulWidget {
  const BpmStartListPage({super.key});

  @override
  ConsumerState<BpmStartListPage> createState() => _BpmStartListPageState();
}

class _BpmStartListPageState extends ConsumerState<BpmStartListPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _keyword = '';
  String? _selectedCategoryId;
  final Set<String> _togglingIds = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleFavorite(String processId) async {
    if (_togglingIds.contains(processId)) return;
    setState(() => _togglingIds.add(processId));
    try {
      await ref.read(bpmApiClientProvider).toggleLaunchFavorite(processId);
      ref.invalidate(bpmLaunchOverviewProvider);
    } catch (e) {
      if (mounted && !imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _togglingIds.remove(processId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(bpmLaunchCategoriesProvider);
    final overviewAsync = ref.watch(bpmLaunchOverviewProvider);
    final overview = overviewAsync.value ?? const BpmLaunchOverview();
    final favSet = overview.favoriteProcessIds.toSet();

    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: const ImSubPageAppBar(title: '发起审批', showBottomBorder: false),
      body: Column(
        children: [
          Container(
            color: ThemeColors.surface(context),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: ImSearchField(
              controller: _searchCtrl,
              hintText: '搜索审批流程',
              onChanged: (v) => setState(() => _keyword = v.trim()),
              onClear: () => setState(() => _keyword = ''),
            ),
          ),
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: ThemeColors.divider(context).withValues(alpha: 0.7),
          ),
          Expanded(
            child: categoriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ImPageStateView.error(
                error: err,
                onRetry: () => ref.invalidate(bpmLaunchCategoriesProvider),
              ),
              data: (categories) {
                if (categories.isEmpty) {
                  return ImPageStateView.empty(
                    icon: Icons.assignment_outlined,
                    message: '暂无可发起的审批流程',
                  );
                }

                final allById = <String, BpmProcessItem>{};
                for (final cat in categories) {
                  for (final item in cat.items) {
                    allById[item.id] = item;
                  }
                }

                final favItems = overview.favoriteProcessIds
                    .map((id) => allById[id])
                    .whereType<BpmProcessItem>()
                    .toList();
                final recentItems = overview.recentProcessIds
                    .where((id) => !favSet.contains(id))
                    .map((id) => allById[id])
                    .whereType<BpmProcessItem>()
                    .take(6)
                    .toList();

                final lowerKw = _keyword.toLowerCase();
                final filteredCategories = categories
                    .where(
                      (cat) =>
                          _selectedCategoryId == null ||
                          cat.id == _selectedCategoryId,
                    )
                    .map((cat) {
                      final matched = cat.items.where((p) {
                        if (lowerKw.isEmpty) return true;
                        return p.name.toLowerCase().contains(lowerKw) ||
                            (p.remark?.toLowerCase().contains(lowerKw) ?? false);
                      }).toList();
                      return BpmProcessCategory(
                        id: cat.id,
                        name: cat.name,
                        items: matched,
                      );
                    })
                    .where((cat) => cat.items.isNotEmpty)
                    .toList();

                final categoryOptions = <ImFilterOption<String?>>[
                  const ImFilterOption(value: null, label: '全部'),
                  for (final c in categories)
                    ImFilterOption(value: c.id, label: c.name),
                ];

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(bpmLaunchCategoriesProvider);
                    ref.invalidate(bpmLaunchOverviewProvider);
                  },
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 28),
                    children: [
                      if (categories.length > 1)
                        Container(
                          color: ThemeColors.surface(context),
                          padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                          child: ImSegmentFilterBar<String?>(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            options: categoryOptions,
                            selected: _selectedCategoryId,
                            onSelected: (val) =>
                                setState(() => _selectedCategoryId = val),
                          ),
                        ),
                      if (_keyword.isEmpty &&
                          _selectedCategoryId == null &&
                          favItems.isNotEmpty)
                        _QuickProcessRow(
                          title: '常用收藏',
                          items: favItems,
                          onTap: (p) =>
                              context.push(RoutePaths.bpmStartForm, extra: p),
                        ),
                      if (_keyword.isEmpty &&
                          _selectedCategoryId == null &&
                          recentItems.isNotEmpty)
                        _QuickProcessRow(
                          title: '最近发起',
                          items: recentItems,
                          onTap: (p) =>
                              context.push(RoutePaths.bpmStartForm, extra: p),
                        ),
                      if (filteredCategories.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: ImPageStateView.empty(
                            icon: Icons.search_off_rounded,
                            message: '未找到匹配的审批流程',
                          ),
                        )
                      else
                        for (final cat in filteredCategories)
                          ImGroupedSection(
                            header: cat.name,
                            dividerIndent: 64,
                            children: cat.items
                                .map(
                                  (proc) => _ProcessListRow(
                                    process: proc,
                                    isFavorite: favSet.contains(proc.id),
                                    onToggleFav: () => _toggleFavorite(proc.id),
                                    onTap: () => context.push(
                                      RoutePaths.bpmStartForm,
                                      extra: proc,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickProcessRow extends StatelessWidget {
  const _QuickProcessRow({
    required this.title,
    required this.items,
    required this.onTap,
  });

  final String title;
  final List<BpmProcessItem> items;
  final ValueChanged<BpmProcessItem> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: ThemeColors.textSecondary(context),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          color: ThemeColors.surface(context),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((p) {
              return InkWell(
                onTap: () => onTap(p),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: ThemeColors.surfaceDim(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: ThemeColors.textPrimary(context),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _ProcessListRow extends StatelessWidget {
  const _ProcessListRow({
    required this.process,
    required this.isFavorite,
    required this.onToggleFav,
    required this.onTap,
  });

  final BpmProcessItem process;
  final bool isFavorite;
  final VoidCallback onToggleFav;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ImListRow(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: ImBrandColors.primary.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.assignment_outlined,
          color: ImBrandColors.primary,
          size: 19,
        ),
      ),
      title: process.name,
      subtitle:
          process.remark != null && process.remark!.trim().isNotEmpty
              ? process.remark!.trim()
              : null,
      trailing: GestureDetector(
        onTap: onToggleFav,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
            size: 20,
            color: isFavorite
                ? ImBrandColors.warning
                : ThemeColors.chevronColor(context),
          ),
        ),
      ),
      onTap: onTap,
    );
  }
}
