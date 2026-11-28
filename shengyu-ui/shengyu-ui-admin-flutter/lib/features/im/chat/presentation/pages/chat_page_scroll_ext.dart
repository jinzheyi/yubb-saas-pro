part of 'chat_page.dart';

extension _ChatPageScrollExt on _ChatPageState {
  void _handleInitialViewport() {
    final entryMode = widget.args.entryMode;
    final isAnchorEntry =
        entryMode == ChatEntryMode.anchor || entryMode == ChatEntryMode.restore;
    if (!isAnchorEntry) {
      _ensureInitialBottomVisibility();
      return;
    }
    final targetId = widget.args.highlightedMessageId?.trim().isNotEmpty == true
        ? widget.args.highlightedMessageId!.trim()
        : widget.args.anchorMessageId?.trim() ?? '';
    if (targetId.isEmpty) {
      _ensureInitialBottomVisibility();
      return;
    }
    Future<void>.delayed(const Duration(milliseconds: 300), () async {
      if (!mounted) {
        return;
      }
      final alreadyFound = await _tryScrollToMessageKey(targetId);
      if (alreadyFound) {
        _scheduleHighlightClear();
        return;
      }
      // 消息不在当前窗口，尝试以锚点重新加载窗口
      await _reloadWithAnchor(targetId);
      if (!mounted) return;
      final stillFound = await _tryScrollToMessageKey(targetId);
      if (stillFound) {
        _scheduleHighlightClear();
        return;
      }
      // 仍找不到，渐进式加载历史消息
      final loadedAndFound = await _loadUntilMessageFound(
        messageId: targetId,
        maxRounds: 15,
      );
      if (loadedAndFound && mounted) {
        // 定位成功，从此刻开始计时高亮
        _scheduleHighlightClear();
        return;
      }
      if (mounted) {
        // 最终降级：检查后端是否返回了锚点
        final currentViewport = ref
            .read(chatTimelineControllerProvider(widget.args.chatId))
            .viewportState;
        if (currentViewport?.anchorFound == false) {
          _showAttachmentError(
            context,
            ref.read(appStringsProvider).chatAnchorFallback,
          );
        }
        _ensureInitialBottomVisibility();
      }
    });
  }

  void _ensureInitialBottomVisibility() {
    const delays = <int>[0, 60, 180, 320, 520, 760];
    for (final delay in delays) {
      Future<void>.delayed(Duration(milliseconds: delay), () {
        if (!mounted) {
          return;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          _scrollTimelineToBottom(forceJump: delay == 0);
          _settleInitialBottomAlignment();
        });
      });
    }
  }

  void _settleInitialBottomAlignment() {
    if (!_initialBottomAlignmentPending ||
        !_timelineScrollController.hasClients) {
      return;
    }
    final position = _timelineScrollController.position;
    final distanceToBottom = position.maxScrollExtent - position.pixels;
    if (distanceToBottom <= 4) {
      _initialBottomAlignmentPending = false;
      _isTimelineAtBottom = true;
    }
  }

  Future<void> _openQuotedMessage(String quotedMessageId) async {
    final targetId = quotedMessageId.trim();
    if (targetId.isEmpty) {
      return;
    }
    var messages = ref
        .read(chatTimelineControllerProvider(widget.args.chatId))
        .messages;
    var matched = messages.any((item) => item.messageId == targetId);
    if (!matched) {
      final pageState = ref.read(chatControllerProvider(widget.args.chatId));
      await ref
          .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
          .reloadLatest(
            command: OpenChatCommand(
              chatId: widget.args.chatId,
              conversationType: pageState.entryArgs.conversationType,
              entryMode: ChatEntryMode.anchor,
              title: pageState.chatTitle ?? pageState.entryArgs.title,
              anchorMessageId: targetId,
            ),
          );
      await _rehydrateReeditHints();
      if (!mounted) {
        return;
      }
      messages = ref
          .read(chatTimelineControllerProvider(widget.args.chatId))
          .messages;
      matched = messages.any((item) => item.messageId == targetId);
    }
    if (!matched) {
      final viewportState = ref
          .read(chatTimelineControllerProvider(widget.args.chatId))
          .viewportState;
      if (viewportState?.anchorFound == false) {
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatAnchorFallback,
        );
        _scrollTimelineToBottom();
        return;
      }
      // 锚点已找到但消息不在当前窗口，渐进式加载
      final loadedAndFound = await _loadUntilMessageFound(
        messageId: targetId,
        maxRounds: 8,
      );
      if (!loadedAndFound) {
        if (!mounted) return;
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatQuoteMessageMissing,
        );
        return;
      }
    }
    _updateState(() {
      _activeHighlightedMessageId = targetId;
    });
    await _scrollToMessageKey(targetId);
    _scheduleHighlightClear();
  }

  /// 尝试在当前已渲染的消息中查找并滚动到目标消息
  /// 返回 true 表示找到并滚动，false 表示未找到
  Future<bool> _tryScrollToMessageKey(String messageId) async {
    final key = _resolveMessageItemKey(messageId);
    if (key?.currentContext != null) {
      await _doScrollToContext(key!.currentContext!);
      return true;
    }
    final messages = ref
        .read(chatTimelineControllerProvider(widget.args.chatId))
        .messages;
    final index = messages.indexWhere(
      (item) =>
          item.messageId == messageId || item.clientMessageId == messageId,
    );
    if (index < 0) {
      return false;
    }
    await _scrollToMessageByIndex(index);
    return true;
  }

  /// 以指定消息为锚点重新加载消息窗口
  Future<void> _reloadWithAnchor(String messageId) async {
    final pageState = ref.read(chatControllerProvider(widget.args.chatId));
    await ref
        .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
        .reloadLatest(
          command: OpenChatCommand(
            chatId: widget.args.chatId,
            conversationType: pageState.entryArgs.conversationType,
            entryMode: ChatEntryMode.anchor,
            title: pageState.chatTitle ?? pageState.entryArgs.title,
            anchorMessageId: messageId,
          ),
        );
    await _rehydrateReeditHints();
  }

  Future<void> _scrollToMessageKey(String messageId) async {
    final key = _resolveMessageItemKey(messageId);
    if (key?.currentContext != null) {
      await _doScrollToContext(key!.currentContext!);
      return;
    }
    final messages = ref
        .read(chatTimelineControllerProvider(widget.args.chatId))
        .messages;
    final index = messages.indexWhere(
      (item) =>
          item.messageId == messageId || item.clientMessageId == messageId,
    );
    if (index < 0) {
      return;
    }
    await _scrollToMessageByIndex(index);
  }

  Future<void> _doScrollToContext(BuildContext context) async {
    await Scrollable.ensureVisible(
      context,
      alignment: 0.4,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  /// 通过精确计算像素偏移量滚动到目标消息位置
  /// 使用两阶段策略：快速接近 → 精确测量 → 最终对齐
  Future<void> _scrollToMessageByIndex(int messageIndex) async {
    if (!_timelineScrollController.hasClients) return;
    final position = _timelineScrollController.position;
    // 第一阶段：使用保守估算快速接近目标位置
    const conservativeEstimate = 80.0;
    // +1 是因为 ListView 的第一个 item 是 _LoadOlderBar
    final roughOffset = 16 + 48 + (messageIndex + 1) * conservativeEstimate;
    final roughTarget = roughOffset.clamp(0.0, position.maxScrollExtent);
    await position.animateTo(
      roughTarget,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
    // 第二阶段：等待 ListView 渲染可视区域内的消息
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await WidgetsBinding.instance.endOfFrame;
    // 第三阶段：使用已渲染消息的 RenderBox 精确计算偏移量
    final preciseOffset = _calculateExactPixelOffset(messageIndex);
    if (preciseOffset != null) {
      final finalTarget = preciseOffset.clamp(0.0, position.maxScrollExtent);
      final delta = (finalTarget - position.pixels).abs();
      // 只有当精确计算的偏移量与当前位置有显著差异时才二次滚动
      if (delta > 10) {
        await position.animateTo(
          finalTarget,
          duration: Duration(milliseconds: delta < 200 ? 150 : 250),
          curve: Curves.easeOut,
        );
        await Future<void>.delayed(const Duration(milliseconds: 150));
        await WidgetsBinding.instance.endOfFrame;
      }
    }
    // 第四阶段：通过 GlobalKey 精确对齐目标消息
    await _fineTuneAfterRender(messageIndex);
  }

  /// 精确计算从列表顶部到目标消息的像素偏移量
  /// 通过累加已渲染消息的真实高度 + 未渲染消息的估算高度
  double? _calculateExactPixelOffset(int targetIndex) {
    final messages = ref
        .read(chatTimelineControllerProvider(widget.args.chatId))
        .messages;
    if (targetIndex < 0 || targetIndex >= messages.length) return null;
    // ListView padding top = 16
    double totalOffset = 16;
    // +1 是因为 ListView 的第一个 item 是 _LoadOlderBar
    // _LoadOlderBar 的高度估算
    const loadOlderBarHeight = 48.0;
    totalOffset += loadOlderBarHeight;
    // 遍历从 0 到 targetIndex-1 的所有消息，累加它们的高度
    for (var i = 0; i < targetIndex; i++) {
      final item = messages[i];
      final renderKey = _messageRenderKey(item, i);
      final globalKey = _messageItemKeys[renderKey];
      if (globalKey?.currentContext != null) {
        // 消息已渲染，使用 RenderBox 精确测量高度
        final renderObject = globalKey!.currentContext!.findRenderObject();
        if (renderObject is RenderBox && renderObject.hasSize) {
          totalOffset += renderObject.size.height;
        } else {
          totalOffset += 80; // 降级估算（含 padding 和可能的 time divider）
        }
      } else {
        // 消息未渲染（虚拟化），使用保守估算（含 padding 和可能的 time divider）
        totalOffset += 80;
      }
    }
    return totalOffset;
  }

  /// 滚动后尝试精确定位到目标消息
  Future<void> _fineTuneAfterRender(int messageIndex) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await WidgetsBinding.instance.endOfFrame;
    final key = _resolveMessageItemKeyByIndex(messageIndex);
    if (key?.currentContext != null) {
      await _doScrollToContext(key!.currentContext!);
    }
  }

  GlobalKey? _resolveMessageItemKeyByIndex(int messageIndex) {
    final messages = ref
        .read(chatTimelineControllerProvider(widget.args.chatId))
        .messages;
    if (messageIndex < 0 || messageIndex >= messages.length) return null;
    final item = messages[messageIndex];
    final renderKey = _messageRenderKey(item, messageIndex);
    return _messageItemKeys[renderKey];
  }

  /// 渐进式加载历史消息直到找到目标消息，然后滚动到目标位置
  /// 用于解决大量消息场景下搜索跳转无法定位的问题
  Future<bool> _loadUntilMessageFound({
    required String messageId,
    int maxRounds = 15,
    Duration interval = const Duration(milliseconds: 300),
  }) async {
    for (var round = 0; round < maxRounds; round++) {
      if (!mounted) return false;
      // 等待当前帧渲染完成，确保 _messageItemKeys 已更新
      await WidgetsBinding.instance.endOfFrame;
      // 先尝试通过已渲染的 key 找到
      final key = _resolveMessageItemKey(messageId);
      if (key?.currentContext != null) {
        await _doScrollToContext(key!.currentContext!);
        return true;
      }
      // 在消息数据列表中查找目标索引
      final messages = ref
          .read(chatTimelineControllerProvider(widget.args.chatId))
          .messages;
      final index = messages.indexWhere(
        (item) =>
            item.messageId == messageId || item.clientMessageId == messageId,
      );
      if (index >= 0) {
        // 消息已加载到列表中，使用精确滚动
        await _scrollToMessageByIndex(index);
        return true;
      }
      // 消息还未加载，检查是否还有更早的历史消息
      final viewport = ref
          .read(chatTimelineControllerProvider(widget.args.chatId))
          .viewportState;
      if (viewport?.hasMoreBefore != true) {
        return false;
      }
      try {
        await ref
            .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
            .loadOlder(chatId: widget.args.chatId);
      } catch (_) {
        return false;
      }
      if (round < maxRounds - 1) {
        await Future<void>.delayed(interval);
      }
    }
    return false;
  }

  GlobalKey? _resolveMessageItemKey(String messageId) {
    final messages = ref
        .read(chatTimelineControllerProvider(widget.args.chatId))
        .messages;
    for (var index = 0; index < messages.length; index++) {
      final item = messages[index];
      if (item.messageId == messageId || item.clientMessageId == messageId) {
        final renderKey = _messageRenderKey(item, index);
        final resolved = _messageItemKeys[renderKey];
        if (resolved != null) {
          return resolved;
        }
      }
    }
    return null;
  }

  String _messageRenderKey(Message message, int index) {
    final messageId = message.messageId.trim();
    final clientMessageId = message.clientMessageId?.trim() ?? '';
    final sequence = message.sequence?.trim() ?? '';
    // 优先使用稳定标识符（sequence > messageId > clientMessageId），
    // 避免加载历史消息后 key 失效导致滚动位置错乱。
    if (sequence.isNotEmpty) {
      return 'seq:$sequence';
    }
    if (messageId.isNotEmpty && clientMessageId.isNotEmpty) {
      return 'mid:$messageId|cid:$clientMessageId';
    }
    if (messageId.isNotEmpty) {
      return 'mid:$messageId';
    }
    if (clientMessageId.isNotEmpty) {
      return 'cid:$clientMessageId';
    }
    // 兜底：使用 content hash + sentAt 生成稳定 key，避免索引漂移
    final contentHash = message.content.hashCode;
    return 'hash:${contentHash}_${message.sentAt.microsecondsSinceEpoch}';
  }


  void _scrollTimelineToBottom({bool forceJump = false}) {
    if (!_timelineScrollController.hasClients) {
      return;
    }
    final position = _timelineScrollController.position;
    if ((position.maxScrollExtent - position.pixels).abs() <= 1) {
      _settleInitialBottomAlignment();
      return;
    }
    if (forceJump) {
      _timelineScrollController.jumpTo(position.maxScrollExtent);
      _settleInitialBottomAlignment();
      return;
    }
    _timelineScrollController
        .animateTo(
          position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        )
        .whenComplete(_settleInitialBottomAlignment);
  }

  void _scheduleBottomStick() {
    for (final delay in const <int>[0, 60, 180, 320]) {
      Future<void>.delayed(Duration(milliseconds: delay), () {
        if (!mounted) {
          return;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          _scrollTimelineToBottom(forceJump: delay == 0);
        });
      });
    }
  }

  void _handleTimelineScroll() {
    if (!_timelineScrollController.hasClients) {
      return;
    }
    final position = _timelineScrollController.position;
    final top = position.pixels;
    final distanceToBottom = position.maxScrollExtent - top;
    final nextAtBottom = distanceToBottom <= 72;
    if (nextAtBottom != _isTimelineAtBottom) {
      _isTimelineAtBottom = nextAtBottom;
    }
    final delta = top - _lastTimelineScrollTop;
    _lastTimelineScrollTop = top;
    if (top > 48 || delta > 0) {
      return;
    }
    final timelineState = ref.read(
      chatTimelineControllerProvider(widget.args.chatId),
    );
    if (timelineState.status == ChatTimelineStatus.loading ||
        timelineState.messages.isEmpty ||
        timelineState.viewportState?.hasMoreBefore == false) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastHistoryLoadTriggerAt < 500) {
      return;
    }
    final pageState = ref.read(chatControllerProvider(widget.args.chatId));
    _lastHistoryLoadTriggerAt = now;
    unawaited(
      ref
          .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
          .loadOlder(chatId: pageState.entryArgs.chatId),
    );
  }

}
