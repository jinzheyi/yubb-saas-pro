import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/chat_entry_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/contact_department_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/contact_picker_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/initiate_group_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/models/contact_directory_item.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/models/contact_selection_entry.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/providers/contact_selection_providers.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/providers/contacts_providers.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/widgets/contact_picker_widgets.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/widgets/contacts_section_widgets.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/providers/conversation_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/providers/group_settings_providers.dart';
import 'package:shengyu_ui_admin_im/features/profile/domain/entities/user_profile.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/providers/profile_providers.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/enums/conversation_type.dart';
import 'package:shengyu_ui_admin_im/shared/utils/im_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';

class InitiateGroupPage extends ConsumerStatefulWidget {
  const InitiateGroupPage({
    super.key,
    this.args = const InitiateGroupArgs.create(),
  });

  final InitiateGroupArgs args;

  @override
  ConsumerState<InitiateGroupPage> createState() => _InitiateGroupPageState();
}

class _InitiateGroupPageState extends ConsumerState<InitiateGroupPage> {
  final TextEditingController _searchController = TextEditingController();
  final List<_SelectableContact> _contacts = <_SelectableContact>[];

  bool _loading = true;
  bool _submitting = false;
  bool _selectionClosed = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_initialize);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final selectionState = ref.watch(contactSelectionControllerProvider);
    final filtered = _filteredContacts();
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(
        title: widget.args.isAddMode
            ? strings.addMemberAction
            : strings.createGroupAction,
        onBack: _handleBack,
        showBottomBorder: false,
      ),
      body: Column(
        children: [
          Container(
            color: ThemeColors.surface(context),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: SySearchBar(
                    controller: _searchController,
                    hintText: strings.searchMemberHint,
                    onChanged: (_) => setState(() {}),
                    onClear: () => setState(() {}),
                  ),
                ),
                ContactPickerCategoryPanel(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  items: [
                    ContactPickerCategoryAction(
                      icon: AppIconKind.groupsFill,
                      label: strings.myGroups,
                      color: const Color(0xFFFB923C),
                      onTap: () => _openPickerCategory(
                        RouteNames.contactsMyGroups,
                        ContactPickerArgs(
                          selectionMode: true,
                          selectionLimit: widget.args.selectionLimit,
                        ),
                      ),
                    ),
                    ContactPickerCategoryAction(
                      icon: AppIconKind.starOutline,
                      label: strings.myFollows,
                      color: const Color(0xFFEAB308),
                      onTap: () => _openPickerCategory(
                        RouteNames.contactsMyFollowing,
                        ContactPickerArgs(
                          selectionMode: true,
                          selectionLimit: widget.args.selectionLimit,
                        ),
                      ),
                    ),
                    ContactPickerCategoryAction(
                      icon: AppIconKind.tree,
                      label: strings.organization,
                      color: const Color(0xFF84CC16),
                      onTap: () => _openPickerCategory(
                        RouteNames.contactsOrg,
                        ContactPickerArgs(
                          selectionMode: true,
                          selectionLimit: widget.args.selectionLimit,
                        ),
                      ),
                    ),
                    ContactPickerCategoryAction(
                      icon: AppIconKind.apartment,
                      label: strings.myDepartments,
                      color: const Color(0xFF06B6D4),
                      onTap: () => _openPickerCategory(
                        RouteNames.contactsMyDepartment,
                        ContactDepartmentArgs(
                          selectionMode: true,
                          selectionLimit: widget.args.selectionLimit,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(
            height: 0.6,
            thickness: 0.6,
            color: ThemeColors.divider(context).withValues(alpha: 0.85),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? ImPageStateView.empty(
                    icon: Icons.person_outline_rounded,
                    message: '暂无可选联系人',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(top: 8, bottom: 16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 0.6,
                      thickness: 0.6,
                      indent: 72,
                      endIndent: 0,
                      color: ThemeColors.divider(context).withValues(alpha: 0.7),
                    ),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final isChecked = selectionState.isSelected(item.userId);
                      return Material(
                        color: ThemeColors.surface(context),
                        child: ListTile(
                          onTap: () => _toggleSelection(item),
                          leading: ContactsInitialAvatar(
                            name: item.name,
                            avatarUrl: item.avatarUrl,
                            color: _avatarColor(item.userId),
                            seed: item.userId,
                          ),
                          title: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: ThemeColors.textPrimary(context),
                            ),
                          ),
                          subtitle: Text(
                            item.roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: ThemeColors.textSecondary(context),
                            ),
                          ),
                          trailing: SyCheckBox(
                            checked: isChecked,
                            onChanged: (_) => _toggleSelection(item),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          ImBottomActionBar(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '已选择 ${selectionState.count} 人',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: ThemeColors.textPrimary(context),
                    ),
                  ),
                ),
                SizedBox(
                  width: 108,
                  child: ImPrimaryButton(
                    label: widget.args.isAddMode ? '确定添加' : '确定创建',
                    loading: _submitting,
                    onPressed: _submitting ? null : _handleConfirm,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _initialize() async {
    if (!mounted) return;
    ref
        .read(contactSelectionControllerProvider.notifier)
        .start(limit: widget.args.selectionLimit);
    await _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      final profile = await ref.read(currentUserProfileProvider.future);
      if (!mounted) return;
      final existingIds = widget.args.isAddMode
          ? await _loadExistingMemberIds(profile)
          : const <String>{};
      if (!mounted) return;
      final contacts = await ref.read(contactsRepositoryProvider).getContacts();
      final items = <_SelectableContact>[];

      if (!widget.args.isAddMode) {
        items.add(
          _SelectableContact(
            userId: profile.userId,
            name: profile.nickname.trim().isEmpty
                ? '我'
                : profile.nickname.trim(),
            departmentId: '',
            departmentName: profile.departmentName,
            pinyin: 'W',
            postName: profile.postName,
            avatarUrl: profile.avatarUrl,
            isCurrentUser: true,
          ),
        );
        if (!mounted) return;
        ref
            .read(contactSelectionControllerProvider.notifier)
            .ensureSelected(
              ContactSelectionEntry(
                id: profile.userId,
                name: profile.nickname.trim().isEmpty
                    ? '我'
                    : profile.nickname.trim(),
                role: _roleLabel(
                  departmentName: profile.departmentName,
                  postName: profile.postName,
                ),
                avatarUrl: profile.avatarUrl,
                isCurrentUser: true,
              ),
            );
      }

      items.addAll(
        contacts
            .where((item) {
              if (!widget.args.isAddMode && item.userId == profile.userId) {
                return false;
              }
              if (widget.args.isAddMode && existingIds.contains(item.userId)) {
                return false;
              }
              return true;
            })
            .map(
              (item) => _SelectableContact(
                userId: item.userId,
                name: item.name.trim().isEmpty ? '未命名用户' : item.name.trim(),
                departmentId: item.departmentId,
                departmentName: item.departmentName,
                pinyin: item.pinyin,
                postName: item.postName,
                avatarUrl: item.avatarUrl,
              ),
            ),
      );

      if (!mounted) {
        return;
      }
      setState(() {
        _contacts
          ..clear()
          ..addAll(items);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
      });
      if (error is! StateError) {
        _showMessage(
          AppLocalizations.of(context).operationFailed(error.toString()),
        );
      }
    }
  }

  Future<Set<String>> _loadExistingMemberIds(UserProfile profile) async {
    final groupId = widget.args.groupId;
    if (groupId == null || groupId.trim().isEmpty) {
      return <String>{};
    }
    final repository = ref.read(groupSettingsRepositoryProvider);
    final snapshot = await repository.getGroupSettings(groupId);
    final members = await repository.getGroupMembers(groupId);
    final myMembers = members.where((item) => item.userId == profile.userId);
    final myMember = myMembers.isEmpty ? null : myMembers.first;
    final canAddMembers =
        snapshot.ownerUserId == profile.userId ||
        myMember?.role == 1 ||
        myMember?.role == 2 ||
        snapshot.allowMemberInvite;
    if (!canAddMembers) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _showMessage(AppLocalizations.of(context).groupNotAllowedAddMember);
        _handleBack();
      });
      throw StateError('当前群不允许添加成员');
    }
    return members.map((item) => item.userId).toSet();
  }

  List<_SelectableContact> _filteredContacts() {
    final keyword = _searchController.text.trim().toLowerCase();
    if (keyword.isEmpty) {
      return _contacts;
    }
    return _contacts.where((item) {
      return item.name.toLowerCase().contains(keyword) ||
          item.departmentName.toLowerCase().contains(keyword) ||
          item.postName.toLowerCase().contains(keyword);
    }).toList();
  }

  void _toggleSelection(_SelectableContact item) {
    final selected = ref
        .read(contactSelectionControllerProvider.notifier)
        .toggle(
          ContactSelectionEntry(
            id: item.userId,
            name: item.name,
            role: item.roleLabel,
            avatarUrl: item.avatarUrl,
            isCurrentUser: item.isCurrentUser,
          ),
        );
    if (!selected && item.isCurrentUser) {
      _showMessage(AppLocalizations.of(context).mustRetainCurrentUserInGroup);
    }
  }

  Future<void> _openPickerCategory(String routeName, Object args) async {
    await context.pushNamed(routeName, extra: args);
    if (mounted) {
      setState(() {});
    }
  }

  void _handleBack() {
    _closeSelection();
    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  void _closeSelection() {
    if (_selectionClosed) {
      return;
    }
    _selectionClosed = true;
    ref.read(contactSelectionControllerProvider.notifier).end();
  }

  Future<void> _handleConfirm() async {
    if (_submitting) {
      return;
    }
    final strings = AppLocalizations.of(context);
    final selectionState = ref.read(contactSelectionControllerProvider);
    final selectedMembers = selectionState.entries.values.toList();
    // 创建页会自动保留当前登录账号，因此总人数至少为 3 才允许创建群聊。
    if (!widget.args.isAddMode && selectedMembers.length < 3) {
      _showMessage(strings.atLeastTwoMembers);
      return;
    }
    if (widget.args.isAddMode && selectedMembers.isEmpty) {
      _showMessage(strings.atLeastOneMember);
      return;
    }
    setState(() {
      _submitting = true;
    });
    try {
      if (widget.args.isAddMode) {
        await ref
            .read(groupSettingsRepositoryProvider)
            .addGroupMembers(
              groupId: widget.args.groupId!,
              memberIds: selectedMembers.map((item) => item.id).toList(),
            );
        ref.invalidate(groupMembersFutureProvider(widget.args.groupId!));
        _closeSelection();
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.groupMemberAddedSuccess)),
        );
        context.pop(true);
      } else {
        final groupName = _trimGroupName(_generateGroupName(selectedMembers));
        final result = await ref
            .read(groupSettingsRepositoryProvider)
            .createGroup(
              name: groupName,
              groupType: 1,
              memberIds: selectedMembers.map((item) => item.id).toList(),
            );
        final chatId = result.chatId.trim().isNotEmpty
            ? result.chatId.trim()
            : await ref
                  .read(groupSettingsRepositoryProvider)
                  .ensureGroupChatId(result.groupId);
        unawaited(
          ref
              .read(conversationListControllerProvider.notifier)
              .syncIncrementally(),
        );
        _closeSelection();
        if (!mounted) {
          return;
        }
        Navigator.of(context).pop();
        if (!mounted) {
          return;
        }
        context.pushNamed(
          RouteNames.chat,
          extra: ChatEntryArgs.latest(
            chatId: chatId,
            conversationType: ConversationType.group,
            targetId: result.groupId,
            title: groupName,
          ),
        );
      }
    } catch (error) {
      final strings = AppLocalizations.of(context);
      final errorMsg = error.toString();
      if (errorMsg.contains('GROUP_MEMBER_ALREADY_EXISTS') ||
          errorMsg.contains('已经是群成员')) {
        _showMessage(strings.groupMemberAlreadyExists);
      } else if (errorMsg.contains('GROUP_MEMBER_FULL') ||
          errorMsg.contains('群人数已达上限')) {
        _showMessage(strings.groupMemberFull);
      } else {
        _showMessage(strings.operationFailed(errorMsg));
      }
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  String _generateGroupName(List<ContactSelectionEntry> members) {
    if (members.isEmpty) {
      return '群聊';
    }
    if (members.length <= 3) {
      return members.map((item) => item.name).join('、');
    }
    final firstThree = members.take(3).map((item) => item.name).join('、');
    return '$firstThree等${members.length}人';
  }

  String _trimGroupName(String name) {
    return name.length <= 50 ? name : name.substring(0, 50);
  }

  String _roleLabel({
    required String departmentName,
    required String postName,
  }) {
    final normalizedPost = postName.trim();
    if (normalizedPost.isNotEmpty) {
      return normalizedPost;
    }
    final normalizedDepartment = departmentName.trim();
    if (normalizedDepartment.isNotEmpty) {
      return normalizedDepartment;
    }
    return '未分配部门';
  }

  Color _avatarColor(String seed) {
    return getUserAvatarColor(seed);
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SelectableContact extends ContactDirectoryItem {
  const _SelectableContact({
    required super.userId,
    required super.name,
    required super.departmentId,
    required super.departmentName,
    required super.pinyin,
    required super.avatarUrl,
    required super.postName,
    this.isCurrentUser = false,
  }) : super(chatId: '', email: '', officeLocation: '');

  final bool isCurrentUser;

  String get roleLabel {
    final normalizedPost = postName.trim();
    if (normalizedPost.isNotEmpty) {
      return normalizedPost;
    }
    final normalizedDepartment = departmentName.trim();
    if (normalizedDepartment.isNotEmpty) {
      return normalizedDepartment;
    }
    return '未分配部门';
  }
}
