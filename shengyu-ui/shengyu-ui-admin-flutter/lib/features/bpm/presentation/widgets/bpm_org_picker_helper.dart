import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/contact_picker_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/models/contact_selection_entry.dart';
import 'package:shengyu_ui_admin_im/features/contacts/presentation/providers/contact_selection_providers.dart';

/// 统一复用现有通讯录 OrgBrowserPage 进行选人（彻底消灭手输用户 ID）
Future<List<ContactSelectionEntry>> pickOrgContacts(
  BuildContext context,
  WidgetRef ref, {
  int? maxCount,
}) async {
  final controller = ref.read(contactSelectionControllerProvider.notifier);
  controller.start(limit: maxCount);
  await context.push(
    RoutePaths.contactsOrg,
    extra: ContactPickerArgs(selectionMode: true, selectionLimit: maxCount),
  );
  final selected = List<ContactSelectionEntry>.from(
    ref.read(contactSelectionControllerProvider).entries.values,
  );
  controller.end();
  return selected;
}
