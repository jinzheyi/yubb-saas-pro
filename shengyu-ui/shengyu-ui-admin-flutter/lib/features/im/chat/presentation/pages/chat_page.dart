import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error.dart';
import 'package:shengyu_ui_admin_im/core/network/api_exception.dart';
import 'package:shengyu_ui_admin_im/core/platform/local_file_size_loader.dart';
import 'package:shengyu_ui_admin_im/core/platform/local_uri_bytes_loader.dart';
import 'package:shengyu_ui_admin_im/core/responsive/app_breakpoints.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_card_payload.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/pages/chat_settings_page.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/pages/group_settings_page.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/sticker_payload.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_outbound_sender.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_state.dart';
import 'package:shengyu_ui_admin_im/app/l10n/app_strings.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/call_launch_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/group_call_member_select_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/browser_page_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/chat_entry_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/file_preview_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/forward_combine_detail_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/forward_target_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/group_context_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/group_setting_detail_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/initiate_group_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/select_contact_card_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/select_location_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/video_player_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/application/commands/open_chat_command.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/application/services/optimistic_message_factory.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/contact_card_share_payload.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/location_share_payload.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/mention_segment.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/quote_info.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/meme_item.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/sticker_item.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/upload_purpose.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/upload_scope.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/controllers/chat_composer_controller.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/controllers/chat_voice_playback_coordinator.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/models/chat_message_action.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/models/chat_more_panel_action.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/providers/chat_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/providers/chat_realtime_binding.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/providers/read_receipt_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/states/chat_page_state.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/states/read_receipt_summary_store_state.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/states/chat_timeline_state.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/utils/chat_link_helper.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/utils/message_media_content_resolver.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/utils/chat_page_timer_manager.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/utils/message_key_cache.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/chat_composer.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/chat_dialogs.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/chat_page_panels.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/chat_timeline.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/providers/livekit_call_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/widgets/call_type_selection_sheet.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/domain/entities/conversation.dart';
import 'package:shengyu_ui_admin_im/features/im/conversation/presentation/providers/conversation_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/active_conversation_service.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/providers/group_settings_providers.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/providers/profile_providers.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_member.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/states/group_settings_state.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/enums/conversation_type.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_status.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_type.dart';
import 'package:shengyu_ui_admin_im/app/l10n/app_locale_controller.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/shared/services/message_preview_formatter.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';

import 'package:shengyu_ui_admin_im/shared/widgets/app_error_view.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/message_skeleton.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/chat_recording_overlay.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/widgets/read_receipt_bottom_sheet.dart';

part 'chat_page_voice_ext.dart';
part 'chat_page_scroll_ext.dart';
part 'chat_page_mention_ext.dart';

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({
    super.key,
    required this.args,
    this.embedded = false,
  });

  final ChatEntryArgs args;
  final bool embedded;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage>
    with WidgetsBindingObserver {
  static const int _maxStickerCount = 150;
  static const int _maxForwardSelectionCount = 50;
  static const int _minVoiceDurationMs = 1000;
  static const int _maxVoiceDurationMs = 60000;
  static const int _maxVoiceSize = 10 * 1024 * 1024;
  static const int _voiceDurationOverflowToleranceMs = 1500;
  static const double _voiceCancelThreshold = 60;
  static const Duration _typingTimeout = Duration(seconds: 3);
  static const Duration _typingDebounce = Duration(milliseconds: 500);
  bool _isMorePanelVisible = false;
  bool _isEmojiPanelVisible = false;
  bool _isSelectionMode = false;
  bool _isVoiceMode = false;
  bool _isMentionPanelVisible = false;
  bool _isFullExpanded = false;
  bool _isRecording = false;
  bool _isCancelReady = false;
  bool _isVoicePressActive = false;
  bool _isLaunchingCall = false;
  bool _showEmbeddedSettingsDrawer = false;
  final Set<String> _selectedMessageIds = <String>{};
  final Map<String, String> _mentionNameToUserId = <String, String>{};
  QuoteInfo? _quoteInfo;
  String? _activeHighlightedMessageId;
  String? _suppressNextOpenMessageId;
  String? _contextMenuMessageId;
  String? _dismissedGroupNoticeSignature;
  String _mentionKeyword = '';
  Duration _recallWindow = const Duration(minutes: 2);
  List<StickerItem> _cachedFavoriteStickers = const <StickerItem>[];
  List<MemeItem> _suggestedMemes = const <MemeItem>[];
  Timer? _suggestedMemesTimer;
  int _composerLineCount = 1;
  int _voicePressSession = 0;
  double _recordStartY = 0;
  DateTime? _recordStartAt;
  StreamSubscription<Amplitude>? _recordAmplitudeSubscription;
  final ValueNotifier<ChatRecordingHudState> _recordingHudNotifier =
      ValueNotifier<ChatRecordingHudState>(const ChatRecordingHudState());

  /// 统一的语音播放协调器
  late final ChatVoicePlaybackCoordinator _voiceCoordinator;

  /// 统一 Timer 管理器（替代分散的 Timer? 字段）
  late final ChatPageTimerManager _timerManager;
  late final TextEditingController _mentionSearchController;
  late final FocusNode _composerFocusNode;
  ProviderSubscription<ChatTimelineState>? _timelineSubscription;
  bool _isTimelineAtBottom = true;
  bool _keepBottomOnNextLayout = false;
  double _lastViewInsetsBottom = 0;
  static const double _minBottomPanelHeight = 280.0;
  double _cachedKeyboardHeight = _minBottomPanelHeight;
  late final ScrollController _timelineScrollController;
  late final MessageKeyCache _messageItemKeys;
  int _lastSyncedMessageCount = 0;
  final Set<String> _transientSystemNotifyKeys = <String>{};
  double _lastTimelineScrollTop = 0;
  int _lastHistoryLoadTriggerAt = 0;
  bool _initialBottomAlignmentPending = true;
  // `mounted` remains true while Flutter has temporarily deactivated this
  // element during a route transition.  Lifecycle callbacks can arrive in
  // that narrow interval, when Riverpod's `ref` must not be accessed.
  bool _isInWidgetTree = true;
  final Map<String, _TypingEntry> _typingEntries = <String, _TypingEntry>{};
  late final ActiveConversationService _activeConversationService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _messageItemKeys = MessageKeyCache(maxSize: 100);
    _timerManager = ChatPageTimerManager();
    _activeConversationService = ref.read(
      activeConversationServiceProvider.notifier,
    );
    _timelineScrollController = ScrollController()
      ..addListener(_handleTimelineScroll);
    _mentionSearchController = TextEditingController();
    _composerFocusNode = FocusNode()..addListener(_onComposerFocusChanged);
    _voiceCoordinator = ChatVoicePlaybackCoordinator(
      ref: ref,
      chatId: widget.args.chatId,
      onError: (msg) {
        if (mounted) {
          _showAttachmentError(context, msg);
        }
      },
    );
    _activeHighlightedMessageId =
        widget.args.highlightedMessageId ?? widget.args.anchorMessageId;
    _timelineSubscription = ref.listenManual<ChatTimelineState>(
      chatTimelineControllerProvider(widget.args.chatId),
      (previous, next) {
        _handleTimelineStateChanged(previous, next);
      },
    );

    // ===== 关键路径：首帧前初始化 =====
    // 1. 立即启动非阻塞型 Timer（打字清理、语音补偿等）
    _voiceCoordinator.startVoicePlayedCompensation();
    _startTypingCleanupTimer();

    // 2. 延迟到首帧渲染完成后执行。Riverpod 不允许在 widget tree
    //    构建期间修改 provider；缓存命中时 hydrateFromMemory 会同步更新
    //    ChatController 和 ChatTimelineController，因此必须在此处执行。
    //    网络刷新仍在水合后异步执行。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(chatControllerProvider(widget.args.chatId).notifier)
          .hydrateFromMemory(widget.args);
      // 激活当前会话（角标处理）
      _activateCurrentConversation();
      // 初始化聊天页面（关键路径：加载消息数据）
      unawaited(_initializeChatPage());
    });

    // 3. 次优先级任务：延迟到第二帧后执行（贴纸预热、撤回配置、语音补偿恢复）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_warmupStickerCatalog());
        unawaited(_loadRecallConfig());
      });
    });
  }

  void _updateState(VoidCallback fn) {
    if (mounted) {
      setState(fn);
    }
  }

  void _onComposerFocusChanged() {
    if (_composerFocusNode.hasFocus) {
      if (_isEmojiPanelVisible || _isMorePanelVisible) {
        setState(() {
          _isEmojiPanelVisible = false;
          _isMorePanelVisible = false;
        });
      }
    }
  }

  /// 激活当前会话（用于角标智能处理）
  void _activateCurrentConversation() {
    if (!mounted) return;
    final chatId = widget.args.chatId;
    // 从 BadgeState 读取该会话进入时的未读数（单一数据源）
    final badgeState = ref.read(badgeServiceProvider);
    final unreadAtEntry = badgeState.conversationBadges[chatId] ?? 0;

    // 激活当前会话（告知 Tab 栏需要扣除的未读数）
    _activeConversationService.activateChat(chatId, unreadCount: unreadAtEntry);

    // 免打扰会话未计入 totalUnreadCount，清零时不得误扣其他正常会话未读数
    final conversations = ref.read(
      conversationListControllerProvider.select((s) => s.conversations),
    );
    var isMuted = false;
    for (final c in conversations) {
      if (c.chatId == chatId) {
        isMuted = c.isMuted;
        break;
      }
    }

    // 清除该会话的角标（用户已在聊天页，消息应视为已读）
    ref
        .read(badgeServiceProvider.notifier)
        .clearConversationBadge(chatId, isMuted: isMuted);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && _isInWidgetTree) {
      // 回前台：检查 WebSocket 连接并重试发送中消息
      unawaited(_handleResumeFromBackground());
    }
  }

  /// 回前台时的恢复逻辑（根治方案）
  Future<void> _handleResumeFromBackground() async {
    // 在每次使用 ref 之前都检查 mounted，避免 widget disposed 后访问 ref
    if (!mounted || !_isInWidgetTree) return;

    // 1. 如果 WebSocket 未连接：
    // 若正在连接或认证中（例如 AppLifecycleManager 已触发重连），直接等待 authSucceeded 回调拉取离线消息，避免竞态重复重连
    final socketClient = ref.read(imSocketClientProvider);
    if (socketClient.state == ImSocketConnectionState.connecting ||
        socketClient.state == ImSocketConnectionState.probing ||
        socketClient.state == ImSocketConnectionState.authenticating ||
        socketClient.state == ImSocketConnectionState.reauthenticating ||
        socketClient.state == ImSocketConnectionState.reconnectWaiting) {
      return;
    }
    if (socketClient.state != ImSocketConnectionState.connected) {
      debugPrint(
        '[ChatPage] WebSocket disconnected on resume, triggering reconnect',
      );
      unawaited(socketClient.reconnect());
      // 重连成功后，authSucceeded 事件会自动触发 pullMessagesAfterReconnect
      return;
    }

    // 2. WebSocket 已连接：直接拉取离线消息（后台期间可能收到的对方消息）
    if (!mounted || !_isInWidgetTree) return;
    try {
      final command = OpenChatCommand.fromArgs(widget.args);
      final timelineController = ref.read(
        chatTimelineControllerProvider(widget.args.chatId).notifier,
      );
      await timelineController.pullMessagesAfterReconnect(command: command);
    } catch (e) {
      // controller 可能已被 dispose（多层导航场景），安全忽略
      debugPrint('[ChatPage] Resume handler skipped: $e');
    }
  }

  @override
  void deactivate() {
    _isInWidgetTree = false;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _isInWidgetTree = true;
  }

  @override
  void dispose() {
    // 立即移除 lifecycle observer，避免已 disposed 的页面仍收到回前台事件
    WidgetsBinding.instance.removeObserver(this);

    // 延迟注销当前对话，避免在 widget tree finalizing 期间修改 provider 状态；
    // 传入当前 chatId 防止快速切聊（A→B）时旧页面 dispose 误注销新会话。
    final disposedChatId = widget.args.chatId;
    Future.microtask(
      () => _activeConversationService.deactivateChat(disposedChatId),
    );

    // 不在 dispose 中手动 invalidate provider
    // 原因：多层同名 chatId 导航时（如名片分享链），dispose 会 invalidate
    // 仍在被其他 ChatPage 使用的 provider 实例，导致状态被重置为 initial
    // Riverpod family-scoped provider 在所有 listener 消失后会自动 GC
    // 统一取消所有 Timer（通过 TimerManager 管理）
    _timerManager.cancelAll();
    _recordAmplitudeSubscription?.cancel();
    _timelineSubscription?.close();
    _voiceCoordinator.dispose();
    _recordingHudNotifier.dispose();
    _timelineScrollController.dispose();
    _mentionSearchController.dispose();
    _suggestedMemesTimer?.cancel();
    _composerFocusNode.removeListener(_onComposerFocusChanged);
    _composerFocusNode.dispose();
    super.dispose();
  }

  /// 智能返回：优先使用 pop 回到来源页（搜索结果页/会话列表等），
  /// 无法 pop 时降级到会话列表，避免路由栈循环跳转
  void _handleBackToConversations(BuildContext context) {
    if (!context.mounted) return;
    // 优先尝试 pop，能回到来源页（search / conversations）
    if (context.canPop()) {
      context.pop();
    } else {
      // 无法 pop 时（如直接从外部 deep link 进入），降级到会话列表
      context.goNamed(RouteNames.conversations);
    }
  }

  Future<void> _initializeChatPage() async {
    await ref
        .read(chatControllerProvider(widget.args.chatId).notifier)
        .initialize(widget.args);
    // 记录当前会话为已读可见（替代 ChatReceiptController）
    ref
        .read(chatReceiptLastVisibleChatIdProvider(widget.args.chatId).notifier)
        .state = widget
        .args
        .chatId;
    await _rehydrateReeditHints();
    if (!mounted) {
      return;
    }
    _handleInitialViewport();
  }

  void _handleTimelineStateChanged(
    ChatTimelineState? previous,
    ChatTimelineState next,
  ) {
    if (!mounted || next.messages.isEmpty) {
      return;
    }
    if (widget.args.conversationType == ConversationType.group) {
      final recentOutgoingMessageIds = next.messages
          .where(_isReadReceiptMessageConfirmed)
          .map(_resolveReadReceiptTargetMessageId)
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
      unawaited(
        ref
            .read(readReceiptSummaryStoreProvider.notifier)
            .prefetchSummaries(recentOutgoingMessageIds),
      );
    }
    if (_initialBottomAlignmentPending &&
        widget.args.entryMode != ChatEntryMode.anchor &&
        widget.args.entryMode != ChatEntryMode.restore) {
      _ensureInitialBottomVisibility();
    }
    if (previous == null || previous.messages.isEmpty) {
      return;
    }
    final previousLastKey = _messageIdentityKey(previous.messages.last);
    final nextLastKey = _messageIdentityKey(next.messages.last);
    if (previousLastKey.isEmpty || nextLastKey.isEmpty) {
      return;
    }
    final appendedToTail =
        next.messages.length > previous.messages.length &&
        previousLastKey != nextLastKey;
    if (!appendedToTail) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_isTimelineAtBottom) {
        _scrollTimelineToBottom();
      }
    });
  }

  String _messageIdentityKey(Message message) {
    final messageId = message.messageId.trim();
    if (messageId.isNotEmpty) {
      return messageId;
    }
    return message.clientMessageId?.trim() ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final viewInsetsBottom = MediaQuery.of(context).viewInsets.bottom;
    // 仅在输入框聚焦且软键盘高度达到合理阈值时记录键盘高度
    // 严禁在失焦或收起动画过程中（viewInsetsBottom 递减）覆盖已缓存的高度
    if (_composerFocusNode.hasFocus && viewInsetsBottom >= 200.0) {
      if (viewInsetsBottom > _cachedKeyboardHeight ||
          (viewInsetsBottom >= _minBottomPanelHeight &&
              viewInsetsBottom == _lastViewInsetsBottom)) {
        _cachedKeyboardHeight = viewInsetsBottom;
      }
    }
    if (viewInsetsBottom != _lastViewInsetsBottom) {
      final shouldKeepBottom = _isTimelineAtBottom || _keepBottomOnNextLayout;
      _lastViewInsetsBottom = viewInsetsBottom;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !shouldKeepBottom) {
          return;
        }
        _scrollTimelineToBottom();
        _keepBottomOnNextLayout = false;
      });
    }
    ref.watch(chatRealtimeBindingProvider(widget.args.chatId));
    ref.listen<ChatRuntimeNotice?>(
      chatRuntimeNoticeProvider(widget.args.chatId),
      (prev, next) {
        if (next == null || next.chatId != widget.args.chatId || !mounted) {
          return;
        }
        ref.read(chatRuntimeNoticeProvider(widget.args.chatId).notifier).state =
            null;
        final groupId = _resolveGroupId(
          widget.args.conversationType == ConversationType.group,
        );
        if (groupId != null && groupId.trim().isNotEmpty) {
          final args = GroupContextArgs(groupId: groupId, groupName: '');
          ref.invalidate(groupSettingsControllerProvider(args));
          ref.invalidate(groupMembersFutureProvider(groupId));
        }
        _showAttachmentError(context, next.message);
        if (next.redirectToConversations) {
          final router = GoRouter.of(context);
          Future<void>.delayed(const Duration(milliseconds: 180), () {
            if (!mounted) {
              return;
            }
            router.goNamed(RouteNames.conversations);
          });
        }
      },
    );
    ref.listen<ChatRealtimeSignal?>(
      chatRealtimeSignalProvider(widget.args.chatId),
      (prev, next) {
        if (next == null || next.chatId != widget.args.chatId || !mounted) {
          return;
        }
        ref
                .read(chatRealtimeSignalProvider(widget.args.chatId).notifier)
                .state =
            null;
        _handleRealtimeSignal(next);
      },
    );
    // ===== 精确订阅优化：仅监听实际使用的字段，减少 60-70% 不必要 rebuild =====
    final strings = ref.watch(appStringsProvider);
    // 仅订阅页面状态字段：每个字段独立订阅，避免无关字段变化触发 rebuild
    final pageStatus = ref.watch(
      chatControllerProvider(
        widget.args.chatId,
      ).select((state) => state.pageStatus),
    );
    final pendingAction = ref.watch(
      chatControllerProvider(
        widget.args.chatId,
      ).select((state) => state.pendingAction),
    );
    final isReadOnly = ref.watch(
      chatControllerProvider(
        widget.args.chatId,
      ).select((state) => state.isReadOnly),
    );
    final pageError = ref.watch(
      chatControllerProvider(widget.args.chatId).select((state) => state.error),
    );
    final chatTitleFromState = ref.watch(
      chatControllerProvider(
        widget.args.chatId,
      ).select((state) => state.chatTitle),
    );
    final entryArgs = ref.watch(
      chatControllerProvider(
        widget.args.chatId,
      ).select((state) => state.entryArgs),
    );
    // 仅订阅消息时间线字段：messages、status、viewportState 独立订阅
    final timelineMessages = ref.watch(
      chatTimelineControllerProvider(
        widget.args.chatId,
      ).select((state) => state.messages),
    );
    final timelineStatus = ref.watch(
      chatTimelineControllerProvider(
        widget.args.chatId,
      ).select((state) => state.status),
    );
    final timelineViewportState = ref.watch(
      chatTimelineControllerProvider(
        widget.args.chatId,
      ).select((state) => state.viewportState),
    );
    final timelineError = ref.watch(
      chatTimelineControllerProvider(
        widget.args.chatId,
      ).select((state) => state.error),
    );
    final timelineQuotePreviewCache = ref.watch(
      chatTimelineControllerProvider(
        widget.args.chatId,
      ).select((state) => state.quotePreviewCache),
    );
    // 仅订阅媒体选择状态：isPicking
    final isMediaPicking = ref.watch(
      chatMediaControllerProvider(
        widget.args.chatId,
      ).select((state) => state.isPicking),
    );
    final composer = ref.watch(chatComposerControllerProvider);
    // 仅精确订阅当前会话对象，避免其它会话更新触发本聊天页全量 rebuild
    final conversation = ref.watch(
      conversationListControllerProvider.select(
        (state) => _resolveConversation(state.conversations),
      ),
    );

    final chatTitle = chatTitleFromState ?? strings.chatTitle;
    final isBusy =
        pendingAction == ChatPendingAction.sendingMessage || isMediaPicking;
    final isGroupChat = widget.args.conversationType == ConversationType.group;
    final groupId = _resolveGroupId(isGroupChat);
    final groupSettingsState = groupId == null
        ? null
        : ref.watch(
            groupSettingsControllerProvider(
              GroupContextArgs(groupId: groupId, groupName: chatTitle),
            ),
          );
    final groupNoticeText = _resolveGroupNoticeText(groupSettingsState);
    final groupMembersAsync = groupId == null
        ? const AsyncValue<List<GroupMember>>.data(<GroupMember>[])
        : ref.watch(groupMembersFutureProvider(groupId));
    final currentUserId = ref.watch(authSessionProvider).userId;
    final groupMembers = groupMembersAsync.valueOrNull ?? const <GroupMember>[];
    final groupRestrictionHint = _resolveGroupSendRestrictionHint(
      groupSettingsState: groupSettingsState,
      currentUserId: currentUserId,
      conversation: conversation,
    );
    final canMentionAll = _resolveCanMentionAll(
      members: groupMembers,
      currentUserId: currentUserId,
    );
    // 增量同步消息 Key：仅处理新增消息，避免每次 build 遍历全量消息
    final currentCount = timelineMessages.length;
    if (currentCount != _lastSyncedMessageCount) {
      final start =
          _lastSyncedMessageCount > 0 && currentCount > _lastSyncedMessageCount
          ? _lastSyncedMessageCount
          : 0;
      for (var index = start; index < currentCount; index++) {
        final msg = timelineMessages[index];
        final renderKey = _messageRenderKey(msg, index);
        _messageItemKeys.putIfAbsent(renderKey, GlobalKey.new);
      }
      _lastSyncedMessageCount = currentCount;
      _messageItemKeys.evict(); // LRU 回收超出限制的旧 Key
    }
    final timelineMessageKeys = _messageItemKeys;
    final filteredMentionMembers = _filterMentionMembers(
      members: groupMembers,
      keyword: _mentionKeyword,
    );
    final memberCount = _resolveMemberCount(
      context,
      conversation: conversation,
      groupSettingsState: groupSettingsState,
    );
    final shouldShowEditableComposer =
        !_isSelectionMode && !isReadOnly && groupRestrictionHint == null;
    final isBottomPanelActive =
        !_isVoiceMode && (_isMorePanelVisible || _isEmojiPanelVisible);
    final fullExpandedComposerOnly =
        shouldShowEditableComposer && _isFullExpanded;
    final composerWidget = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_suggestedMemes.isNotEmpty && !_isVoiceMode && !_isSelectionMode)
          _buildMemeSuggestionBar(composer),
        ChatComposer(
          composer: composer,
          focusNode: _composerFocusNode,
          isSending: isBusy,
          hintText: strings.inputMessage,
          quoteInfo: _quoteInfo,
          onClearQuote: _clearQuoteReply,
          onContentInserted: _handleImeContentInserted,
          includeBottomSafeArea: !isBottomPanelActive,
          onTapInput: () {
            if (_isMorePanelVisible || _isEmojiPanelVisible) {
              setState(() {
                _isMorePanelVisible = false;
                _isEmojiPanelVisible = false;
              });
            }
          },
          onChanged: (value) {
            _updateComposerLineCount(value);
            _checkMemeSuggestions(value);
            _handleComposerChanged(
              value,
              isGroupChat: isGroupChat,
              groupId: groupId,
              isReadOnly: isReadOnly,
            );
          },
      onTapVoice: () {
        if (!_ensureConversationWritable(context)) {
          return;
        }
        if (_isMorePanelVisible || _isEmojiPanelVisible) {
          setState(() {
            _isMorePanelVisible = false;
            _isEmojiPanelVisible = false;
          });
        }
        if (_isMentionPanelVisible) {
          _closeMentionPanel();
        }
        setState(() {
          _isVoiceMode = !_isVoiceMode;
        });
      },
      fullExpanded: _isFullExpanded,
      showExpandAction: _showExpandIcon(composer.textController.text),
      composerHeight: _composerHeight(),
      onToggleExpand: _toggleFullExpand,
      voiceMode: _isVoiceMode,
      isRecording: _isRecording,
      isCancelReady: _isCancelReady,
      onVoicePressStart: _startVoiceRecording,
      onVoicePressMove: _updateVoiceRecordingGesture,
      onVoicePressEnd: _finishVoiceRecording,
      onVoicePressCancel: _cancelVoiceRecording,
      onTapEmoji: () {
        final shouldKeepBottom = _isTimelineAtBottom;
        final willShowEmoji = !_isEmojiPanelVisible;
        if (willShowEmoji) {
          _composerFocusNode.unfocus();
        }
        setState(() {
          _isEmojiPanelVisible = willShowEmoji;
          _isVoiceMode = false;
          _keepBottomOnNextLayout = shouldKeepBottom;
          if (_isEmojiPanelVisible) {
            _isMorePanelVisible = false;
          }
        });
        if (_isEmojiPanelVisible && _isMentionPanelVisible) {
          _closeMentionPanel();
        }
        if (shouldKeepBottom) {
          _scheduleBottomStick();
        }
      },
      onSend: (value) async {
        if (!_ensureConversationWritable(context)) {
          return;
        }
        // Clear composer synchronously before sending to avoid text overlap
        // with the optimistic message in the timeline.
        final trimmedValue = value.trim();
        if (trimmedValue.isEmpty) {
          return;
        }
        if (_suggestedMemes.isNotEmpty) {
          setState(() {
            _suggestedMemes = const <MemeItem>[];
          });
        }
        final quoteInfo = _quoteInfo;
        final mentionPayload = _buildMentionPayload(trimmedValue);
        composer.clear();
        _updateComposerLineCount('');
        _clearQuoteReply();
        _resetMentionState();
        if (_isMorePanelVisible || _isEmojiPanelVisible || _isFullExpanded) {
          setState(() {
            _isMorePanelVisible = false;
            _isEmojiPanelVisible = false;
            _isFullExpanded = false;
          });
        }
        final sent = await ref
            .read(chatControllerProvider(widget.args.chatId).notifier)
            .sendText(
              trimmedValue,
              quoteInfo: quoteInfo,
              atUserIds: mentionPayload.atUserIds,
              mentions: mentionPayload.mentions,
            );
        if (!sent) {
          if (!context.mounted) {
            return;
          }
          final error = ref
              .read(chatControllerProvider(widget.args.chatId))
              .error;
          if (_handleGroupLifecycleRequestError(
            context,
            error,
            fallbackNotice: strings.chatGroupRemovedCannotSend,
          )) {
            return;
          }
          final errorMessage = error?.message.trim() ?? '';
          _showAttachmentError(
            context,
            errorMessage.isNotEmpty ? errorMessage : strings.messageFailed,
          );
          return;
        }
      },
      onOpenAttachmentMenu: () {
        final shouldKeepBottom = _isTimelineAtBottom;
        final willShowMore = !_isMorePanelVisible;
        if (willShowMore) {
          _composerFocusNode.unfocus();
        }
        setState(() {
          _isMorePanelVisible = willShowMore;
          _keepBottomOnNextLayout = shouldKeepBottom;
          if (_isMorePanelVisible) {
            _isEmojiPanelVisible = false;
          }
        });
        if ((_isMorePanelVisible || _isEmojiPanelVisible) &&
            _isMentionPanelVisible) {
          _closeMentionPanel();
        }
        if (shouldKeepBottom) {
          _scheduleBottomStick();
        }
      },
    ),
  ],
);
    final effectivePanelHeight =
        math.max(_minBottomPanelHeight, _cachedKeyboardHeight);
    final panelDisplayHeight =
        math.max(0.0, effectivePanelHeight - viewInsetsBottom);
    final composerPanel = !_isVoiceMode && _isMentionPanelVisible
        ? ChatMentionPanel(
            searchController: _mentionSearchController,
            items: filteredMentionMembers,
            loading: groupMembersAsync.isLoading,
            canMentionAll: canMentionAll,
            onKeywordChanged: (value) {
              setState(() {
                _mentionKeyword = value;
              });
            },
            onClose: _closeMentionPanel,
            onSelectAll: () => _applyMentionSelection(
              mentionName: ref.read(appStringsProvider).chatMentionAllMembers,
              userId: '-1',
            ),
            onSelectItem: _applyMentionMemberSelection,
          )
        : !_isVoiceMode && _isEmojiPanelVisible
        ? SizedBox(
            height: panelDisplayHeight,
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: effectivePanelHeight,
                maxHeight: effectivePanelHeight,
                child: SizedBox(
                  height: effectivePanelHeight,
                  child: ChatEmojiStickerPanel(
                    stickerRepository: ref.read(stickerRepositoryProvider),
                    fileRepository: ref.read(fileRepositoryProvider),
                    mediaPickerService: ref.read(mediaPickerServiceProvider),
                    currentUserId: ref.read(authSessionProvider).userId,
                    maxStickerCount: _maxStickerCount,
                    onManage: () =>
                        context.pushNamed(RouteNames.chatStickerManage),
                    onInsertEmoji: (emojiCode) {
                      _insertEmojiIntoComposer(composer, emojiCode);
                    },
                    onDeleteEmoji: () {
                      _deleteEmojiFromComposer(composer);
                    },
                    onSendSticker: _sendStickerPayload,
                    onShowNotice: (text) => _showAttachmentError(context, text),
                    onShowSuccessNotice: (text) =>
                        _showAttachmentSuccess(context, text),
                  ),
                ),
              ),
            ),
          )
        : _isMorePanelVisible
        ? SizedBox(
            height: panelDisplayHeight,
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: effectivePanelHeight,
                maxHeight: effectivePanelHeight,
                child: SizedBox(
                  height: effectivePanelHeight,
                  child: ChatMorePanel(
                    strings: strings,
                    onExecuteAction: (action) async {
                      setState(() {
                        _isMorePanelVisible = false;
                      });
                      await _handleMorePanelAction(
                        ref: ref,
                        action: action,
                        pageState: ChatPageState(
                          entryArgs: entryArgs,
                          pageStatus: pageStatus,
                          pendingAction: pendingAction,
                          isReadOnly: isReadOnly,
                          error: pageError,
                          chatTitle: chatTitleFromState,
                        ),
                        chatTitle: chatTitle,
                      );
                    },
                  ),
                ),
              ),
            ),
          )
        : null;
    final composerPanels = composerPanel == null
        ? const <Widget>[]
        : <Widget>[composerPanel];
    final body = switch (pageStatus) {
      ChatPageStatus.initial ||
      ChatPageStatus.initializing => const MessageSkeleton(),
      ChatPageStatus.failed => AppErrorView(
        error: pageError,
        onRetry: () {
          unawaited(_initializeChatPage());
        },
      ),
      ChatPageStatus.ready =>
        fullExpandedComposerOnly
            ? Column(
                children: [
                  Expanded(child: composerWidget),
                  ...composerPanels,
                ],
              )
            : Column(
                children: [
                  if (!_isSelectionMode && groupNoticeText.isNotEmpty)
                    ChatGroupNoticeBanner(
                      notice: groupNoticeText,
                      onTap: () => _openGroupAnnouncement(
                        context,
                        groupId: groupId,
                        groupName: chatTitle,
                      ),
                      onDismiss: () {
                        setState(() {
                          _dismissedGroupNoticeSignature =
                              _groupNoticeSignature(groupNoticeText);
                        });
                      },
                    ),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ThemeColors.surfaceDim(context),
                      ),
                      child: switch (timelineStatus) {
                        ChatTimelineStatus.failed => AppErrorView(
                          error: timelineError,
                          onRetry: () {
                            unawaited(_initializeChatPage());
                          },
                        ),
                        _ => ChatTimeline(
                          messages: timelineMessages,
                          messageItemKeys: timelineMessageKeys,
                          controller: _timelineScrollController,
                          quotePreviewCache: timelineQuotePreviewCache,
                          highlightedMessageId: _activeHighlightedMessageId,
                          contextMenuMessageId: _contextMenuMessageId,
                          selectionMode: _isSelectionMode,
                          selectedMessageIds: _selectedMessageIds,
                          isLoadingOlder:
                              timelineStatus == ChatTimelineStatus.loading,
                          onLoadOlder:
                              timelineViewportState?.hasMoreBefore == true
                              ? () async {
                                  final notice = strings.chatNoMoreMessages;
                                  final beforeCount = timelineMessages.length;
                                  await ref
                                      .read(
                                        chatTimelineControllerProvider(
                                          widget.args.chatId,
                                        ).notifier,
                                      )
                                      .loadOlder(chatId: entryArgs.chatId);
                                  if (!mounted || !context.mounted) {
                                    return;
                                  }
                                  final nextTimeline = ref.read(
                                    chatTimelineControllerProvider(
                                      widget.args.chatId,
                                    ),
                                  );
                                  if (beforeCount ==
                                          nextTimeline.messages.length &&
                                      nextTimeline
                                              .viewportState
                                              ?.hasMoreBefore ==
                                          false) {
                                    _showAttachmentError(context, notice);
                                  }
                                }
                              : null,
                          onRetryMessage: (message) async {
                            if (message.type == MessageType.text) {
                              final retried = await ref
                                  .read(
                                    chatControllerProvider(
                                      widget.args.chatId,
                                    ).notifier,
                                  )
                                  .retryFailedMessage(
                                    message.clientMessageId ??
                                        message.messageId,
                                  );
                              if (retried && context.mounted) {
                                _showAttachmentError(
                                  context,
                                  strings.chatRetryingMessage,
                                );
                              }
                              return;
                            }
                            if (message.type == MessageType.voice) {
                              final retried = await _retryVoiceMessage(message);
                              if (!retried && context.mounted) {
                                _showAttachmentError(
                                  context,
                                  strings.chatVoiceUploadRetry,
                                );
                              }
                              return;
                            }
                            final handled = await ref
                                .read(
                                  chatMediaControllerProvider(
                                    widget.args.chatId,
                                  ).notifier,
                                )
                                .retryFailedMessage(
                                  failedMessage: message,
                                  entryArgs: entryArgs,
                                  chatTitle: chatTitle,
                                );
                            if (!handled) {
                              final error = ref
                                  .read(
                                    chatMediaControllerProvider(
                                      widget.args.chatId,
                                    ),
                                  )
                                  .error;
                              if (error != null && context.mounted) {
                                if (_handleGroupLifecycleRequestError(
                                  context,
                                  error,
                                  fallbackNotice:
                                      strings.chatGroupRemovedCannotSend,
                                )) {
                                  return;
                                }
                                _showAttachmentError(context, error.message);
                              }
                            }
                          },
                          onOpenMessage: (message) {
                            if (_isSelectionMode) {
                              _toggleSelection(message);
                              return;
                            }
                            _openMessagePreview(context, message);
                          },
                          onPauseVoiceMessage: (message) {
                            unawaited(_voiceCoordinator.pause(message));
                          },
                          onResumeVoiceMessage: (message) {
                            unawaited(_voiceCoordinator.resume(
                              message,
                              fileUnavailableMsg:
                                  strings.chatVoiceFileUnavailable,
                              playUrlFailedMsg: strings.chatVoicePlayUrlFailed,
                            ));
                          },
                          onReplayVoiceMessage: (message) {
                            unawaited(_voiceCoordinator.replay(
                              message,
                              fileUnavailableMsg:
                                  strings.chatVoiceFileUnavailable,
                              playUrlFailedMsg: strings.chatVoicePlayUrlFailed,
                            ));
                          },
                          onLongPressMessageWithRect:
                              (message, globalPosition, anchorRect) {
                                if (_isSelectionMode) {
                                  _toggleSelection(message);
                                  return;
                                }
                                _suppressNextOpenMessageId =
                                    _messageSelectionKey(message);
                                _showMessageActions(
                                  context,
                                  message,
                                  globalPosition: globalPosition,
                                  anchorRect: anchorRect,
                                );
                              },
                          voicePlaybackCoordinator: _voiceCoordinator,
                          onOpenReadReceipt: isGroupChat
                              ? (message) => _showReadReceiptSheet(
                                  context,
                                  chatTitle: chatTitle,
                                  message: message,
                                )
                              : null,
                          onToggleSelection: _toggleSelection,
                          onOpenMentionUser: _openMentionUserProfile,
                          onOpenQuotedMessage: _openQuotedMessage,
                          onOpenLink: _handleTextLinkTap,
                          onReeditRecalledMessage: _handleReeditAfterRecall,
                          showSenderNamesForIncoming: isGroupChat,
                          watermarkText: _resolveCurrentUserDisplayName(
                            currentUserId,
                          ),
                          outgoingFooterLabelBuilder: isGroupChat
                              ? (message) => _buildReadReceiptEntryText(
                                  message,
                                  strings,
                                  ref.read(readReceiptSummaryStoreProvider),
                                )
                              : null,
                        ),
                      },
                    ),
                  ),
                  if (_isSelectionMode)
                    ChatMultiSelectToolbar(
                      onForward: () => _confirmSelectionForward(context),
                      onFavorite: () => _favoriteSelectedMessages(context),
                      onDelete: () => _deleteSelectedMessages(context),
                    )
                  else if (BpmCardPayload.isOaAssistant(
                    targetId: widget.args.targetId,
                    title: widget.args.title,
                  ))
                    SafeArea(
                      top: false,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: Border(
                            top: BorderSide(
                              color: Theme.of(context)
                                  .dividerColor
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextButton.icon(
                                onPressed: () => context.push(
                                  RoutePaths.bpmCenter,
                                  extra: BpmTabKind.pending,
                                ),
                                icon: const Icon(
                                  Icons.pending_actions_outlined,
                                  size: 18,
                                ),
                                label: const Text('待我审批'),
                              ),
                            ),
                            Expanded(
                              child: TextButton.icon(
                                onPressed: () =>
                                    context.push(RoutePaths.bpmStart),
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 18,
                                ),
                                label: const Text('发起审批'),
                              ),
                            ),
                            Expanded(
                              child: TextButton.icon(
                                onPressed: () => context.push(
                                  RoutePaths.bpmCenter,
                                  extra: BpmTabKind.myApplication,
                                ),
                                icon: const Icon(
                                  Icons.dashboard_outlined,
                                  size: 18,
                                ),
                                label: const Text('审批中心'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (isReadOnly || groupRestrictionHint != null)
                    ChatReadonlyFooter(
                      hintText: isReadOnly
                          ? _resolveReadOnlyHint()
                          : groupRestrictionHint!,
                    )
                  else ...[
                    composerWidget,
                    ...composerPanels,
                  ],
                ],
              ),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBackToConversations(context);
        }
      },
      child: Scaffold(
        backgroundColor: ThemeColors.scaffoldBg(context),
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: _isSelectionMode
              ? _buildSelectionAppBar(strings)
              : ChatPageHeader(
                  title: chatTitle,
                  subtitle: isGroupChat
                      ? _resolveGroupSubtitle(context, memberCount: memberCount)
                      : _resolveSingleChatSubtitle(
                          context,
                          conversation: conversation,
                        ),
                  showBack: !widget.embedded,
                  onBack: () => _handleBackToConversations(context),
                  onInitiateGroup: () {
                    context.pushNamed(
                      RouteNames.initiateGroup,
                      extra: const InitiateGroupArgs.create(),
                    );
                  },
                  onOpenSettings: () {
                    if (widget.embedded) {
                      setState(() {
                        _showEmbeddedSettingsDrawer =
                            !_showEmbeddedSettingsDrawer;
                      });
                      return;
                    }
                    if (isGroupChat) {
                      context.pushNamed(
                        RouteNames.groupSettings,
                        extra: GroupContextArgs(
                          groupId: widget.args.targetId ?? widget.args.chatId,
                          groupName: chatTitle,
                        ),
                      );
                      return;
                    }
                    if (widget.args.targetId == null ||
                        widget.args.targetId!.isEmpty) {
                      return;
                    }
                    context.pushNamed(
                      RouteNames.chatSettings,
                      extra: ChatEntryArgs.latest(
                        chatId: widget.args.chatId,
                        conversationType: widget.args.conversationType,
                        targetId: widget.args.targetId,
                        title: chatTitle,
                      ),
                    );
                  },
                ),
        ),
        body: Stack(
          children: [
            body,
            if (_isRecording)
              ValueListenableBuilder<ChatRecordingHudState>(
                valueListenable: _recordingHudNotifier,
                builder: (context, hud, _) {
                  return ChatRecordingOverlay(
                    recordingElapsedMs: hud.elapsedMs,
                    recordingAmplitude: hud.amplitude,
                    isCancelReady: hud.isCancelReady,
                  );
                },
              ),
            if (widget.embedded && _showEmbeddedSettingsDrawer) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      setState(() => _showEmbeddedSettingsDrawer = false),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.16),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                bottom: 0,
                width: AppBreakpoints.chatDrawerWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ThemeColors.surface(context),
                    border: Border(
                      left: BorderSide(color: ThemeColors.divider(context)),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 20,
                        offset: Offset(-4, 0),
                      ),
                    ],
                  ),
                  child: isGroupChat
                      ? GroupSettingsPage(
                          args: GroupContextArgs(
                            groupId: widget.args.targetId ?? widget.args.chatId,
                            groupName: chatTitle,
                          ),
                        )
                      : (widget.args.targetId != null &&
                              widget.args.targetId!.isNotEmpty)
                          ? ChatSettingsPage(
                              args: ChatEntryArgs.latest(
                                chatId: widget.args.chatId,
                                conversationType: widget.args.conversationType,
                                targetId: widget.args.targetId,
                                title: chatTitle,
                              ),
                            )
                          : const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _handleRealtimeSignal(ChatRealtimeSignal signal) {
    switch (signal.action) {
      case 'voice_played':
        _handleVoicePlayedSignal(signal.payload);
        return;
      case 'typing':
        _handleTypingSignal(signal.payload);
        return;
      case 'group_member_mute_changed':
      case 'group_mute_all_changed':
      case 'group_member_added':
      case 'group_member_removed':
      case 'group_owner_transferred':
      case 'group_disbanded':
        _handleGroupSystemSignal(signal);
        return;
      default:
        return;
    }
  }

  void _handleVoicePlayedSignal(Map<String, Object?> payload) {
    final messageId = payload['messageId']?.toString().trim() ?? '';
    if (messageId.isEmpty || messageId == '0') {
      return;
    }
    final incomingChatId = payload['chatId']?.toString().trim() ?? '';
    if (incomingChatId.isNotEmpty &&
        incomingChatId != '0' &&
        incomingChatId != widget.args.chatId.trim()) {
      return;
    }
    _voiceCoordinator.handleRemoteVoicePlayed(messageId);
  }

  void _handleTypingSignal(Map<String, Object?> payload) {
    final senderId = payload['senderId']?.toString().trim() ?? '';
    final currentUserId = ref.read(authSessionProvider).userId.trim();
    if (senderId.isEmpty || senderId == currentUserId) {
      return;
    }
    final senderName = payload['senderName']?.toString().trim() ?? '';
    final displayName = senderName.isNotEmpty ? senderName : senderId;
    setState(() {
      _typingEntries[senderId] = _TypingEntry(
        userId: senderId,
        userName: displayName,
        timestamp: DateTime.now(),
      );
    });
  }

  void _handleGroupSystemSignal(ChatRealtimeSignal signal) {
    if (widget.args.conversationType != ConversationType.group) {
      return;
    }
    final payload = signal.payload;
    final notifyGroupId = payload['groupId']?.toString().trim() ?? '';
    final currentGroupId = _resolveGroupId(true)?.trim() ?? '';
    if (notifyGroupId.isEmpty ||
        currentGroupId.isEmpty ||
        notifyGroupId != currentGroupId) {
      return;
    }
    final args = GroupContextArgs(groupId: notifyGroupId, groupName: '');
    final groupSettingsNotifier = ref.read(
      groupSettingsControllerProvider(args).notifier,
    );
    final groupMembersNotifier = ref.read(
      groupMembersControllerProvider(args).notifier,
    );

    if (signal.action == 'group_mute_all_changed') {
      final muted =
          payload['muted'] == true ||
          payload['muted']?.toString() == '1' ||
          payload['muted']?.toString().toLowerCase() == 'true';
      groupSettingsNotifier.applyRealtimeMuteAll(muted);
    }

    if (signal.action == 'group_member_mute_changed') {
      final memberUserId = payload['memberUserId']?.toString().trim() ?? '';
      final currentUserId = ref.read(authSessionProvider).userId.trim();
      if (memberUserId.isNotEmpty && memberUserId == currentUserId) {
        final muted =
            payload['muted'] == true ||
            payload['muted']?.toString() == '1' ||
            payload['muted']?.toString().toLowerCase() == 'true';
        groupSettingsNotifier.applyRealtimeCurrentUserMute(
          muted
              ? _normalizeNotifyTime(payload['muteEndTime']?.toString())
              : null,
        );
      }
    }

    if (signal.action == 'group_member_added') {
      final currentUserId = ref.read(authSessionProvider).userId.trim();
      final memberUserIds = payload['memberUserIds'];
      var currentUserAdded = false;
      if (memberUserIds is List) {
        for (final item in memberUserIds) {
          final nextId = item?.toString().trim() ?? '';
          if (nextId.isNotEmpty && nextId == currentUserId) {
            currentUserAdded = true;
            break;
          }
        }
      }
      if (currentUserAdded) {
        groupSettingsNotifier.markMembershipRestored();
        unawaited(
          ref
              .read(conversationListControllerProvider.notifier)
              .syncIncrementally(),
        );
        unawaited(groupSettingsNotifier.load());
        unawaited(groupMembersNotifier.load());
      } else {
        // 其他成员加入，仅局部刷新成员列表
        unawaited(groupMembersNotifier.load());
      }
    }

    if (signal.action == 'group_member_removed') {
      final memberUserId = payload['memberUserId']?.toString().trim() ?? '';
      final currentUserId = ref.read(authSessionProvider).userId.trim();
      if (memberUserId.isNotEmpty && memberUserId == currentUserId) {
        _redirectAfterRemovedFromGroup(
          context,
          ref.read(appStringsProvider).chatGroupRemovedCannotSend,
        );
        return;
      }
      // 其他成员移除，仅局部刷新成员列表
      unawaited(groupMembersNotifier.load());
    }

    if (signal.action == 'group_disbanded') {
      _redirectAfterRemovedFromGroup(
        context,
        ref.read(appStringsProvider).groupDissolved,
      );
      return;
    }

    final tipText = _resolveGroupSystemSignalText(signal);
    if (tipText.isEmpty) {
      return;
    }
    final eventKey = _groupSystemSignalKey(signal, tipText);
    if (_transientSystemNotifyKeys.contains(eventKey)) {
      return;
    }
    _transientSystemNotifyKeys.add(eventKey);
    final now = DateTime.now();
    ref
        .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
        .appendSingleMessage(
          Message(
            messageId:
                'system_notify_${now.microsecondsSinceEpoch}_${eventKey.hashCode}',
            chatId: widget.args.chatId,
            senderId: '0',
            senderName: '',
            type: MessageType.system,
            status: MessageStatus.sent,
            content: tipText,
            sentAt: now,
            isOutgoing: false,
          ),
        );

    if (signal.action == 'group_owner_transferred') {
      final currentUserId = ref.read(authSessionProvider).userId.trim();
      final oldOwnerId = payload['oldOwnerId']?.toString().trim() ?? '';
      final newOwnerId = payload['newOwnerId']?.toString().trim() ?? '';
      final strings = ref.read(appStringsProvider);
      if (newOwnerId.isNotEmpty && newOwnerId == currentUserId) {
        _showAttachmentError(context, strings.chatGroupYouAreNewOwner);
      } else if (oldOwnerId.isNotEmpty && oldOwnerId == currentUserId) {
        _showAttachmentError(context, strings.chatGroupYouTransferredOwner);
      }
      // 群主变更需要全量刷新群设置
      unawaited(
        ref
            .read(conversationListControllerProvider.notifier)
            .syncIncrementally(),
      );
      unawaited(groupSettingsNotifier.load());
      unawaited(groupMembersNotifier.load());
    }
  }

  String _groupSystemSignalKey(ChatRealtimeSignal signal, String tipText) {
    final payload = signal.payload;
    return [
      signal.action,
      payload['groupId']?.toString().trim() ?? '',
      payload['memberUserId']?.toString().trim() ?? '',
      payload['oldOwnerId']?.toString().trim() ?? '',
      payload['newOwnerId']?.toString().trim() ?? '',
      payload['muted']?.toString().trim() ?? '',
      payload['muteEndTime']?.toString().trim() ?? '',
      payload['tipContent']?.toString().trim() ?? '',
      tipText,
    ].join('|');
  }

  String _resolveGroupSystemSignalText(ChatRealtimeSignal signal) {
    final strings = ref.read(appStringsProvider);
    final payload = signal.payload;
    final tipContent = payload['tipContent']?.toString().trim() ?? '';
    if (tipContent.isNotEmpty) {
      return tipContent;
    }
    final renderedI18n = _renderSystemNotifyI18n(payload['i18n']);
    if (renderedI18n.isNotEmpty) {
      return renderedI18n;
    }
    switch (signal.action) {
      case 'group_mute_all_changed':
        final muted =
            payload['muted'] == true ||
            payload['muted']?.toString() == '1' ||
            payload['muted']?.toString().toLowerCase() == 'true';
        return muted
            ? strings.chatGroupMuteAllEnabled
            : strings.chatGroupMuteAllDisabled;
      case 'group_member_mute_changed':
        final muted =
            payload['muted'] == true ||
            payload['muted']?.toString() == '1' ||
            payload['muted']?.toString().toLowerCase() == 'true';
        final memberUserId = payload['memberUserId']?.toString().trim() ?? '';
        final currentUserId = ref.read(authSessionProvider).userId.trim();
        if (memberUserId.isNotEmpty && memberUserId == currentUserId) {
          if (!muted) {
            return strings.chatGroupYouUnmuted;
          }
          final muteEndTime = _normalizeNotifyTime(
            payload['muteEndTime']?.toString(),
          );
          if (muteEndTime != null && muteEndTime.isAfter(DateTime.now())) {
            return strings.chatGroupMutedUntil(_formatMuteUntil(muteEndTime));
          }
          return strings.chatGroupMutedNoSend;
        }
        return muted
            ? strings.chatGroupMemberMutedGeneric
            : strings.chatGroupMemberUnmutedGeneric;
      case 'group_member_added':
        return strings.chatGroupMemberAdded;
      case 'group_member_removed':
        return strings.chatGroupMemberRemoved;
      case 'group_owner_transferred':
        return strings.chatGroupOwnerTransferred;
      default:
        return '';
    }
  }

  DateTime? _normalizeNotifyTime(String? raw) {
    final value = int.tryParse(raw?.trim() ?? '');
    if (value == null || value <= 0) {
      return null;
    }
    final millis = value > 9999999999 ? value : value * 1000;
    return DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
  }

  String _renderSystemNotifyI18n(Object? rawI18n) {
    if (rawI18n is! Map) {
      return '';
    }
    final eventKey = rawI18n['eventKey']?.toString().trim() ?? '';
    if (eventKey.isEmpty) {
      return '';
    }
    final params = rawI18n['params'];
    final paramMap = params is Map
        ? params.map(
            (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
          )
        : const <String, String>{};
    final strings = ref.read(appStringsProvider);
    switch (eventKey) {
      case 'im.system.group_owner_transferred':
        final name = paramMap['newOwnerName']?.trim() ?? '';
        return name.isEmpty
            ? strings.chatGroupOwnerTransferred
            : strings.chatGroupOwnerTransferredTo(name);
      case 'im.system.group_member_added_one':
        final firstName = paramMap['firstName']?.trim() ?? '';
        return firstName.isEmpty
            ? strings.chatGroupMemberAdded
            : strings.chatGroupMemberAddedOne(firstName);
      case 'im.system.group_member_added_two':
        final firstName = paramMap['firstName']?.trim() ?? '';
        final secondName = paramMap['secondName']?.trim() ?? '';
        if (firstName.isEmpty || secondName.isEmpty) {
          return strings.chatGroupMemberAdded;
        }
        return strings.chatGroupMemberAddedTwo(firstName, secondName);
      case 'im.system.group_member_added_many':
        final firstName = paramMap['firstName']?.trim() ?? '';
        final secondName = paramMap['secondName']?.trim() ?? '';
        final otherCount = int.tryParse(paramMap['otherCount']?.trim() ?? '');
        if (firstName.isEmpty || secondName.isEmpty || otherCount == null) {
          return strings.chatGroupMemberAdded;
        }
        return strings.chatGroupMemberAddedMany(
          firstName,
          secondName,
          otherCount,
        );
      case 'im.system.group_member_removed':
        final memberName = paramMap['memberName']?.trim() ?? '';
        return memberName.isEmpty
            ? strings.chatGroupMemberRemoved
            : strings.chatGroupMemberRemovedNamed(memberName);
      case 'im.system.group_member_role_set_admin':
        final operatorName = paramMap['operatorName']?.trim() ?? '';
        final targetName = paramMap['targetName']?.trim() ?? '';
        if (operatorName.isEmpty || targetName.isEmpty) {
          return strings.chatGroupMemberRoleSetAdmin;
        }
        return strings.chatGroupMemberRoleSetAdminNamed(
          operatorName,
          targetName,
        );
      case 'im.system.group_member_role_set_member':
        final operatorName = paramMap['operatorName']?.trim() ?? '';
        final targetName = paramMap['targetName']?.trim() ?? '';
        if (operatorName.isEmpty || targetName.isEmpty) {
          return strings.chatGroupMemberRoleSetMember;
        }
        return strings.chatGroupMemberRoleSetMemberNamed(
          operatorName,
          targetName,
        );
      case 'im.system.group_member_muted':
        final memberName = paramMap['memberName']?.trim() ?? '';
        return memberName.isEmpty
            ? strings.chatGroupMemberMutedGeneric
            : strings.chatGroupMemberMutedNamed(memberName);
      case 'im.system.group_member_muted_until':
        final memberName = paramMap['memberName']?.trim() ?? '';
        final muteEndTime = paramMap['muteEndTime']?.trim() ?? '';
        if (memberName.isEmpty || muteEndTime.isEmpty) {
          return strings.chatGroupMemberMutedGeneric;
        }
        return strings.chatGroupMemberMutedUntil(memberName, muteEndTime);
      case 'im.system.group_member_unmuted':
        final memberName = paramMap['memberName']?.trim() ?? '';
        return memberName.isEmpty
            ? strings.chatGroupMemberUnmutedGeneric
            : strings.chatGroupMemberUnmutedNamed(memberName);
      case 'im.system.group_mute_all_enabled':
        return strings.chatGroupMuteAllEnabled;
      case 'im.system.group_mute_all_disabled':
        return strings.chatGroupMuteAllDisabled;
      default:
        return '';
    }
  }

  Conversation? _resolveConversation(List<Conversation> conversations) {
    for (final item in conversations) {
      if (item.chatId == widget.args.chatId) {
        return item;
      }
    }
    return null;
  }

  String? _resolveGroupId(bool isGroupChat) {
    if (!isGroupChat) {
      return null;
    }
    final targetId = widget.args.targetId?.trim() ?? '';
    if (targetId.isNotEmpty) {
      return targetId;
    }
    final chatId = widget.args.chatId.trim();
    if (chatId.isNotEmpty) {
      return chatId;
    }
    return null;
  }

  String _resolveGroupNoticeText(GroupSettingsState? groupSettingsState) {
    final notice = groupSettingsState?.notice.trim() ?? '';
    if (notice.isEmpty) {
      return '';
    }
    if (_dismissedGroupNoticeSignature == _groupNoticeSignature(notice)) {
      return '';
    }
    return notice;
  }

  String? _resolveGroupSendRestrictionHint({
    required GroupSettingsState? groupSettingsState,
    required String currentUserId,
    required Conversation? conversation,
  }) {
    if (widget.args.conversationType != ConversationType.group) {
      return null;
    }
    final strings = ref.read(appStringsProvider);
    if (conversation != null) {
      if (conversation.isGroupLeft) {
        return strings.groupLeftCannotSend;
      }
      if (conversation.isGroupKicked) {
        return strings.groupKickedCannotSend;
      }
      if (conversation.isGroupDisbanded) {
        return strings.groupDisbandedCannotSend;
      }
    }
    if (groupSettingsState == null) {
      return null;
    }
    if (groupSettingsState.membershipBlocked) {
      return strings.chatGroupRemovedCannotSend;
    }
    final muteEndTime = groupSettingsState.currentUserMuteEndTime?.toLocal();
    if (muteEndTime != null && muteEndTime.isAfter(DateTime.now())) {
      return strings.chatGroupMutedUntil(_formatMuteUntil(muteEndTime));
    }
    final canBypassMuteAll =
        groupSettingsState.currentUserRoleCode == 1 ||
        groupSettingsState.currentUserRoleCode == 2;
    if (groupSettingsState.muteAll && !canBypassMuteAll) {
      return strings.chatGroupMuteAllEnabled;
    }
    return null;
  }

  String? _resolveMemberCount(
    BuildContext context, {
    required Conversation? conversation,
    required GroupSettingsState? groupSettingsState,
  }) {
    final count =
        groupSettingsState?.memberCount ?? conversation?.groupMemberCount ?? 0;
    if (count <= 0) {
      return null;
    }
    return AppLocalizations.of(context).contactsCountPeople(count);
  }

  String _groupNoticeSignature(String notice) => notice.trim();

  String? _resolveGroupSubtitle(
    BuildContext context, {
    required String? memberCount,
  }) {
    final typingText = _resolveTypingText(context, isGroupChat: true);
    if (typingText != null) {
      return typingText;
    }
    return memberCount;
  }

  String _resolveSingleChatSubtitle(
    BuildContext context, {
    required Conversation? conversation,
  }) {
    if (BpmCardPayload.isOaAssistant(
      targetId: widget.args.targetId,
      title: widget.args.title,
    )) {
      return '官方服务号';
    }
    final typingText = _resolveTypingText(context, isGroupChat: false);
    if (typingText != null) {
      return typingText;
    }
    if (conversation == null) {
      return AppLocalizations.of(context).chatPresenceOffline;
    }
    if (conversation.online) {
      return _buildPresenceOnlineText(context, conversation.onlineDeviceTypes);
    }
    final lastActiveTime = conversation.lastActiveTime ?? 0;
    if (lastActiveTime > 0) {
      return _buildPresenceLastActiveText(context, lastActiveTime);
    }
    return AppLocalizations.of(context).chatPresenceOffline;
  }

  String? _resolveTypingText(
    BuildContext context, {
    required bool isGroupChat,
  }) {
    if (_typingEntries.isEmpty) {
      return null;
    }
    final strings = AppLocalizations.of(context);
    final now = DateTime.now();
    final active = _typingEntries.values
        .where((item) => now.difference(item.timestamp) < _typingTimeout)
        .toList(growable: false);
    if (active.isEmpty) {
      return null;
    }
    if (!isGroupChat) {
      return strings.chatTypingDirect;
    }
    if (active.length == 1) {
      return strings.chatTypingNamed(active.first.userName);
    }
    final names = active.take(3).map((item) => item.userName).toList();
    final joined = strings.localeName.toLowerCase().startsWith('zh')
        ? names.join('、')
        : names.join(', ');
    if (active.length > 3) {
      return strings.chatTypingNamedMany(joined);
    }
    return strings.chatTypingNamed(joined);
  }

  String _buildPresenceOnlineText(BuildContext context, List<int> deviceTypes) {
    final strings = AppLocalizations.of(context);
    final hasMobile = deviceTypes.contains(1);
    final hasWeb = deviceTypes.any((item) => item == 2 || item == 3);
    if (hasMobile && hasWeb) {
      return strings.chatPresenceMultiDeviceOnline;
    }
    if (hasMobile) {
      return strings.chatPresenceMobileOnline;
    }
    if (hasWeb) {
      return strings.chatPresenceWebOnline;
    }
    return strings.chatPresenceOnline;
  }

  String _buildPresenceLastActiveText(BuildContext context, int timestamp) {
    final strings = AppLocalizations.of(context);
    if (timestamp <= 0) {
      return strings.chatPresenceOffline;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final diff = now - timestamp;
    if (diff < 2 * 60 * 1000) {
      return strings.chatPresenceJustNowActive;
    }
    if (diff < 60 * 60 * 1000) {
      return strings.chatPresenceMinutesAgoActive(
        (diff / (60 * 1000)).floor().clamp(1, 59),
      );
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final time = '$hh:$mm';
    if (diff < 24 * 60 * 60 * 1000) {
      return strings.chatPresenceTodayActiveAt(time);
    }
    if (diff < 48 * 60 * 60 * 1000) {
      return strings.chatPresenceYesterdayActiveAt(time);
    }
    if (diff < 7 * 24 * 60 * 60 * 1000) {
      final weekdays = <String>[
        strings.chatPresenceSunday,
        strings.chatPresenceMonday,
        strings.chatPresenceTuesday,
        strings.chatPresenceWednesday,
        strings.chatPresenceThursday,
        strings.chatPresenceFriday,
        strings.chatPresenceSaturday,
      ];
      return strings.chatPresenceWeekdayActiveAt(
        weekdays[dt.weekday % 7],
        time,
      );
    }
    return strings.chatPresenceRecentlyActive;
  }

  bool _resolveCanMentionAll({
    required List<GroupMember> members,
    required String currentUserId,
  }) {
    for (final member in members) {
      if (member.userId == currentUserId) {
        return member.role == 1 || member.role == 2;
      }
    }
    return false;
  }

  void _openMentionUserProfile(String userId, String displayName) {
    final resolvedUserId = userId.trim();
    if (resolvedUserId.isEmpty || resolvedUserId == '0' || !mounted) {
      return;
    }
    context.pushNamed(
      RouteNames.contactsProfile,
      pathParameters: <String, String>{'userId': resolvedUserId},
      extra: <String, String>{'name': displayName.trim(), 'departmentName': ''},
    );
  }

  void _openGroupAnnouncement(
    BuildContext context, {
    required String? groupId,
    required String groupName,
  }) {
    if (groupId == null || groupId.trim().isEmpty) {
      return;
    }
    context.pushNamed(
      RouteNames.groupAnnouncement,
      extra: GroupSettingDetailArgs(groupId: groupId, groupName: groupName),
    );
  }

  AppBar _buildSelectionAppBar(AppLocalizations strings) {
    return AppBar(
      toolbarHeight: 44,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: Border(
        bottom: BorderSide(color: ThemeColors.divider(context), width: 0.5),
      ),
      leadingWidth: 80,
      leading: InkWell(
        onTap: _exitSelectionMode,
        child: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              strings.cancelAction,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: ThemeColors.textPrimary(context),
              ),
            ),
          ),
        ),
      ),
      titleSpacing: 0,
      centerTitle: true,
      title: Text(
        strings.chatSelectedCount(_selectedMessageIds.length),
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: ThemeColors.textPrimary(context),
        ),
      ),
    );
  }

  Future<void> _deleteSelectedMessages(BuildContext context) async {
    final strings = ref.read(appStringsProvider);
    final selectedMessages = _selectedMessages;
    if (selectedMessages.isEmpty) {
      _showAttachmentError(context, strings.chatChooseDeleteMessage);
      return;
    }
    final confirmed = await _showLegacyConfirmDialog(
      context,
      title: strings.chatMultiDeleteTitle,
      content: strings.chatMultiDeleteContent(selectedMessages.length),
    );
    if (confirmed != true) {
      return;
    }
    try {
      final serverMessageIds = selectedMessages
          .where(_hasValidServerMessageId)
          .map((m) => m.messageId.trim())
          .toSet()
          .toList(growable: false);
      if (serverMessageIds.isNotEmpty) {
        await ref
            .read(messageRepositoryProvider)
            .deleteMessagesBatch(messageIds: serverMessageIds);
      }
      final selectionKeys = selectedMessages
          .map(_messageSelectionKey)
          .where((key) => key.isNotEmpty)
          .toSet();
      final timelineController = ref.read(
        chatTimelineControllerProvider(widget.args.chatId).notifier,
      );
      timelineController.removeByAnyMessageIds(selectionKeys);
      _exitSelectionMode();
      if (!mounted) {
        return;
      }
      _showAttachmentSuccess(this.context, strings.chatDeleteSuccess);
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showAttachmentError(this.context, strings.chatDeleteFailed);
    }
  }

  Future<void> _favoriteSelectedMessages(BuildContext context) async {
    final strings = ref.read(appStringsProvider);
    final selectedMessages = _selectedMessages;
    if (selectedMessages.isEmpty) {
      _showAttachmentError(context, strings.chatChooseForwardMessage);
      return;
    }
    final favoritableIds = selectedMessages
        .where(
          (m) => _hasValidServerMessageId(m) && _canFavoriteMessageByType(m),
        )
        .map((m) => m.messageId.trim())
        .toSet()
        .toList(growable: false);
    if (favoritableIds.isEmpty) {
      _showAttachmentError(context, '当前选中消息暂不支持收藏');
      return;
    }
    try {
      await ref
          .read(messageRepositoryProvider)
          .addFavoritesBatch(messageIds: favoritableIds);
      _exitSelectionMode();
      if (!mounted) {
        return;
      }
      _showAttachmentSuccess(this.context, strings.chatFavoriteSuccess);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showAttachmentError(this.context, '收藏失败，请稍后重试');
    }
  }

  void _openMessagePreview(BuildContext context, Message message) {
    final strings = AppLocalizations.of(context);
    final suppressedId = _suppressNextOpenMessageId;
    if (suppressedId != null &&
        suppressedId.isNotEmpty &&
        suppressedId == _messageSelectionKey(message)) {
      _suppressNextOpenMessageId = null;
      return;
    }
    if (_isLinkMessage(message)) {
      unawaited(_openLinkMessage(message));
      return;
    }
    if (message.type == MessageType.voice &&
        message.status == MessageStatus.failed) {
      unawaited(_retryVoiceMessage(message));
      return;
    }
    if (message.type == MessageType.voice &&
        message.status == MessageStatus.sending) {
      return;
    }
    if (message.type == MessageType.voice) {
      final messageKey = message.clientMessageId ?? message.messageId;
      if (messageKey.isNotEmpty && _voiceCoordinator.isPlaying(messageKey)) {
        unawaited(_voiceCoordinator.pause(message));
      } else if (messageKey.isNotEmpty &&
          _voiceCoordinator.isPaused(messageKey)) {
        unawaited(_voiceCoordinator.resume(
          message,
          fileUnavailableMsg: strings.chatVoiceFileUnavailable,
          playUrlFailedMsg: strings.chatVoicePlayUrlFailed,
        ));
      } else {
        unawaited(_voiceCoordinator.play(
          message,
          fileUnavailableMsg: strings.chatVoiceFileUnavailable,
          playUrlFailedMsg: strings.chatVoicePlayUrlFailed,
        ));
      }
      return;
    }
    if (message.type == MessageType.callRecord) {
      _handleCallRecordMessageTap(context, message);
      return;
    }
    if (_isContactCardMessage(message)) {
      final userId = message.extra.contactUserId;
      if (userId == null || userId.isEmpty) {
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatContactMissing,
        );
        return;
      }
      context.pushNamed(
        RouteNames.contactsProfile,
        pathParameters: <String, String>{'userId': userId},
        extra: <String, String>{
          'name': message.extra.contactDisplayName ?? message.senderName,
          'departmentName': message.extra.contactDepartmentName ?? '',
        },
      );
      return;
    }
    if (message.type == MessageType.location) {
      _openLocationMessage(context, message);
      return;
    }
    if (message.type == MessageType.image) {
      unawaited(_openImageMessagePreview(context, message));
      return;
    }
    if (message.type == MessageType.custom) {
      if (_isContactCardMessage(message)) {
        final userId = message.extra.contactUserId;
        if (userId == null || userId.isEmpty) {
          _showAttachmentError(
            context,
            ref.read(appStringsProvider).chatContactMissing,
          );
          return;
        }
        context.pushNamed(
          RouteNames.contactsProfile,
          pathParameters: <String, String>{'userId': userId},
          extra: <String, String>{
            'name': message.extra.contactDisplayName ?? message.senderName,
            'departmentName': message.extra.contactDepartmentName ?? '',
          },
        );
        return;
      }
      if (message.extra.customType?.toUpperCase() == 'FORWARD_COMBINE') {
        final messageId = message.messageId.trim();
        if (messageId.isNotEmpty && messageId != '0') {
          context
              .pushNamed<String>(
                RouteNames.chatForwardCombineDetail,
                extra: ForwardCombineDetailRouteArgs(
                  messageId: messageId,
                  trace: <String>[messageId],
                  initialContent: message.content,
                  currentChatId: widget.args.chatId,
                ),
              )
              .then((targetMessageId) {
                if (targetMessageId != null &&
                    targetMessageId.trim().isNotEmpty &&
                    mounted) {
                  unawaited(_openQuotedMessage(targetMessageId.trim()));
                }
              });
          return;
        }
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatOpenFailed,
        );
      }
      return;
    }
    if (message.type == MessageType.sticker ||
        message.type == MessageType.emoji) {
      return;
    }
    if (message.type != MessageType.file &&
        message.type != MessageType.video &&
        message.type != MessageType.voice) {
      return;
    }
    final previewUrl = _resolvePreviewFileUrl(message);
    final fileId = message.extra.fileId?.trim() ?? '';
    if (fileId.isEmpty && previewUrl.isEmpty) {
      _showAttachmentError(
        context,
        ref.read(appStringsProvider).chatOpenFailed,
      );
      return;
    }
    if (message.type == MessageType.video) {
      context.pushNamed(
        RouteNames.chatVideoPlayer,
        extra: VideoPlayerRouteArgs(
          url: previewUrl,
          fileId: fileId,
          title: _previewFileNameFor(message),
        ),
      );
      return;
    }
    context.pushNamed(
      RouteNames.filePreview,
      extra: FilePreviewRouteArgs(
        fileId: fileId,
        fileName: _previewFileNameFor(message),
        mimeType: _previewMimeTypeFor(message),
        fileSize: message.extra.fileSize ?? 0,
        fileUrl: previewUrl.isEmpty ? null : previewUrl,
        messageId: message.messageId,
        chatId: message.chatId,
        sourceType: message.type.name,
      ),
    );
  }

  Future<void> _openImageMessagePreview(
    BuildContext context,
    Message message,
  ) async {
    final strings = ref.read(appStringsProvider);
    var url = _resolvePreviewFileUrl(message);
    final fileId = message.extra.fileId?.trim() ?? '';
    if (fileId.isNotEmpty) {
      try {
        final signed = await ref
            .read(fileRepositoryProvider)
            .getPresignedGetUrl(fileId: fileId);
        url = signed.toString();
      } catch (e) {
        debugPrint('[ChatPage] get presigned url failed: $e');
      }
    }
    if (url.trim().isEmpty) {
      if (context.mounted) {
        _showAttachmentError(context, strings.chatOpenFailed);
      }
      return;
    }
    if (!context.mounted) {
      return;
    }
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'image-preview',
      barrierColor: Colors.black,
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Material(
          color: Colors.black,
          child: GestureDetector(
            onTap: () => Navigator.of(dialogContext).pop(),
            child: Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: SelectableText(
                        url,
                        style: const TextStyle(color: Colors.white),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _loadRecallConfig() async {
    try {
      final seconds = await ref
          .read(messageRepositoryProvider)
          .getRecallWindowSeconds();
      if (!mounted || seconds <= 0) {
        return;
      }
      setState(() {
        _recallWindow = Duration(seconds: seconds);
      });
    } catch (_) {
      // Keep local default.
    }
  }

  Future<void> _showReadReceiptSheet(
    BuildContext context, {
    required String chatTitle,
    required Message message,
  }) {
    final messageId = _resolveReadReceiptTargetMessageId(message);
    if (messageId.isEmpty) {
      return Future<void>.value();
    }
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return ReadReceiptBottomSheet(
          messageId: messageId,
          chatTitle: chatTitle,
          messagePreview: _buildQuotePreview(message),
          isVoiceMessage: message.type == MessageType.voice,
          initialSummary: ref
              .read(readReceiptSummaryStoreProvider.notifier)
              .getSummary(messageId),
          repository: ref.read(messageRepositoryProvider),
          onSummaryLoaded: (summary) {
            ref.read(readReceiptSummaryStoreProvider.notifier).hydrate(summary);
          },
          onShowNotice: (text) => _showAttachmentError(context, text),
        );
      },
    );
  }

  String _resolveReadReceiptTargetMessageId(Message message) {
    final messageId = message.messageId.trim();
    if (_isServerMessageId(messageId)) {
      return messageId;
    }
    return '';
  }

  bool _isServerMessageId(String value) {
    final parsed = int.tryParse(value);
    return parsed != null && parsed > 0;
  }

  bool _isReadReceiptMessageConfirmed(Message message) {
    if (!message.isOutgoing) {
      return false;
    }
    if (message.status == MessageStatus.sending ||
        message.status == MessageStatus.failed) {
      return false;
    }
    return _resolveReadReceiptTargetMessageId(message).isNotEmpty;
  }

  String _buildReadReceiptEntryText(
    Message message,
    AppLocalizations strings,
    ReadReceiptSummaryStoreState readReceiptSummaryState,
  ) {
    final defaultLabel = switch (message.status) {
      MessageStatus.sending => strings.messageSending,
      MessageStatus.sent => strings.messageSent,
      MessageStatus.delivered => strings.messageDelivered,
      MessageStatus.read => strings.messageRead,
      MessageStatus.recalled => strings.chatPreviewRecalled,
      MessageStatus.failed => strings.messageFailed,
    };
    if (!_isReadReceiptMessageConfirmed(message)) {
      return defaultLabel;
    }
    final messageId = _resolveReadReceiptTargetMessageId(message);
    if (messageId.isEmpty) {
      return defaultLabel;
    }
    final summary = readReceiptSummaryState.entries[messageId]?.summary;
    if (summary != null) {
      final unread = summary.unreadCount;
      if (unread > 0) {
        return strings.chatReadReceiptUnread(unread);
      }
      return strings.chatReadReceiptReadLabel;
    }
    return defaultLabel;
  }

  String _previewFileNameFor(Message message) {
    final fileName = message.extra.fileName?.trim() ?? '';
    if (fileName.isNotEmpty) {
      return fileName;
    }
    final pathName = basenameFromUrlOrPath(_resolvePreviewFileUrl(message));
    if (pathName.isNotEmpty) {
      return pathName;
    }
    final content = message.content.trim();
    if (content.isNotEmpty && !content.startsWith('{')) {
      return content;
    }
    if (message.type == MessageType.voice) {
      final format = message.extra.fileType?.trim() ?? 'mp3';
      return 'voice.$format';
    }
    return switch (message.type) {
      MessageType.image => 'image',
      MessageType.video => 'video',
      MessageType.sticker || MessageType.emoji => 'sticker',
      _ => 'file',
    };
  }

  String _previewMimeTypeFor(Message message) {
    final mimeType = message.extra.fileType?.trim() ?? '';
    if (mimeType.isNotEmpty) {
      return mimeType;
    }
    final fileName = _previewFileNameFor(message).toLowerCase();
    if (message.type == MessageType.image ||
        message.type == MessageType.sticker ||
        message.type == MessageType.emoji ||
        fileName.endsWith('.png') ||
        fileName.endsWith('.jpg') ||
        fileName.endsWith('.jpeg') ||
        fileName.endsWith('.webp') ||
        fileName.endsWith('.gif')) {
      return 'image/*';
    }
    if (fileName.endsWith('.mp4') ||
        fileName.endsWith('.mov') ||
        fileName.endsWith('.m4v') ||
        fileName.endsWith('.avi') ||
        fileName.endsWith('.mkv') ||
        fileName.endsWith('.webm')) {
      return 'video/*';
    }
    if (message.type == MessageType.voice ||
        fileName.endsWith('.mp3') ||
        fileName.endsWith('.wav') ||
        fileName.endsWith('.aac') ||
        fileName.endsWith('.m4a') ||
        fileName.endsWith('.ogg')) {
      return 'audio/*';
    }
    return 'application/octet-stream';
  }

  Future<void> _handleMorePanelAction({
    required WidgetRef ref,
    required ChatMorePanelAction action,
    required ChatPageState pageState,
    required String chatTitle,
  }) async {
    // A call creates server-side state just like sending a message.  A
    // read-only/removed conversation must not expose a bypass through the
    // "more" panel; the backend remains authoritative as a second check.
    if (action != ChatMorePanelAction.favorite &&
        !_ensureConversationWritable(context)) {
      return;
    }
    if (action == ChatMorePanelAction.call) {
      final isGroupChat =
          widget.args.conversationType == ConversationType.group;
      final groupId = _resolveGroupId(isGroupChat);
      _showCallOptions(
        context,
        chatTitle: chatTitle,
        isGroupChat: isGroupChat,
        groupId: groupId,
      );
      return;
    }
    if (action == ChatMorePanelAction.favorite) {
      context.pushNamed(RouteNames.favorites);
      return;
    }

    final mediaController = ref.read(
      chatMediaControllerProvider(widget.args.chatId).notifier,
    );
    ChatMorePanelResult result;
    switch (action) {
      case ChatMorePanelAction.album:
        await mediaController.pickAndUploadImage(
          entryArgs: pageState.entryArgs,
          chatTitle: chatTitle,
        );
        result = const ChatMorePanelResult();
      case ChatMorePanelAction.camera:
        await mediaController.captureWithCustomCameraAndUpload(
          entryArgs: pageState.entryArgs,
          chatTitle: chatTitle,
          context: context,
        );
        result = const ChatMorePanelResult();
      case ChatMorePanelAction.file:
        await mediaController.pickAndUploadFile(
          entryArgs: pageState.entryArgs,
          chatTitle: chatTitle,
        );
        result = const ChatMorePanelResult();
      case ChatMorePanelAction.location:
        result = const ChatMorePanelResult(
          followUpAction: ChatMorePanelFollowUpAction.openLocationPicker,
        );
      case ChatMorePanelAction.contact:
        result = const ChatMorePanelResult(
          followUpAction: ChatMorePanelFollowUpAction.openContactPicker,
        );
      case ChatMorePanelAction.favorite:
      case ChatMorePanelAction.call:
        result = const ChatMorePanelResult();
    }

    final error = ref
        .read(chatMediaControllerProvider(widget.args.chatId))
        .error;
    if (error != null && mounted) {
      if (_handleGroupLifecycleRequestError(
        context,
        error,
        fallbackNotice: ref.read(appStringsProvider).chatGroupRemovedCannotSend,
      )) {
        return;
      }
      _showAttachmentError(context, error.message);
      return;
    }
    final noticeMessage = result.noticeMessage;
    if (noticeMessage != null && noticeMessage.isNotEmpty && mounted) {
      _showAttachmentError(context, noticeMessage);
    }
    if (!context.mounted) {
      return;
    }
    switch (result.followUpAction) {
      case ChatMorePanelFollowUpAction.openLocationPicker:
        await _showLocationPicker();
      case ChatMorePanelFollowUpAction.openContactPicker:
        await _showContactPicker();
      case null:
        break;
    }
  }

  void _showAttachmentError(BuildContext context, String message) {
    _showLegacyToast(context, message);
  }

  String _resolveCurrentUserDisplayName(String currentUserId) {
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final nickname = profile?.nickname.trim() ?? '';
    if (nickname.isNotEmpty) {
      return nickname;
    }
    return currentUserId.trim().isEmpty ? '' : currentUserId.trim();
  }

  void _showAttachmentSuccess(BuildContext context, String message) {
    _showLegacyToast(context, message, success: true);
  }

  void _showLegacyToast(
    BuildContext context,
    String message, {
    bool success = false,
  }) {
    showChatToast(context, message: message, success: success);
  }

  Future<bool?> _showLegacyConfirmDialog(
    BuildContext context, {
    required String title,
    required String content,
    String? confirmText,
    String? cancelText,
  }) {
    return showChatConfirmDialog(
      context,
      strings: ref.read(appStringsProvider),
      title: title,
      content: content,
      confirmText: confirmText,
      cancelText: cancelText,
    );
  }

  Future<void> _showCallOptions(
    BuildContext context, {
    required String chatTitle,
    required bool isGroupChat,
    String? groupId,
  }) async {
    final strings = ref.read(appStringsProvider);
    if (_isLaunchingCall || ref.read(liveKitCallActivityProvider).isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('您正在通话中'), duration: Duration(seconds: 2)),
      );
      return;
    }
    final callType = await CallTypeSelectionSheet.show(
      context,
      displayName: chatTitle,
      voiceLabel: strings.callVoice,
      videoLabel: strings.callVideo,
    );
    if (!mounted || !context.mounted || callType == null) return;
    _openCallPage(
      context,
      chatTitle: chatTitle,
      callType: callType,
      isGroupChat: isGroupChat,
      groupId: groupId,
    );
  }

  void _handleCallRecordMessageTap(BuildContext context, Message message) {
    final strings = ref.read(appStringsProvider);
    final conversations = ref.read(conversationListControllerProvider).conversations;
    final conversation = _resolveConversation(conversations);
    final isGroupChat =
        widget.args.conversationType == ConversationType.group ||
        (message.extra.isGroupCall ?? false);
    final convTitle = conversation?.title.trim() ?? '';
    final argTitle = widget.args.title?.trim() ?? '';
    final String chatTitle = convTitle.isNotEmpty
        ? convTitle
        : (argTitle.isNotEmpty ? argTitle : strings.chatTitle);
    final rawCallType =
        (message.extra.callType?.toString() ?? '').trim().toLowerCase();
    final callType =
        (rawCallType == 'video' || rawCallType == '2')
            ? CallType.video
            : CallType.audio;

    if (isGroupChat) {
      if (conversation != null) {
        if (conversation.isGroupLeft) {
          _showAttachmentError(context, strings.groupLeftCannotSend);
          return;
        }
        if (conversation.isGroupKicked) {
          _showAttachmentError(context, strings.groupKickedCannotSend);
          return;
        }
        if (conversation.isGroupDisbanded) {
          _showAttachmentError(context, strings.groupDisbandedCannotSend);
          return;
        }
      }
      final groupId = _resolveGroupId(true);
      if (groupId == null || groupId.isEmpty) {
        _showAttachmentError(context, '群聊信息不完整，暂无法发起通话');
        return;
      }
      final groupSettingsState = ref.read(
        groupSettingsControllerProvider(
          GroupContextArgs(groupId: groupId, groupName: chatTitle),
        ),
      );
      if (groupSettingsState.membershipBlocked) {
        _showAttachmentError(context, strings.chatGroupRemovedCannotSend);
        return;
      }
      _openCallPage(
        context,
        chatTitle: chatTitle,
        callType: callType,
        isGroupChat: true,
        groupId: groupId,
      );
      return;
    }

    final targetId = widget.args.targetId?.trim() ?? '';
    final currentUserId = ref.read(authSessionProvider).userId.trim();
    if (targetId.isEmpty || targetId == currentUserId) {
      _showAttachmentError(context, '联系人信息不完整，暂无法发起通话');
      return;
    }
    _openCallPage(
      context,
      chatTitle: chatTitle,
      callType: callType,
      isGroupChat: false,
    );
  }

  void _openCallPage(
    BuildContext context, {
    required String chatTitle,
    required CallType callType,
    required bool isGroupChat,
    String? groupId,
  }) {
    // 通话中拦截：检查是否有正在进行的通话
    // 参考微信逻辑：通话中不允许发起新的通话
    if (_isLaunchingCall || ref.read(liveKitCallActivityProvider).isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('您正在通话中'), duration: Duration(seconds: 2)),
      );
      return;
    }

    if (isGroupChat) {
      final normalizedGroupId = groupId?.trim() ?? '';
      if (normalizedGroupId.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('群聊信息不完整，暂无法发起通话')));
        return;
      }
      final currentUserId = ref.read(authSessionProvider).userId;
      unawaited(
        _openGroupCallFlow(
          context,
          chatTitle: chatTitle,
          callType: callType,
          groupId: normalizedGroupId,
          currentUserId: currentUserId,
        ),
      );
      return;
    }

    final calleeId = widget.args.targetId?.trim() ?? '';
    if (calleeId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('联系人信息不完整，暂无法发起通话')));
      return;
    }
    _isLaunchingCall = true;
    final args = CallLaunchArgs.outgoing(
      callSessionId: '',
      chatId: widget.args.chatId,
      callType: callType,
      title: chatTitle,
      conversationTitle: chatTitle,
      peerAvatarUrl: _resolveConversation(
        ref.read(conversationListControllerProvider).conversations,
      )?.targetAvatar,
      toUserId: calleeId,
    );
    context.pushNamed(RouteNames.call, extra: args).whenComplete(() {
      if (mounted) setState(() => _isLaunchingCall = false);
    });
  }

  Future<void> _openGroupCallFlow(
    BuildContext context, {
    required String chatTitle,
    required CallType callType,
    required String groupId,
    required String currentUserId,
  }) async {
    if (mounted) setState(() => _isLaunchingCall = true);
    var initialSelectedIds = const <String>[];
    try {
      while (mounted && context.mounted) {
        final selection = await context.pushNamed(
          RouteNames.groupCallMemberSelect,
          extra: GroupCallMemberSelectArgs(
            groupId: groupId,
            groupName: chatTitle,
            callType: callType,
            currentUserId: currentUserId,
            initialSelectedIds: initialSelectedIds,
          ),
        );
        if (!mounted || !context.mounted) return;
        if (selection is! List<String> || selection.isEmpty) return;
        final inviteeIds = selection
            .map((id) => id.trim())
            .where((id) => id.isNotEmpty && id != currentUserId)
            .toSet()
            .toList(growable: false);
        if (inviteeIds.isEmpty) return;

        final result = await context.pushNamed(
          RouteNames.call,
          extra: CallLaunchArgs.outgoing(
            callSessionId: '',
            chatId: widget.args.chatId,
            callType: callType,
            title: chatTitle,
            conversationTitle: chatTitle,
            callerId: currentUserId,
            isGroupCall: true,
            groupId: groupId,
            inviteeIds: inviteeIds,
          ),
        );
        if (!mounted || !context.mounted) return;
        if (result != CallPageResult.groupMemberBusy) return;

        initialSelectedIds = inviteeIds;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('所选成员正在通话中，请稍后重试')));
      }
    } finally {
      if (mounted) setState(() => _isLaunchingCall = false);
    }
  }

  Future<void> _showMessageActions(
    BuildContext context,
    Message message, {
    Offset? globalPosition,
    Rect? anchorRect,
  }) async {
    final actionController = ref.read(
      chatMessageActionControllerProvider(widget.args.chatId),
    );
    final strings = ref.read(appStringsProvider);
    if (message.type == MessageType.system) {
      return;
    }
    final availableActions = _resolveMessageActions(context, message);
    if (availableActions.isEmpty) {
      return;
    }

    unawaited(HapticFeedback.mediumImpact());
    final targetKey = _messageSelectionKey(message);
    if (mounted) {
      setState(() {
        _contextMenuMessageId = targetKey;
      });
    }

    Future<void> actionHandler(
      BuildContext sheetContext,
      ChatMessageAction action,
    ) async {
      final navigator = Navigator.of(sheetContext);
      navigator.pop();
      if (action == ChatMessageAction.forward) {
        await _openForwardTargetPage(context, [message]);
        return;
      }
      if (action == ChatMessageAction.quote) {
        if (!_ensureConversationWritable(context)) {
          return;
        }
        _startQuoteReply(message);
        return;
      }
      if (action == ChatMessageAction.multi) {
        _enterSelectionMode(message);
        return;
      }
      if (action == ChatMessageAction.recall) {
        await _confirmRecallMessage(context, message);
        return;
      }
      if (action == ChatMessageAction.delete) {
        await _confirmDeleteMessage(context, message);
        return;
      }
      if (action == ChatMessageAction.favoriteSticker) {
        await _favoriteStickerMessage(context, message);
        return;
      }
      final result = await actionController.handleAction(
        action: action,
        message: message,
        copiedNotice: strings.chatCopySuccess,
        favoritedNotice: strings.chatFavoriteSuccess,
        deletedNotice: strings.chatDeleteSuccess,
      );
      if (!mounted || !context.mounted) {
        return;
      }
      if (result.noticeMessage.isNotEmpty) {
        if (action == ChatMessageAction.favorite ||
            action == ChatMessageAction.copy) {
          _showAttachmentSuccess(context, result.noticeMessage);
        } else {
          _showAttachmentError(context, result.noticeMessage);
        }
      }
    }

    try {
      if (globalPosition == null && anchorRect == null) {
        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (sheetContext) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ChatMessageActionSheet(
                  actions: availableActions,
                  onSelectAction: (action) =>
                      actionHandler(sheetContext, action),
                ),
              ),
            );
          },
        );
        return;
      }
      await _showFloatingMessageActionMenu(
        context,
        actions: availableActions,
        globalPosition: globalPosition ?? anchorRect!.center,
        anchorRect: anchorRect,
        onSelectAction: actionHandler,
      );
    } finally {
      if (mounted && _contextMenuMessageId == targetKey) {
        setState(() {
          _contextMenuMessageId = null;
        });
      }
    }
  }

  Future<void> _showFloatingMessageActionMenu(
    BuildContext context, {
    required List<({ChatMessageAction action, Object icon, String label})>
    actions,
    required Offset globalPosition,
    Rect? anchorRect,
    required Future<void> Function(
      BuildContext menuContext,
      ChatMessageAction action,
    )
    onSelectAction,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    const itemWidth = ChatMessageActionSheet.compactItemWidth;
    const itemHeight = ChatMessageActionSheet.compactItemHeight;
    const hPadding = ChatMessageActionSheet.compactHorizontalPadding;
    const vPadding = ChatMessageActionSheet.compactVerticalPadding;
    const arrowHeight = 7.0;
    const anchorGap = 6.0;
    const edgePadding = 12.0;

    // 聊天区域左边界（在平板横屏/桌面三栏模式下避让左侧边栏与会话列表）
    final paneLeft = context.isExpanded
        ? (AppBreakpoints.sideRailWidth + AppBreakpoints.masterListWidthExpanded)
            .clamp(0.0, screenSize.width * 0.6)
        : 0.0;
    final minLeft = paneLeft + edgePadding;
    final maxAreaWidth = math.max(
      itemWidth * 2 + hPadding * 2,
      screenSize.width - minLeft - edgePadding,
    );

    // 微信风格均衡网格列数：<=5单行、6个3x2、7~8个4x2、9+按5列
    final maxAllowedColumns =
        ((maxAreaWidth - hPadding * 2) / itemWidth).floor().clamp(1, 5);
    final preferredColumns = actions.length <= 5
        ? actions.length
        : (actions.length == 6 ? 3 : (actions.length <= 8 ? 4 : 5));
    final columns = math.min(preferredColumns, maxAllowedColumns);
    final rowCount = (actions.length / columns).ceil();
    final runSpacing = rowCount > 1 ? 2.0 : 0.0;

    final menuWidth = columns * itemWidth + hPadding * 2;
    final bodyHeight =
        rowCount * itemHeight + vPadding * 2 + (rowCount - 1) * runSpacing;
    final totalHeightWithArrow = bodyHeight + arrowHeight;

    final headerTop = mediaQuery.padding.top + kToolbarHeight + 8;
    final footerBottom =
        screenSize.height - mediaQuery.padding.bottom - 76.0;

    // 锚点水平中心：优先用气泡自身中心（气泡极宽时向指尖靠拢，确保视觉对齐）
    final targetRect =
        anchorRect ?? Rect.fromCenter(center: globalPosition, width: 48, height: 36);
    final anchorX = targetRect.width > menuWidth * 1.15
        ? globalPosition.dx.clamp(targetRect.left + 20, targetRect.right - 20)
        : targetRect.center.dx;

    final maxLeft = math.max(minLeft, screenSize.width - menuWidth - edgePadding);
    final left = (anchorX - menuWidth / 2).clamp(minLeft, maxLeft);
    final arrowCenterX = anchorX - left;

    // 垂直定位：优先弹出在气泡正上方，上方空间不足则翻转到正下方，超长消息才居中悬浮
    late final ChatPopoverArrowDirection arrowDirection;
    late final double top;
    final spaceAbove = targetRect.top - headerTop;
    final spaceBelow = footerBottom - targetRect.bottom;

    if (spaceAbove >= totalHeightWithArrow + anchorGap) {
      arrowDirection = ChatPopoverArrowDirection.down;
      top = targetRect.top - totalHeightWithArrow - anchorGap;
    } else if (spaceBelow >= totalHeightWithArrow + anchorGap) {
      arrowDirection = ChatPopoverArrowDirection.up;
      top = targetRect.bottom + anchorGap;
    } else {
      arrowDirection = ChatPopoverArrowDirection.none;
      final centered = targetRect.center.dy - bodyHeight / 2;
      final maxTop = math.max(headerTop, footerBottom - bodyHeight);
      top = centered.clamp(headerTop, maxTop);
    }

    final normalizedAlignX = ((arrowCenterX / menuWidth) * 2 - 1).clamp(-0.9, 0.9);
    final scaleAlignment = switch (arrowDirection) {
      ChatPopoverArrowDirection.down => Alignment(normalizedAlignX, 1.0),
      ChatPopoverArrowDirection.up => Alignment(normalizedAlignX, -1.0),
      ChatPopoverArrowDirection.none => Alignment.center,
    };

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'message-actions',
      barrierColor: const Color(0x14000000),
      transitionDuration: const Duration(milliseconds: 160),
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.86, end: 1.0).animate(curved),
            alignment: scaleAlignment,
            child: child,
          ),
        );
      },
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(dialogContext).pop(),
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned(
                left: left,
                top: top,
                child: ChatPopoverMenuFrame(
                  arrowDirection: arrowDirection,
                  arrowCenterX: arrowCenterX,
                  arrowHeight: arrowHeight,
                  child: ChatMessageActionSheet(
                    actions: actions,
                    compact: true,
                    darkPopover: true,
                    crossAxisCount: columns,
                    onSelectAction: (action) =>
                        onSelectAction(dialogContext, action),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<({ChatMessageAction action, Object icon, String label})>
  _resolveMessageActions(BuildContext context, Message message) {
    final strings = AppLocalizations.of(context);
    final isVoiceRestricted = message.type == MessageType.voice;
    final isLocationRestricted = message.type == MessageType.location;
    final canFavoriteMessage =
        _hasValidServerMessageId(message) && _canFavoriteMessageByType(message);
    final canCollectSticker = _canAddMessageToSticker(message);
    final alreadyCollectedSticker =
        canCollectSticker && _isMessageAlreadyCollectedToSticker(message);
    final canRecall = _canRecallMessage(message);

    final actions = <({ChatMessageAction action, Object icon, String label})>[
      if (isVoiceRestricted) ...[
        (
          action: ChatMessageAction.quote,
          icon: AppIconKind.quote,
          label: strings.chatActionQuote,
        ),
        (
          action: ChatMessageAction.delete,
          icon: AppIconKind.delete,
          label: strings.chatActionDelete,
        ),
      ] else if (isLocationRestricted) ...[
        (
          action: ChatMessageAction.forward,
          icon: AppIconKind.redo,
          label: strings.chatForwardMenu,
        ),
        (
          action: ChatMessageAction.quote,
          icon: AppIconKind.quote,
          label: strings.chatActionQuote,
        ),
        (
          action: ChatMessageAction.delete,
          icon: AppIconKind.delete,
          label: strings.chatActionDelete,
        ),
      ] else ...[
        if (message.type == MessageType.text)
          (
            action: ChatMessageAction.copy,
            icon: AppIconKind.copy,
            label: strings.chatActionCopy,
          ),
        (
          action: ChatMessageAction.forward,
          icon: AppIconKind.redo,
          label: strings.chatForwardMenu,
        ),
        (
          action: ChatMessageAction.delete,
          icon: AppIconKind.delete,
          label: strings.chatActionDelete,
        ),
        if (canFavoriteMessage)
          (
            action: ChatMessageAction.favorite,
            icon: AppIconKind.starOutline,
            label: strings.chatActionFavorite,
          ),
        (
          action: ChatMessageAction.multi,
          icon: AppIconKind.checklist,
          label: strings.chatActionMultiSelect,
        ),
        if (canCollectSticker && !alreadyCollectedSticker)
          (
            action: ChatMessageAction.favoriteSticker,
            icon: AppIconKind.smile,
            label: strings.chatActionFavoriteSticker,
          ),
        (
          action: ChatMessageAction.quote,
          icon: AppIconKind.quote,
          label: strings.chatActionQuote,
        ),
      ],
    ];

    if (canRecall) {
      final deleteIndex = actions.indexWhere(
        (item) => item.action == ChatMessageAction.delete,
      );
      final recallItem = (
        action: ChatMessageAction.recall,
        icon: AppIconKind.undo,
        label: strings.chatActionRecall,
      );
      if (deleteIndex >= 0) {
        actions.insert(deleteIndex, recallItem);
      } else {
        actions.add(recallItem);
      }
    }
    return actions;
  }

  bool _hasValidServerMessageId(Message message) {
    final messageId = message.messageId.trim();
    return messageId.isNotEmpty && messageId != '0';
  }

  bool _canFavoriteMessageByType(Message message) {
    switch (message.type) {
      case MessageType.text:
      case MessageType.image:
      case MessageType.video:
      case MessageType.file:
        return true;
      case MessageType.custom:
        if (_isContactCardMessage(message)) {
          return false;
        }
        return _isLinkMessage(message);
      default:
        return false;
    }
  }

  bool _isContactCardMessage(Message message) {
    if (message.type == MessageType.contactCard) {
      return true;
    }
    return message.type == MessageType.custom &&
        (message.extra.customType?.trim().toUpperCase() ?? '') ==
            'CONTACT_CARD';
  }

  bool _isLinkMessage(Message message) => ChatLinkHelper.isLinkMessage(message);

  String _resolveLinkUrlFromMessage(Message message) =>
      ChatLinkHelper.resolveLinkUrlFromMessage(message);

  String _resolvePreviewFileUrl(Message message) {
    switch (message.type) {
      case MessageType.image:
      case MessageType.sticker:
      case MessageType.emoji:
      case MessageType.video:
        return extractMediaUrlFromRawContent(message.content);
      case MessageType.file:
        return extractMediaUrlFromRawContent(
          message.content,
          fallbackMixedContent: true,
        );
      default:
        return message.extra.fileUrl?.trim() ?? '';
    }
  }

  Future<void> _openLinkMessage(Message message) async {
    final strings = ref.read(appStringsProvider);
    final raw = _resolveLinkUrlFromMessage(message).trim();
    if (raw.isEmpty) {
      if (mounted) {
        _showAttachmentError(context, strings.chatOpenFailed);
      }
      return;
    }
    final normalized = raw.startsWith('www.') ? 'https://$raw' : raw;
    final uri = Uri.tryParse(normalized);
    if (uri == null) {
      if (mounted) {
        _showAttachmentError(context, strings.chatOpenFailed);
      }
      return;
    }
    if (!mounted) {
      return;
    }
    context.pushNamed(
      RouteNames.browser,
      extra: BrowserPageArgs(
        url: uri.toString(),
        title: strings.chatMessageDetailTitle,
        source: 'message',
      ),
    );
  }

  void _handleTextLinkTap(String url) {
    if (!mounted) {
      return;
    }
    final strings = ref.read(appStringsProvider);
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _showAttachmentError(context, strings.chatOpenFailed);
      return;
    }
    context.pushNamed(
      RouteNames.browser,
      extra: BrowserPageArgs(
        url: uri.toString(),
        title: strings.chatMessageDetailTitle,
        source: 'message',
      ),
    );
  }

  bool _canAddMessageToSticker(Message message) {
    if (message.type == MessageType.sticker) {
      return _hasValidServerMessageId(message) ||
          (message.extra.fileId?.trim().isNotEmpty ?? false) ||
          _extractCandidateStickerUrl(message).isNotEmpty;
    }
    if (message.type == MessageType.emoji) {
      final hasFileId = message.extra.fileId?.trim().isNotEmpty ?? false;
      final mediaUrl = _extractCandidateStickerUrl(message);
      return hasFileId || mediaUrl.isNotEmpty;
    }
    if (message.type != MessageType.image) {
      return false;
    }
    if (!_hasValidServerMessageId(message)) {
      return false;
    }
    return (message.extra.fileId?.trim().isNotEmpty ?? false) ||
        _extractCandidateStickerUrl(message).isNotEmpty;
  }

  String _extractCandidateStickerUrl(Message message) {
    final fileUrl = message.extra.fileUrl?.trim() ?? '';
    if (fileUrl.isNotEmpty) {
      return fileUrl;
    }
    final thumbUrl = message.extra.thumbnailUrl?.trim() ?? '';
    if (thumbUrl.isNotEmpty) {
      return thumbUrl;
    }
    return extractMediaUrlFromRawContent(message.content);
  }

  bool _isMessageAlreadyCollectedToSticker(Message message) {
    final candidate = _resolveStickerCollectCandidate(message);
    if (candidate == null) {
      return false;
    }
    return _cachedFavoriteStickers.any((item) {
      if (candidate.stickerId.isNotEmpty &&
          item.stickerId == candidate.stickerId) {
        return true;
      }
      final itemFileId = item.fileId?.trim() ?? '';
      if (candidate.fileId.isNotEmpty && itemFileId == candidate.fileId) {
        return true;
      }
      final itemMd5 = item.md5?.trim() ?? '';
      if (candidate.md5.isNotEmpty && itemMd5 == candidate.md5) {
        return true;
      }
      return candidate.url.isNotEmpty && item.url.trim() == candidate.url;
    });
  }

  ({String stickerId, String fileId, String md5, String url})?
  _resolveStickerCollectCandidate(Message message) {
    switch (message.type) {
      case MessageType.sticker:
      case MessageType.emoji:
        return (
          stickerId: '',
          fileId: message.extra.fileId?.trim() ?? '',
          md5: message.extra.md5?.trim() ?? '',
          url: extractMediaUrlFromRawContent(message.content),
        );
      case MessageType.image:
        return (
          stickerId: '',
          fileId: message.extra.fileId?.trim() ?? '',
          md5: message.extra.md5?.trim() ?? '',
          url: extractMediaUrlFromRawContent(message.content),
        );
      default:
        return null;
    }
  }

  bool _canRecallMessage(Message message) {
    if (!message.isOutgoing || !_hasValidServerMessageId(message)) {
      return false;
    }
    if (message.type == MessageType.system) {
      return false;
    }
    return DateTime.now().difference(message.sentAt) <= _recallWindow;
  }

  Future<void> _favoriteStickerMessage(
    BuildContext context,
    Message message,
  ) async {
    final strings = ref.read(appStringsProvider);
    if (!_canAddMessageToSticker(message)) {
      _showAttachmentError(context, strings.chatStickerCannotAdd);
      return;
    }
    if (_isMessageAlreadyCollectedToSticker(message)) {
      _showAttachmentError(context, strings.chatStickerExists);
      return;
    }
    final repository = ref.read(stickerRepositoryProvider);
    try {
      if (_cachedFavoriteStickers.length >= _maxStickerCount) {
        _showAttachmentError(
          context,
          strings.chatMaxStickerReached(_maxStickerCount),
        );
        return;
      }
      if (message.type != MessageType.emoji &&
          !_hasValidServerMessageId(message)) {
        _showAttachmentError(context, strings.chatStickerCannotAdd);
        return;
      }
      final StickerItem sticker;
      if (_hasValidServerMessageId(message)) {
        // 服务端已落库的消息（包含 sticker / image / emoji 图片表情）统一走 collectSticker，避免对远程 URL 误调本地文件上传
        sticker = await repository.collectSticker(messageId: message.messageId);
      } else if (message.type == MessageType.emoji) {
        var fileId = message.extra.fileId?.trim() ?? '';
        var url = _extractCandidateStickerUrl(message);
        final isRemoteHttp =
            url.startsWith('http://') || url.startsWith('https://');
        if (fileId.isEmpty && url.isNotEmpty && !isRemoteHttp) {
          final session = ref.read(authSessionProvider);
          final uploadBytes =
              (kIsWeb && (url.startsWith('blob:') || url.startsWith('data:')))
              ? await loadLocalUriBytes(url)
              : null;
          final upload = await ref
              .read(fileRepositoryProvider)
              .uploadAndCreateFile(
                taskId: DateTime.now().microsecondsSinceEpoch.toString(),
                purpose: UploadPurpose.stickerOriginal,
                scope: UploadScope.sticker(userId: session.userId),
                localUri: url,
                displayName: message.extra.fileName?.trim().isNotEmpty == true
                    ? message.extra.fileName!.trim()
                    : 'emoji',
                mimeType: _guessStickerMimeType(
                  rawPath: url,
                  fallback: message.extra.mimeType?.trim() ?? '',
                ),
                bytes: uploadBytes,
              );
          fileId = upload.file.fileId;
          url = upload.file.url;
        }
        if (url.isEmpty || (fileId.isEmpty && !isRemoteHttp)) {
          if (!mounted) {
            return;
          }
          _showAttachmentError(this.context, strings.chatStickerCannotAdd);
          return;
        }
        sticker = await repository.uploadSticker(
          fileId: fileId.isEmpty ? '0' : fileId,
          url: url,
          name: message.extra.fileName?.trim().isNotEmpty == true
              ? message.extra.fileName!.trim()
              : 'emoji',
          md5: message.extra.md5?.trim() ?? '',
          mimeType: message.extra.mimeType?.trim() ?? '',
        );
      } else {
        sticker = await repository.collectSticker(messageId: message.messageId);
      }
      _mergeFavoriteSticker(sticker);
      if (!mounted) {
        return;
      }
      _showAttachmentSuccess(
        this.context,
        sticker.duplicated
            ? strings.chatStickerExists
            : strings.chatStickerAdded,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showAttachmentError(this.context, error.toString());
    }
  }

  Future<bool> _sendStickerPayload(StickerPayload payload) async {
    if (!_ensureConversationWritable(context)) {
      return false;
    }
    final sent = await ref
        .read(chatControllerProvider(widget.args.chatId).notifier)
        .sendSticker(payload);
    if (!sent && mounted) {
      final strings = AppLocalizations.of(context);
      final error = ref.read(chatControllerProvider(widget.args.chatId)).error;
      if (_handleGroupLifecycleRequestError(
        context,
        error,
        fallbackNotice: strings.chatGroupRemovedCannotSend,
      )) {
        return false;
      }
      final errorMessage = error?.message.trim() ?? '';
      _showAttachmentError(
        context,
        errorMessage.isNotEmpty ? errorMessage : strings.messageFailed,
      );
    }
    return sent;
  }

  Future<void> _handleImeContentInserted(
    KeyboardInsertedContent content,
  ) async {
    if (!_ensureConversationWritable(context)) {
      return;
    }
    try {
      final rawUri = content.uri.trim();
      var bytes = content.hasData &&
              content.data != null &&
              content.data!.isNotEmpty
          ? content.data
          : null;
      if (bytes == null && rawUri.isNotEmpty) {
        try {
          bytes = await loadLocalUriBytes(rawUri);
        } catch (_) {
          // 某些平台 content:// URI 无法直接按本地路径读取时交由 FileRepository 处理
        }
      }
      if (bytes == null && rawUri.isEmpty) {
        return;
      }
      final mimeType = _guessStickerMimeType(
        rawPath: rawUri,
        fallback: content.mimeType,
      );
      final ext = switch (mimeType.toLowerCase()) {
        'image/gif' => 'gif',
        'image/webp' => 'webp',
        'image/jpeg' || 'image/jpg' => 'jpg',
        _ => 'png',
      };
      final upload = await ref
          .read(fileRepositoryProvider)
          .uploadAndCreateFile(
            taskId: DateTime.now().microsecondsSinceEpoch.toString(),
            purpose: UploadPurpose.stickerOriginal,
            scope: _resolveUploadScope(),
            localUri: rawUri,
            displayName:
                'ime_sticker_${DateTime.now().millisecondsSinceEpoch}.$ext',
            mimeType: mimeType,
            bytes: bytes,
          );
      if (!mounted) {
        return;
      }
      await _sendStickerPayload(
        StickerPayload(
          stickerId: 'ime_${upload.file.fileId}',
          fileId: upload.file.fileId,
          url: upload.file.url,
          mimeType: mimeType,
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showAttachmentError(context, error.toString());
    }
  }

  String _guessStickerMimeType({
    required String rawPath,
    required String fallback,
  }) {
    final normalizedFallback = fallback.trim();
    if (normalizedFallback.isNotEmpty) {
      return normalizedFallback;
    }
    final lowerPath = rawPath.toLowerCase();
    if (lowerPath.endsWith('.gif')) {
      return 'image/gif';
    }
    if (lowerPath.endsWith('.webp')) {
      return 'image/webp';
    }
    if (lowerPath.endsWith('.jpg') || lowerPath.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    return 'image/png';
  }

  Future<void> _warmupStickerCatalog() async {
    try {
      final catalog = await ref
          .read(stickerRepositoryProvider)
          .getStickerCatalog();
      if (!mounted) {
        return;
      }
      setState(() {
        _cachedFavoriteStickers = catalog.favorites;
      });
    } catch (_) {
      // ignore background warmup failure
    }
  }

  void _mergeFavoriteSticker(StickerItem sticker) {
    final next = <StickerItem>[..._cachedFavoriteStickers];
    final index = next.indexWhere(
      (item) => item.stickerId == sticker.stickerId,
    );
    if (index >= 0) {
      next[index] = sticker;
    } else {
      next.insert(0, sticker);
    }
    _cachedFavoriteStickers = next;
  }

  Future<void> _recallMessage(BuildContext context, Message message) async {
    final strings = ref.read(appStringsProvider);
    try {
      await ref
          .read(messageRepositoryProvider)
          .recallMessage(messageId: message.messageId);
      final recalled = _buildOptimisticRecalledMessage(message, strings);
      await _persistReeditHintForMessage(recalled);
      ref
          .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
          .applyRecalledMessage(recalled);
      final pageState = ref.read(chatControllerProvider(widget.args.chatId));
      ref
          .read(conversationListControllerProvider.notifier)
          .upsertLocalMessage(
            chatId: widget.args.chatId,
            title: pageState.chatTitle ?? pageState.entryArgs.title ?? '',
            conversationType: pageState.entryArgs.conversationType,
            targetId: pageState.entryArgs.targetId,
            messageId: recalled.messageId,
            messageSequence: recalled.sequence,
            preview:
                createConversationPreviewFormatter(
                  ref.read(appLocaleProvider),
                ).call(
                  type: recalled.type,
                  content: recalled.content,
                  customType: recalled.extra.customType,
                  fileName: recalled.extra.fileName,
                  systemEventKey: recalled.extra.systemEventKey,
                  systemEventParams: recalled.extra.systemEventParams,
                  conversationType: pageState.entryArgs.conversationType,
                  isSelf: recalled.isOutgoing,
                  senderName: recalled.senderName,
                ),
            messageType: recalled.type,
            senderName: recalled.senderName,
            isSelf: recalled.isOutgoing,
            customType: recalled.extra.customType,
            fileName: recalled.extra.fileName,
            systemEventKey: recalled.extra.systemEventKey,
            messageStatus: recalled.status,
            updatedAt: recalled.sentAt,
            resetUnread: true,
          );
      if (!mounted) {
        return;
      }
      _showAttachmentSuccess(this.context, strings.chatRecallSuccess);
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showAttachmentError(this.context, strings.chatRecallFailed);
    }
  }

  Future<void> _confirmRecallMessage(
    BuildContext context,
    Message message,
  ) async {
    final strings = ref.read(appStringsProvider);
    final confirmed = await _showLegacyConfirmDialog(
      context,
      title: strings.chatRecallConfirmTitle,
      content: strings.chatRecallConfirmContent,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await _recallMessage(this.context, message);
  }

  Future<void> _confirmDeleteMessage(
    BuildContext context,
    Message message,
  ) async {
    final strings = ref.read(appStringsProvider);
    final confirmed = await _showLegacyConfirmDialog(
      context,
      title: strings.chatDeleteConfirmTitle,
      content: strings.chatDeleteConfirmContent,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      final result = await ref
          .read(chatMessageActionControllerProvider(widget.args.chatId))
          .handleAction(
            action: ChatMessageAction.delete,
            message: message,
            copiedNotice: strings.chatCopySuccess,
            favoritedNotice: strings.chatFavoriteSuccess,
            deletedNotice: strings.chatDeleteSuccess,
          );
      if (!mounted) {
        return;
      }
      if (result.noticeMessage.isNotEmpty) {
        _showAttachmentSuccess(this.context, result.noticeMessage);
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showAttachmentError(this.context, strings.chatDeleteFailed);
    }
  }

  Future<void> _rehydrateReeditHints() async {
    final session = ref.read(authSessionProvider);
    if (session.userId.isEmpty || session.tenantId.isEmpty) {
      return;
    }
    final timeline = ref.read(
      chatTimelineControllerProvider(widget.args.chatId),
    );
    if (timeline.messages.isEmpty) {
      return;
    }
    final hydrated = await ref
        .read(reeditHintLocalStoreProvider)
        .rehydrateMessages(
          tenantId: session.tenantId,
          userId: session.userId,
          chatId: widget.args.chatId,
          messages: timeline.messages,
        );
    var changed = false;
    for (var i = 0; i < hydrated.length; i++) {
      if (hydrated[i].extra.reeditContent !=
              timeline.messages[i].extra.reeditContent ||
          hydrated[i].extra.reeditDeadlineTs !=
              timeline.messages[i].extra.reeditDeadlineTs) {
        changed = true;
        break;
      }
    }
    if (!changed) {
      return;
    }
    await ref
        .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
        .replaceAllMessages(hydrated);
  }

  Future<void> _persistReeditHintForMessage(Message message) async {
    final content = message.extra.reeditContent?.trim() ?? '';
    if (content.isEmpty) {
      return;
    }
    final session = ref.read(authSessionProvider);
    if (session.userId.isEmpty || session.tenantId.isEmpty) {
      return;
    }
    final ids = <String>{
      message.messageId.trim(),
      if (message.clientMessageId != null) message.clientMessageId!.trim(),
    }..removeWhere((item) => item.isEmpty);
    for (final id in ids) {
      await ref
          .read(reeditHintLocalStoreProvider)
          .persist(
            tenantId: session.tenantId,
            userId: session.userId,
            chatId: widget.args.chatId,
            messageId: id,
            content: content,
            deadlineTs: message.extra.reeditDeadlineTs,
          );
    }
  }

  Message _buildOptimisticRecalledMessage(
    Message message,
    AppLocalizations strings,
  ) {
    final canReedit = _canExtractReeditContent(message);
    final senderName = message.senderName.trim();
    return message.copyWith(
      type: MessageType.system,
      status: MessageStatus.recalled,
      content: message.isOutgoing
          ? strings.chatRecallSelfTip
          : strings.chatRecallOtherTip(
              senderName.isEmpty ? strings.chatOtherUser : senderName,
            ),
      extra: message.extra.copyWith(
        reeditContent: canReedit ? message.content.trim() : null,
        reeditDeadlineTs: canReedit
            ? DateTime.now()
                  .add(const Duration(minutes: 5))
                  .millisecondsSinceEpoch
            : null,
      ),
    );
  }

  bool _canExtractReeditContent(Message message) {
    if (!message.isOutgoing || message.type != MessageType.text) {
      return false;
    }
    if (message.extra.quoteMessageId?.trim().isNotEmpty == true) {
      return false;
    }
    if (message.extra.forwardedFrom?.trim().isNotEmpty == true) {
      return false;
    }
    if (message.extra.customType?.toUpperCase() == 'FORWARD_COMBINE') {
      return false;
    }
    final content = message.content.trim();
    return content.isNotEmpty;
  }

  void _startQuoteReply(Message message) {
    final preview = _buildQuotePreview(message);
    setState(() {
      _isMorePanelVisible = false;
      _isEmojiPanelVisible = false;
      _isVoiceMode = false;
      _quoteInfo = QuoteInfo(
        messageId: message.messageId,
        senderName: _quoteSenderName(message),
        preview: preview,
      );
    });
    _composerFocusNode.requestFocus();
  }

  bool _ensureConversationWritable(BuildContext context) {
    final pageState = ref.read(chatControllerProvider(widget.args.chatId));
    if (pageState.isReadOnly) {
      _showAttachmentError(context, _resolveReadOnlyHint());
      return false;
    }
    final conversationState = ref.read(conversationListControllerProvider);
    final conversation = _resolveConversation(conversationState.conversations);
    final groupId = _resolveGroupId(
      widget.args.conversationType == ConversationType.group,
    );
    final groupSettingsState = groupId == null
        ? null
        : ref.read(
            groupSettingsControllerProvider(
              GroupContextArgs(
                groupId: groupId,
                groupName:
                    pageState.chatTitle ??
                    ref.read(appStringsProvider).chatTitle,
              ),
            ),
          );
    final groupRestrictionHint = _resolveGroupSendRestrictionHint(
      groupSettingsState: groupSettingsState,
      currentUserId: ref.read(authSessionProvider).userId,
      conversation: conversation,
    );
    if (groupRestrictionHint != null) {
      _showAttachmentError(context, groupRestrictionHint);
      return false;
    }
    return true;
  }

  String _resolveReadOnlyHint() {
    final strings = ref.read(appStringsProvider);
    final serviceState = ref
        .read(chatControllerProvider(widget.args.chatId))
        .entryArgs
        .serviceState
        ?.trim()
        .toLowerCase();
    return switch (serviceState) {
      'closed' || 'ended' || 'finished' => strings.chatReadOnlyClosed,
      _ => strings.chatReadOnly,
    };
  }

  String _formatMuteUntil(DateTime dateTime) {
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '${dateTime.year}-$month-$day $hour:$minute';
  }

  String _quoteSenderName(Message message) {
    final senderName = message.senderName.trim();
    if (senderName.isNotEmpty) {
      return senderName;
    }
    final senderId = message.senderId.trim();
    if (senderId.isNotEmpty) {
      return senderId;
    }
    final chatId = message.chatId.trim();
    if (chatId.isNotEmpty) {
      return chatId;
    }
    return '?';
  }

  String _buildQuotePreview(Message message) {
    return createMessagePreviewFormatter(ref.read(appLocaleProvider)).call(
      type: message.type,
      content: message.content,
      customType: message.extra.customType,
    );
  }

  void _clearQuoteReply() {
    if (_quoteInfo == null) {
      return;
    }
    setState(() {
      _quoteInfo = null;
    });
  }

  void _checkMemeSuggestions(String text) {
    _suggestedMemesTimer?.cancel();
    final query = text.trim();
    // 微信同款智能联想：输入 1~8 个字（且不含换行），短文本进行表情推荐
    if (query.isNotEmpty && query.length <= 8 && !query.contains('\n')) {
      _suggestedMemesTimer = Timer(const Duration(milliseconds: 300), () async {
        try {
          final results = await ref
              .read(stickerRepositoryProvider)
              .searchMemes(keyword: query, pageSize: 6);
          if (!mounted) return;
          final currentText = ref
              .read(chatComposerControllerProvider)
              .textController
              .text
              .trim();
          if (currentText == query) {
            setState(() {
              _suggestedMemes = results;
            });
          }
        } catch (_) {}
      });
    } else {
      if (_suggestedMemes.isNotEmpty) {
        setState(() {
          _suggestedMemes = const <MemeItem>[];
        });
      }
    }
  }

  Widget _buildMemeSuggestionBar(ChatComposerController composer) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ThemeColors.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ThemeColors.divider(context).withValues(alpha: 0.3),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _suggestedMemes.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final meme = _suggestedMemes[index];
                  return Tooltip(
                    message: '点击发送',
                    child: GestureDetector(
                      onTap: () async {
                        final memeToSend = meme;
                        setState(() {
                          _suggestedMemes = const <MemeItem>[];
                        });
                        composer.clear();
                        _updateComposerLineCount('');
                        await _sendStickerPayload(
                          StickerPayload(
                            stickerId: memeToSend.id.hashCode.abs().toString(),
                            fileId: '',
                            url: memeToSend.url,
                            thumbUrl: memeToSend.thumbUrl,
                            md5: '',
                            width: memeToSend.width,
                            height: memeToSend.height,
                            mimeType:
                                memeToSend.url.toLowerCase().endsWith('.gif')
                                    ? 'image/gif'
                                    : 'image/jpeg',
                          ),
                        );
                      },
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: ThemeColors.divider(context)
                                .withValues(alpha: 0.2),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          meme.thumbUrl.isNotEmpty ? meme.thumbUrl : meme.url,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.broken_image,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              setState(() {
                _suggestedMemes = const <MemeItem>[];
              });
            },
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: ThemeColors.surfaceDim(context),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close,
                size: 14,
                color: ThemeColors.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _scheduleHighlightClear() {
    final highlightedMessageId = _activeHighlightedMessageId;
    if (highlightedMessageId == null || highlightedMessageId.isEmpty) {
      return;
    }
    _timerManager.setOnce(
      'highlightClear',
      Timer(const Duration(seconds: 3), () {
        if (!mounted) {
          return;
        }
        setState(() {
          if (_activeHighlightedMessageId == highlightedMessageId) {
            _activeHighlightedMessageId = null;
          }
        });
      }),
    );
  }

  bool _handleGroupLifecycleRequestError(
    BuildContext context,
    Object? error, {
    required String fallbackNotice,
  }) {
    if (widget.args.conversationType != ConversationType.group) {
      return false;
    }
    final notice = _resolveGroupLifecycleErrorNotice(error, fallbackNotice);
    if (notice.isEmpty) {
      return false;
    }
    _redirectAfterRemovedFromGroup(context, notice);
    return true;
  }

  String _resolveGroupLifecycleErrorNotice(
    Object? error,
    String fallbackNotice,
  ) {
    final queue = <Object?>[error];
    final visited = <Object?>{};
    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      if (current == null || visited.contains(current)) {
        continue;
      }
      visited.add(current);
      if (current is AppError) {
        final fromCause = _resolveGroupLifecycleErrorNotice(
          current.cause,
          fallbackNotice,
        );
        if (fromCause.isNotEmpty) {
          return fromCause;
        }
        if (_looksLikeGroupLifecycleFailure(current.message, current.code)) {
          return current.message.trim().isNotEmpty
              ? current.message.trim()
              : fallbackNotice;
        }
        continue;
      }
      if (current is ApiException) {
        if (_looksLikeGroupLifecycleFailure(current.message, null)) {
          return current.message.trim().isNotEmpty
              ? current.message.trim()
              : fallbackNotice;
        }
        queue.add(current.details);
        continue;
      }
      final text = current.toString().trim();
      if (_looksLikeGroupLifecycleFailure(text, null)) {
        return _extractLifecycleNoticeText(text, fallbackNotice);
      }
    }
    return '';
  }

  bool _looksLikeGroupLifecycleFailure(String text, String? code) {
    final normalizedCode = code?.trim().toUpperCase() ?? '';
    if (normalizedCode == 'NOT_GROUP_MEMBER' ||
        normalizedCode == 'GROUP_MEMBER_NOT_EXISTS' ||
        normalizedCode == 'GROUP_NOT_FOUND') {
      return true;
    }
    final normalizedText = text.trim();
    final upper = normalizedText.toUpperCase();
    return upper.contains('NOT_GROUP_MEMBER') ||
        upper.contains('GROUP_MEMBER_NOT_EXISTS') ||
        upper.contains('GROUP_NOT_FOUND') ||
        normalizedText.contains('移出群聊') ||
        normalizedText.contains('不在群聊') ||
        normalizedText.contains('群成员不存在');
  }

  String _extractLifecycleNoticeText(String text, String fallbackNotice) {
    final messageMatch = RegExp(r'message:\s*([^)]+)').firstMatch(text);
    final resolved = messageMatch?.group(1)?.trim() ?? text.trim();
    if (resolved.isEmpty) {
      return fallbackNotice;
    }
    final upper = resolved.toUpperCase();
    if (upper == 'NOT_GROUP_MEMBER' ||
        upper == 'GROUP_MEMBER_NOT_EXISTS' ||
        upper == 'GROUP_NOT_FOUND') {
      return fallbackNotice;
    }
    return resolved;
  }

  void _redirectAfterRemovedFromGroup(BuildContext context, String notice) {
    if (!mounted) {
      return;
    }
    _showAttachmentError(context, notice);
    final groupId = _resolveGroupId(
      widget.args.conversationType == ConversationType.group,
    );
    if (groupId != null && groupId.trim().isNotEmpty) {
      final args = GroupContextArgs(groupId: groupId, groupName: '');
      ref.invalidate(groupSettingsControllerProvider(args));
      ref.invalidate(groupMembersFutureProvider(groupId));
    }
    final router = GoRouter.of(context);
    Future<void>.delayed(const Duration(milliseconds: 180), () {
      if (!mounted) {
        return;
      }
      router.goNamed(RouteNames.conversations);
    });
  }

  void _handleReeditAfterRecall(Message message) {
    if (!_canReeditAfterRecall(message)) {
      _showAttachmentError(
        context,
        ref.read(appStringsProvider).chatReeditExpired,
      );
      return;
    }
    final content = message.extra.reeditContent?.trim() ?? '';
    if (content.isEmpty) {
      _showAttachmentError(
        context,
        ref.read(appStringsProvider).chatReeditUnsupported,
      );
      return;
    }
    final composer = ref.read(chatComposerControllerProvider);
    composer.textController.value = TextEditingValue(
      text: content,
      selection: TextSelection.collapsed(offset: content.length),
    );
    _updateComposerLineCount(content);
    setState(() {
      _quoteInfo = null;
      _isMorePanelVisible = false;
      _isEmojiPanelVisible = false;
      _isMentionPanelVisible = false;
      _isVoiceMode = false;
      _isSelectionMode = false;
      _isFullExpanded = false;
    });
    _composerFocusNode.requestFocus();
  }

  bool _canReeditAfterRecall(Message message) {
    if (!message.isOutgoing || message.type != MessageType.system) {
      return false;
    }
    final deadline = message.extra.reeditDeadlineTs ?? 0;
    final content = message.extra.reeditContent?.trim() ?? '';
    if (deadline <= 0 || content.isEmpty) {
      return false;
    }
    if (message.extra.quoteMessageId?.trim().isNotEmpty == true) {
      return false;
    }
    if (message.extra.forwardedFrom?.trim().isNotEmpty == true) {
      return false;
    }
    if (message.extra.customType?.toUpperCase() == 'FORWARD_COMBINE') {
      return false;
    }
    return DateTime.now().millisecondsSinceEpoch <= deadline;
  }

  Future<void> _confirmSelectionForward(BuildContext context) async {
    final strings = ref.read(appStringsProvider);
    final selectedMessages = _selectedMessages;
    if (selectedMessages.isEmpty) {
      _showAttachmentError(context, strings.chatChooseForwardMessage);
      return;
    }
    if (selectedMessages.length > _maxForwardSelectionCount) {
      _showAttachmentError(
        context,
        strings.chatMaxSelectReached(_maxForwardSelectionCount),
      );
      return;
    }
    final forwardValidationError = _validateForwardMessages(
      messages: selectedMessages,
      strings: strings,
    );
    if (forwardValidationError != null) {
      _showAttachmentError(context, forwardValidationError);
      return;
    }
    if (!context.mounted) {
      return;
    }
    var initialForwardType = 1;
    if (selectedMessages.length > 1) {
      final chosenType = await _showForwardModeSheet(context, strings);
      if (chosenType == null || !context.mounted) {
        return;
      }
      initialForwardType = chosenType;
    }
    await _openForwardTargetPage(
      context,
      selectedMessages,
      initialForwardType: initialForwardType,
    );
  }

  Future<int?> _showForwardModeSheet(
    BuildContext context,
    AppLocalizations strings,
  ) {
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final surface = Theme.of(sheetContext).colorScheme.surface;
        return SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text(
                    strings.chatForwardTargetSingleForward,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(1),
                ),
                const Divider(height: 0.5),
                ListTile(
                  title: Text(
                    strings.chatForwardTargetCombineForward,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(2),
                ),
                Container(
                  height: 8,
                  color: const Color(0xFFF3F4F6),
                ),
                ListTile(
                  title: Text(
                    strings.cancelAction,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF6B7380),
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String? _validateForwardMessages({
    required List<Message> messages,
    required AppLocalizations strings,
  }) {
    return null;
  }

  Future<bool> _openForwardTargetPage(
    BuildContext context,
    List<Message> messages, {
    int initialForwardType = 1,
  }) async {
    final strings = ref.read(appStringsProvider);
    final forwardValidationError = _validateForwardMessages(
      messages: messages,
      strings: strings,
    );
    if (forwardValidationError != null) {
      _showAttachmentError(context, forwardValidationError);
      return false;
    }
    final messageIds = messages
        .map((item) => item.messageId.trim())
        .where((item) => item.isNotEmpty && item != '0')
        .toList(growable: false);
    if (messageIds.isEmpty) {
      _showAttachmentError(context, strings.chatChooseForwardMessage);
      return false;
    }
    if (messageIds.length > _maxForwardSelectionCount) {
      _showAttachmentError(
        context,
        strings.chatMaxSelectReached(_maxForwardSelectionCount),
      );
      return false;
    }
    if (!context.mounted) {
      return false;
    }
    final sent = await context.pushNamed<bool>(
      RouteNames.chatForwardTarget,
      extra: ForwardTargetRouteArgs(
        messageIds: messageIds,
        initialForwardType: initialForwardType == 2 ? 2 : 1,
      ),
    );
    if (sent == true && mounted && _isSelectionMode) {
      _exitSelectionMode();
    }
    return true;
  }

  List<Message> get _selectedMessages {
    final messages = ref
        .read(chatTimelineControllerProvider(widget.args.chatId))
        .messages;
    return messages
        .where(
          (message) =>
              _selectedMessageIds.contains(_messageSelectionKey(message)),
        )
        .toList();
  }

  String _messageSelectionKey(Message message) {
    final messageId = message.messageId.trim();
    if (messageId.isNotEmpty) {
      return messageId;
    }
    return message.clientMessageId?.trim() ?? '';
  }

  void _enterSelectionMode(Message message) {
    final selectionKey = _messageSelectionKey(message);
    if (selectionKey.isEmpty ||
        message.type == MessageType.system ||
        message.type == MessageType.voice ||
        message.type == MessageType.location) {
      return;
    }
    setState(() {
      _isSelectionMode = true;
      _isMorePanelVisible = false;
      _isEmojiPanelVisible = false;
      _selectedMessageIds
        ..clear()
        ..add(selectionKey);
    });
  }

  void _toggleSelection(Message message) {
    final selectionKey = _messageSelectionKey(message);
    final strings = ref.read(appStringsProvider);
    if (selectionKey.isEmpty ||
        message.type == MessageType.system ||
        message.type == MessageType.voice ||
        message.type == MessageType.location) {
      return;
    }
    final isSelecting = !_selectedMessageIds.contains(selectionKey);
    if (isSelecting &&
        _selectedMessageIds.length >= _maxForwardSelectionCount) {
      _showAttachmentError(
        context,
        strings.chatMaxSelectReached(_maxForwardSelectionCount),
      );
      return;
    }
    setState(() {
      _isSelectionMode = true;
      if (_selectedMessageIds.contains(selectionKey)) {
        _selectedMessageIds.remove(selectionKey);
      } else {
        _selectedMessageIds.add(selectionKey);
      }
      if (_selectedMessageIds.isEmpty) {
        _isSelectionMode = false;
      }
    });
  }

  void _exitSelectionMode() {
    if (!_isSelectionMode && _selectedMessageIds.isEmpty) {
      return;
    }
    setState(() {
      _isSelectionMode = false;
      _selectedMessageIds.clear();
    });
  }

  ({String? receiverId, String? groupId}) _resolveLegacySendTarget() {
    if (widget.args.conversationType == ConversationType.group) {
      final groupId = (widget.args.targetId ?? widget.args.chatId).trim();
      return (
        receiverId: null,
        groupId: groupId.isEmpty || groupId == '0' ? null : groupId,
      );
    }
    final receiverId = (widget.args.targetId ?? '').trim();
    return (
      receiverId: receiverId.isEmpty || receiverId == '0' ? null : receiverId,
      groupId: null,
    );
  }

  UploadScope _resolveUploadScope() {
    return switch (widget.args.conversationType) {
      ConversationType.group => UploadScope.groupChat(
        groupId: widget.args.targetId ?? widget.args.chatId,
        chatId: widget.args.chatId,
      ),
      _ => UploadScope.directChat(
        chatId: widget.args.chatId,
        targetUserId: widget.args.targetId ?? '',
      ),
    };
  }

  Future<void> _showContactPicker() async {
    final picked = await context.pushNamed<ContactCardSharePayload>(
      RouteNames.chatSelectContactCard,
      extra: const SelectContactCardRouteArgs(),
    );
    if (picked == null || !mounted) {
      return;
    }
    await _sendContactCard(context, picked);
  }

  Future<void> _showLocationPicker() async {
    final picked = await context.push<LocationSharePayload>(
      RoutePaths.chatSelectLocation,
      extra: const SelectLocationRouteArgs(),
    );
    if (picked == null || !mounted) {
      return;
    }
    await _sendLocation(context, picked);
  }

  Future<void> _sendContactCard(
    BuildContext context,
    ContactCardSharePayload payload,
  ) async {
    final strings = ref.read(appStringsProvider);
    if (!_ensureConversationWritable(context)) {
      return;
    }
    try {
      final sent = await ref
          .read(chatControllerProvider(widget.args.chatId).notifier)
          .sendContactCard(payload);
      if (!sent) {
        if (!context.mounted) {
          return;
        }
        final error = ref
            .read(chatControllerProvider(widget.args.chatId))
            .error;
        if (_handleGroupLifecycleRequestError(
          context,
          error,
          fallbackNotice: strings.chatGroupRemovedCannotSend,
        )) {
          return;
        }
        final errorMessage = error?.message.trim() ?? '';
        _showAttachmentError(
          context,
          errorMessage.isNotEmpty ? errorMessage : strings.messageFailed,
        );
        return;
      }
      if (!context.mounted) {
        return;
      }
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      if (_handleGroupLifecycleRequestError(
        context,
        error,
        fallbackNotice: strings.chatGroupRemovedCannotSend,
      )) {
        return;
      }
      if (!context.mounted) {
        return;
      }
      _showAttachmentError(context, error.toString());
    }
  }

  Future<void> _sendLocation(
    BuildContext context,
    LocationSharePayload payload,
  ) async {
    final strings = ref.read(appStringsProvider);
    if (!_ensureConversationWritable(context)) {
      return;
    }
    try {
      final sent = await ref
          .read(chatControllerProvider(widget.args.chatId).notifier)
          .sendLocation(payload);
      if (!sent) {
        if (!context.mounted) {
          return;
        }
        final error = ref
            .read(chatControllerProvider(widget.args.chatId))
            .error;
        if (_handleGroupLifecycleRequestError(
          context,
          error,
          fallbackNotice: strings.chatGroupRemovedCannotSend,
        )) {
          return;
        }
        final errorMessage = error?.message.trim() ?? '';
        _showAttachmentError(
          context,
          errorMessage.isNotEmpty ? errorMessage : strings.messageFailed,
        );
        return;
      }
      // 发送成功不显示提示（微信行为）
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      if (_handleGroupLifecycleRequestError(
        context,
        error,
        fallbackNotice: strings.chatGroupRemovedCannotSend,
      )) {
        return;
      }
      _showAttachmentError(context, error.toString());
    }
  }

  void _openLocationMessage(BuildContext context, Message message) {
    final strings = ref.read(appStringsProvider);
    final latitude = message.extra.locationLatitude;
    final longitude = message.extra.locationLongitude;
    if (latitude == null || longitude == null) {
      _showAttachmentError(context, strings.chatLocationMissing);
      return;
    }
    final locationName = message.extra.locationName?.trim() ?? '';
    final address = message.extra.locationAddress?.trim() ?? '';

    // 直接跳转到位置详情页
    context.pushNamed(
      RouteNames.chatLocationDetail,
      extra: LocationSharePayload(
        name: locationName.isNotEmpty
            ? locationName
            : strings.chatLocationDefaultTitle,
        address: address,
        latitude: latitude,
        longitude: longitude,
        provider: message.extra.locationProvider ?? 'unknown',
      ),
    );
  }

  void _insertEmojiIntoComposer(
    ChatComposerController composer,
    String emojiCode,
  ) {
    final controller = composer.textController;
    controller.insertToken(emojiCode);
    _updateComposerLineCount(controller.text);
  }

  void _deleteEmojiFromComposer(ChatComposerController composer) {
    final controller = composer.textController;
    controller.deletePreviousUnit();
    _updateComposerLineCount(controller.text);
  }
}

class _MentionRange {
  const _MentionRange({required this.startIndex, required this.endIndex});

  final int startIndex;
  final int endIndex;
}

class _TypingEntry {
  const _TypingEntry({
    required this.userId,
    required this.userName,
    required this.timestamp,
  });

  final String userId;
  final String userName;
  final DateTime timestamp;
}
