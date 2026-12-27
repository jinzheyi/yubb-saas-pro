import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/launchers/workbench_app_launcher.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

class WorkbenchSearchPage extends ConsumerStatefulWidget {
  const WorkbenchSearchPage({super.key});

  @override
  ConsumerState<WorkbenchSearchPage> createState() =>
      _WorkbenchSearchPageState();
}

class _WorkbenchSearchPageState extends ConsumerState<WorkbenchSearchPage> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  bool _loading = false;
  Object? _error;
  WorkbenchSearchResult? _result;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _result = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(trimmed));
  }

  Future<void> _search(String keyword) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res =
          await ref.read(workbenchRemoteDataSourceProvider).search(keyword);
      if (!mounted) return;
      setState(() {
        _result = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              color: ThemeColors.surface(context),
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: ImSearchField(
                      controller: _ctrl,
                      hintText: '搜索应用、审批、公告',
                      autofocus: true,
                      onChanged: _onChanged,
                      onSubmitted: (v) {
                        if (v.trim().isNotEmpty) _search(v.trim());
                      },
                      onClear: () => _onChanged(''),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: TextButton.styleFrom(
                      foregroundColor: ThemeColors.textSecondary(context),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('取消', style: TextStyle(fontSize: 15)),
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
                          onRetry: () {
                            final kw = _ctrl.text.trim();
                            if (kw.isNotEmpty) _search(kw);
                          },
                        )
                      : _result == null
                          ? ImPageStateView.empty(
                              icon: Icons.search_rounded,
                              message: '输入关键词搜索应用、流程或公告',
                            )
                          : _result!.isEmpty
                              ? ImPageStateView.empty(
                                  icon: Icons.search_off_rounded,
                                  message: '未找到相关内容',
                                )
                              : ListView(
                                  padding: const EdgeInsets.only(bottom: 24),
                                  children: [
                                    if (_result!.apps.isNotEmpty)
                                      ImGroupedSection(
                                        header: '应用',
                                        dividerIndent: 58,
                                        children: _result!.apps
                                            .map(
                                              (app) => ImListRow(
                                                leading: _SearchIconBox(
                                                  icon: Icons.apps_rounded,
                                                  color: ImBrandColors.primary,
                                                ),
                                                title: app.name,
                                                subtitle: app.description,
                                                onTap: () =>
                                                    WorkbenchAppLauncher.launch(
                                                  context,
                                                  app,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    if (_result!.processes.isNotEmpty)
                                      ImGroupedSection(
                                        header: '发起审批',
                                        dividerIndent: 58,
                                        children: _result!.processes
                                            .map(
                                              (proc) => ImListRow(
                                                leading: const _SearchIconBox(
                                                  icon: Icons.edit_document,
                                                  color: ImBrandColors.primary,
                                                ),
                                                title: proc.processName,
                                                subtitle: proc.remark,
                                                trailing: const Text(
                                                  '发起',
                                                  style: TextStyle(
                                                    color: ImBrandColors.primary,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                showChevron: false,
                                                onTap: () => context.push(
                                                  RoutePaths.bpmStartForm,
                                                  extra: BpmProcessItem(
                                                    id: proc.processId,
                                                    name: proc.processName,
                                                    icon: proc.processIcon,
                                                    remark: proc.remark,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    if (_result!.tasks.isNotEmpty)
                                      ImGroupedSection(
                                        header: '审批单',
                                        dividerIndent: 58,
                                        children: _result!.tasks
                                            .map(
                                              (task) => ImListRow(
                                                leading: const _SearchIconBox(
                                                  icon:
                                                      Icons.fact_check_outlined,
                                                  color: ImBrandColors.warning,
                                                ),
                                                title: task.displayTitle,
                                                subtitle: [
                                                  if (task.applicantName != null)
                                                    task.applicantName!,
                                                  if (task.taskName != null)
                                                    task.taskName!,
                                                ].join(' · '),
                                                onTap: () => context.push(
                                                  RoutePaths.bpmDetail,
                                                  extra: (
                                                    instanceId: task.instanceId,
                                                    taskId: task.taskId,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    if (_result!.notices.isNotEmpty)
                                      ImGroupedSection(
                                        header: '企业公告',
                                        dividerIndent: 58,
                                        children: _result!.notices
                                            .map(
                                              (n) => ImListRow(
                                                leading: const _SearchIconBox(
                                                  icon: Icons.campaign_outlined,
                                                  color: ImBrandColors.success,
                                                ),
                                                title: n.title,
                                                subtitle: n.createTime,
                                                onTap: () => context.push(
                                                  RoutePaths.noticeDetail,
                                                  extra: n.id,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                  ],
                                ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchIconBox extends StatelessWidget {
  const _SearchIconBox({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 17, color: color),
    );
  }
}
