import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';

class BpmStartListPage extends ConsumerWidget {
  const BpmStartListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(bpmLaunchCategoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('发起审批')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(bpmLaunchCategoriesProvider);
          await ref.read(bpmLaunchCategoriesProvider.future);
        },
        child: categoriesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 120),
              Center(
                child: Column(
                  children: [
                    Text('加载流程列表失败: $err'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.invalidate(bpmLaunchCategoriesProvider),
                      child: const Text('重试'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (categories) {
            final nonEmpty = categories.where((c) => c.items.isNotEmpty).toList();
            if (nonEmpty.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 140),
                  Center(child: Text('暂无可发起的审批流程', style: TextStyle(color: Colors.grey))),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: nonEmpty.length,
              itemBuilder: (context, index) {
                final category = nonEmpty[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Column(
                          children: category.items.map((proc) {
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFFFF8F2C).withValues(alpha: 0.14),
                                child: const Icon(
                                  Icons.assignment_outlined,
                                  color: Color(0xFFFF8F2C),
                                  size: 20,
                                ),
                              ),
                              title: Text(proc.name),
                              subtitle: proc.remark != null && proc.remark!.isNotEmpty
                                  ? Text(proc.remark!, maxLines: 1, overflow: TextOverflow.ellipsis)
                                  : null,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => context.push(
                                RoutePaths.bpmStartForm,
                                extra: proc,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
