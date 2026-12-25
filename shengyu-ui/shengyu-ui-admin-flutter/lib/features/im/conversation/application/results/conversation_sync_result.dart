import 'package:shengyu_ui_admin_im/features/im/conversation/domain/entities/conversation.dart';

class ConversationSyncResult {
  const ConversationSyncResult({
    required this.cursorVersion,
    required this.items,
    required this.hasMore,
    this.dataEpoch = '',
    this.serverMaxCursorVersion = '0',
    this.needFullReset = false,
    this.resetReason = '',
  });

  final String cursorVersion;
  final List<Conversation> items;
  final bool hasMore;
  final String dataEpoch;
  final String serverMaxCursorVersion;
  final bool needFullReset;
  final String resetReason;
}
