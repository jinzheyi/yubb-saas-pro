import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/call_launch_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/group_call_member_select_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/providers/contacts_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/primary_page_scaffold.dart';

/// 即时会议页：选择会议模式与群聊快速拉起多人音视频会议
class InstantMeetingPage extends ConsumerStatefulWidget {
  const InstantMeetingPage({super.key});

  @override
  ConsumerState<InstantMeetingPage> createState() => _InstantMeetingPageState();
}

class _InstantMeetingPageState extends ConsumerState<InstantMeetingPage> {
  CallType _callType = CallType.video;

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(myGroupsProvider);

    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: const ImSubPageAppBar(title: '发起会议', showBottomBorder: false),
      body: Column(
        children: [
          Container(
            color: ThemeColors.surface(context),
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Container(
              height: 36,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: ThemeColors.searchBarBg(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  _ModeTab(
                    label: '视频会议',
                    icon: Icons.videocam_rounded,
                    selected: _callType == CallType.video,
                    onTap: () => setState(() => _callType = CallType.video),
                  ),
                  _ModeTab(
                    label: '语音会议',
                    icon: Icons.call_rounded,
                    selected: _callType == CallType.audio,
                    onTap: () => setState(() => _callType = CallType.audio),
                  ),
                ],
              ),
            ),
          ),
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: ThemeColors.divider(context).withValues(alpha: 0.7),
          ),
          Expanded(
            child: groupsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ImPageStateView.error(
                error: err,
                onRetry: () => ref.invalidate(myGroupsProvider),
              ),
              data: (groups) {
                if (groups.isEmpty) {
                  return ImPageStateView.empty(
                    icon: Icons.groups_outlined,
                    message: '暂未加入企业群聊',
                    actionLabel: '新建群聊',
                    onAction: () => context.push(RoutePaths.initiateGroup),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    ImGroupedSection(
                      header: '选择群聊',
                      dividerIndent: 68,
                      children: groups.map((group) {
                        return ImListRow(
                          leading: PrimaryInitialAvatar(
                            name: group.name,
                            color: ImBrandColors.primary,
                            size: 40,
                            borderRadius: 10,
                          ),
                          title: group.name,
                          subtitle: '${group.memberCount} 人',
                          showChevron: false,
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  ImBrandColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              '发起',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: ImBrandColors.primary,
                              ),
                            ),
                          ),
                          onTap: () => context.push(
                            RoutePaths.groupCallMemberSelect,
                            extra: GroupCallMemberSelectArgs(
                              groupId: group.groupId,
                              groupName: group.name,
                              callType: _callType,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? ThemeColors.surface(context) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? ImBrandColors.primary
                    : ThemeColors.textSecondary(context),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected
                      ? ThemeColors.textPrimary(context)
                      : ThemeColors.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
