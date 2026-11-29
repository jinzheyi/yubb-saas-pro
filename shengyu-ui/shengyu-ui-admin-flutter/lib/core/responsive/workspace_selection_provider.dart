import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/chat_entry_args.dart';

/// 宽屏通讯录分栏中当前选中的联系人摘要。
class ActiveContactSelection {
  const ActiveContactSelection({
    required this.userId,
    required this.name,
    required this.departmentName,
  });

  final String userId;
  final String name;
  final String departmentName;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ActiveContactSelection &&
            other.userId == userId &&
            other.name == name &&
            other.departmentName == departmentName);
  }

  @override
  int get hashCode => Object.hash(userId, name, departmentName);
}

/// 宽屏（平板横屏 / 桌面端）消息分栏当前打开的会话。
final activeChatEntryProvider = StateProvider<ChatEntryArgs?>((ref) => null);

/// 宽屏（平板横屏 / 桌面端）通讯录分栏当前选中的联系人。
final activeContactSelectionProvider =
    StateProvider<ActiveContactSelection?>((ref) => null);
