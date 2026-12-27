import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

class WorkbenchEditPage extends ConsumerStatefulWidget {
  const WorkbenchEditPage({super.key});

  @override
  ConsumerState<WorkbenchEditPage> createState() => _WorkbenchEditPageState();
}

class _WorkbenchEditPageState extends ConsumerState<WorkbenchEditPage> {
  static const int _maxCommonApps = 8;
  late List<String> _selectedCodes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final snapshot = ref.read(workbenchHomeProvider).snapshot;
    _selectedCodes = List<String>.from(snapshot?.commonAppCodes ?? const []);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(workbenchHomeProvider.notifier)
          .updateCommonApps(_selectedCodes);
      if (!mounted) return;
      showImSnackBar(context, '已保存');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      if (!imIsAuthExpiredError(e)) {
        showImSnackBar(context, imFriendlyErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(workbenchHomeProvider).snapshot;
    final allApps = snapshot?.allApps ?? const <WorkbenchAppItem>[];
    final appMap = {for (final a in allApps) a.appCode: a};
    final selectedApps = _selectedCodes
        .map((c) => appMap[c])
        .whereType<WorkbenchAppItem>()
        .toList();
    final unselectedApps = allApps
        .where((a) => !_selectedCodes.contains(a.appCode))
        .toList();

    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(
        title: '管理常用应用',
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            style: TextButton.styleFrom(
              foregroundColor: ImBrandColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    '完成',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Text(
                  '我的常用（${selectedApps.length}/$_maxCommonApps）',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ThemeColors.textSecondary(context),
                  ),
                ),
                const Spacer(),
                if (selectedApps.length > 1)
                  Text(
                    '长按拖动排序',
                    style: TextStyle(
                      fontSize: 12,
                      color: ThemeColors.emptyText(context),
                    ),
                  ),
              ],
            ),
          ),
          Material(
            color: ThemeColors.surface(context),
            child: selectedApps.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    child: Center(
                      child: Text(
                        '从下方选择添加到常用',
                        style: TextStyle(
                          fontSize: 13,
                          color: ThemeColors.emptyText(context),
                        ),
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: selectedApps.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final moved = _selectedCodes.removeAt(oldIndex);
                        _selectedCodes.insert(newIndex, moved);
                      });
                    },
                    itemBuilder: (context, index) {
                      final app = selectedApps[index];
                      return Column(
                        key: ValueKey(app.appCode),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _selectedCodes.remove(app.appCode),
                                  ),
                                  child: Icon(
                                    Icons.remove_circle_rounded,
                                    size: 20,
                                    color: ImBrandColors.danger
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    app.name,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: ThemeColors.textPrimary(context),
                                    ),
                                  ),
                                ),
                                ReorderableDragStartListener(
                                  index: index,
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.drag_handle_rounded,
                                      size: 20,
                                      color: ThemeColors.chevronColor(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (index != selectedApps.length - 1)
                            Divider(
                              height: 0.5,
                              thickness: 0.5,
                              indent: 48,
                              color: ThemeColors.divider(context)
                                  .withValues(alpha: 0.65),
                            ),
                        ],
                      );
                    },
                  ),
          ),
          if (unselectedApps.isNotEmpty)
            ImGroupedSection(
              header: '全部应用',
              dividerIndent: 48,
              children: unselectedApps.map((app) {
                final canAdd = _selectedCodes.length < _maxCommonApps;
                return InkWell(
                  onTap: canAdd
                      ? () => setState(() => _selectedCodes.add(app.appCode))
                      : () => showImSnackBar(
                            context,
                            '最多添加 $_maxCommonApps 个常用应用',
                          ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.add_circle_rounded,
                          size: 20,
                          color: canAdd
                              ? ImBrandColors.primary
                              : ThemeColors.chevronColor(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            app.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: ThemeColors.textPrimary(context),
                            ),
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
