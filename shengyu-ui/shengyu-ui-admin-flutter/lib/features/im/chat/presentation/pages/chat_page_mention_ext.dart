part of 'chat_page.dart';

extension _ChatPageMentionExt on _ChatPageState {
  List<ChatMentionPanelItem> _filterMentionMembers({
    required List<GroupMember> members,
    required String keyword,
  }) {
    if (members.isEmpty) {
      return const <ChatMentionPanelItem>[];
    }
    final mentionItems = _buildMentionPanelItems(members);
    final trimmedKeyword = keyword.trim().toLowerCase();
    if (trimmedKeyword.isEmpty) {
      return mentionItems;
    }
    return mentionItems
        .where((item) {
          final displayName = item.displayName.trim().toLowerCase();
          final mentionName = item.mentionName.trim().toLowerCase();
          final userName = item.userName.trim().toLowerCase();
          return displayName.contains(trimmedKeyword) ||
              mentionName.contains(trimmedKeyword) ||
              userName.contains(trimmedKeyword);
        })
        .toList(growable: false);
  }

  List<ChatMentionPanelItem> _buildMentionPanelItems(
    List<GroupMember> members,
  ) {
    final nameCounter = <String, int>{};
    for (final member in members) {
      final displayName = _buildMentionDisplayName(member);
      if (displayName.isEmpty) {
        continue;
      }
      nameCounter.update(displayName, (value) => value + 1, ifAbsent: () => 1);
    }

    final items = <ChatMentionPanelItem>[];
    for (final member in members) {
      final displayName = _buildMentionDisplayName(member);
      final userId = member.userId.trim();
      if (displayName.isEmpty || userId.isEmpty) {
        continue;
      }
      items.add(
        ChatMentionPanelItem(
          userId: userId,
          displayName: displayName,
          mentionName: _buildMentionAlias(
            displayName: displayName,
            userName: member.userName.trim(),
            userId: userId,
            duplicateCount: nameCounter[displayName] ?? 1,
          ),
          userName: member.userName.trim(),
          avatarUrl: member.avatarUrl,
        ),
      );
    }
    return items;
  }

  static const int _composerExpandTriggerLine = 3;
  static const int _composerMaxLines = 9;
  static const double _composerMinHeight = 40;
  static const double _composerLineHeight = 24;
  static const double _composerVerticalPadding = 16;
  static const double _composerMaxHeight = 232;
  static const double _composerWrapUnitsPerLine = 13;

  bool _showExpandIcon(String text) {
    return !_isVoiceMode &&
        text.trim().isNotEmpty &&
        _composerLineCount >= _composerExpandTriggerLine;
  }

  double _composerHeight() {
    final normalizedLineCount = _composerLineCount.clamp(1, _composerMaxLines);
    final height =
        _composerVerticalPadding + normalizedLineCount * _composerLineHeight;
    if (height < _composerMinHeight) {
      return _composerMinHeight;
    }
    if (height > _composerMaxHeight) {
      return _composerMaxHeight;
    }
    return height;
  }

  void _updateComposerLineCount(String text) {
    final nextLineCount = _estimateComposerLineCount(text);
    if (nextLineCount == _composerLineCount) {
      return;
    }
    _updateState(() {
      _composerLineCount = nextLineCount;
    });
  }

  int _estimateComposerLineCount(String text) {
    final normalizedText = text.replaceAll('\r\n', '\n');
    if (normalizedText.isEmpty) {
      return 1;
    }
    final segments = normalizedText.split('\n');
    var lineCount = 0;
    for (final segment in segments) {
      final units = _measureComposerTextUnits(segment);
      final wrappedLines = units <= 0
          ? 1
          : (units / _composerWrapUnitsPerLine).ceil();
      lineCount += wrappedLines;
    }
    if (lineCount < 1) {
      return 1;
    }
    if (lineCount > _composerMaxLines) {
      return _composerMaxLines;
    }
    return lineCount;
  }

  double _measureComposerTextUnits(String text) {
    return EmojiComposerTextEditingController.measureVisualWidthUnits(text);
  }

  void _toggleFullExpand() {
    _updateState(() {
      _isFullExpanded = !_isFullExpanded;
      if (_isFullExpanded) {
        _isMorePanelVisible = false;
        _isEmojiPanelVisible = false;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _composerFocusNode.requestFocus();
    });
  }

  void _handleComposerChanged(
    String value, {
    required bool isGroupChat,
    required String? groupId,
    required bool isReadOnly,
  }) {
    _handleTypingComposerChanged(
      value,
      isGroupChat: isGroupChat,
      groupId: groupId,
      isReadOnly: isReadOnly,
    );
    if (!isGroupChat || _isVoiceMode || isReadOnly) {
      if (_isMentionPanelVisible) {
        _closeMentionPanel();
      }
      return;
    }
    final query = _resolveMentionTailQuery(value);
    if (query == null || groupId == null || groupId.trim().isEmpty) {
      if (_isMentionPanelVisible) {
        _closeMentionPanel();
      }
      return;
    }
    final nextKeyword = query.trim();
    if (!_isMentionPanelVisible) {
      _updateState(() {
        _isMorePanelVisible = false;
        _isEmojiPanelVisible = false;
        _isMentionPanelVisible = true;
        _mentionKeyword = nextKeyword;
      });
      _mentionSearchController
        ..text = nextKeyword
        ..selection = TextSelection.collapsed(offset: nextKeyword.length);
      return;
    }
    if (_mentionKeyword != nextKeyword ||
        _mentionSearchController.text != nextKeyword) {
      _updateState(() {
        _mentionKeyword = nextKeyword;
      });
      _mentionSearchController
        ..text = nextKeyword
        ..selection = TextSelection.collapsed(offset: nextKeyword.length);
    }
  }

  void _handleTypingComposerChanged(
    String value, {
    required bool isGroupChat,
    required String? groupId,
    required bool isReadOnly,
  }) {
    if (_isVoiceMode || isReadOnly) {
      _timerManager.cancel('typingSend');
      return;
    }
    if (value.trim().isEmpty) {
      _timerManager.cancel('typingSend');
      return;
    }
    final session = ref.read(authSessionProvider);
    final targetId = widget.args.targetId?.trim() ?? '';
    final resolvedGroupId = isGroupChat ? (groupId?.trim() ?? '') : '';
    final receiverId = isGroupChat ? '0' : targetId;
    if ((!isGroupChat && targetId.isEmpty) ||
        session.userId.trim().isEmpty ||
        session.tenantId.trim().isEmpty) {
      return;
    }
    final profile = ref.read(currentUserProfileProvider).valueOrNull;
    final senderName = profile?.nickname.trim().isNotEmpty == true
        ? profile!.nickname.trim()
        : '';
    _timerManager.cancel('typingSend');
    _timerManager.setOnce(
      'typingSend',
      Timer(_ChatPageState._typingDebounce, () {
        unawaited(
          ref
              .read(socketOutboundSenderProvider)
              .sendTypingIfConnected(
                senderId: session.userId,
                receiverId: receiverId,
                groupId: resolvedGroupId.isEmpty ? '0' : resolvedGroupId,
                tenantId: session.tenantId,
                senderName: senderName,
              ),
        );
      }),
    );
  }

  void _startTypingCleanupTimer() {
    _timerManager.cancel('typingCleanup');
    _timerManager.setPeriodic(
      'typingCleanup',
      Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _typingEntries.isEmpty) {
          return;
        }
        final now = DateTime.now();
        final expiredKeys = _typingEntries.entries
            .where(
              (entry) =>
                  now.difference(entry.value.timestamp) >=
                  _ChatPageState._typingTimeout,
            )
            .map((entry) => entry.key)
            .toList(growable: false);
        if (expiredKeys.isEmpty) {
          return;
        }
        _updateState(() {
          for (final key in expiredKeys) {
            _typingEntries.remove(key);
          }
        });
      }),
    );
  }

  String? _resolveMentionTailQuery(String text) {
    if (text.isEmpty) {
      return null;
    }
    var tailStart = text.length - 1;
    while (tailStart >= 0) {
      final char = text[tailStart];
      if (char == ' ' || char == '\n' || char == '\r' || char == '\t') {
        break;
      }
      tailStart--;
    }
    final token = text.substring(tailStart + 1);
    if (token.isEmpty || !token.startsWith('@')) {
      return null;
    }
    if (token.length == 1) {
      return '';
    }
    return token.substring(1);
  }

  void _closeMentionPanel() {
    if (!mounted) {
      return;
    }
    _updateState(() {
      _isMentionPanelVisible = false;
      _mentionKeyword = '';
    });
    _mentionSearchController.clear();
  }

  void _resetMentionState() {
    _mentionNameToUserId.clear();
    if (_isMentionPanelVisible) {
      _closeMentionPanel();
      return;
    }
    _mentionKeyword = '';
    _mentionSearchController.clear();
  }

  String _buildMentionDisplayName(GroupMember member) {
    final nickname = member.nickname.trim();
    if (nickname.isNotEmpty) {
      return nickname;
    }
    return member.userName.trim();
  }

  String _buildMentionAlias({
    required String displayName,
    required String userName,
    required String userId,
    required int duplicateCount,
  }) {
    if (displayName.isEmpty) {
      return userName.isNotEmpty ? userName : userId;
    }
    if (duplicateCount <= 1) {
      return displayName;
    }
    final suffix = userName.isNotEmpty ? userName : userId;
    if (suffix.isEmpty) {
      return displayName;
    }
    return '$displayName($suffix)';
  }

  void _applyMentionMemberSelection(ChatMentionPanelItem item) {
    final mentionName = item.mentionName.trim();
    final userId = item.userId.trim();
    if (mentionName.isEmpty || userId.isEmpty) {
      return;
    }
    _applyMentionSelection(mentionName: mentionName, userId: userId);
  }

  void _applyMentionSelection({
    required String mentionName,
    required String userId,
  }) {
    final composer = ref.read(chatComposerControllerProvider);
    final currentText = composer.textController.text;
    final query = _resolveMentionTailQuery(currentText);
    final nextText = query == null
        ? '$currentText@$mentionName '
        : '${currentText.substring(0, currentText.length - query.length - 1)}@$mentionName ';
    _mentionNameToUserId[mentionName] = userId;
    composer.textController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    _closeMentionPanel();
  }

  ({List<String> atUserIds, List<MentionSegment> mentions})
  _buildMentionPayload(String text) {
    final mentions = <MentionSegment>[];
    final atUserIds = <String>[];
    for (final range in _parseMentionRanges(text)) {
      final mentionName = text.substring(range.startIndex + 1, range.endIndex);
      final userId = _mentionNameToUserId[mentionName];
      if (userId == null || userId.isEmpty) {
        continue;
      }
      if (!atUserIds.contains(userId)) {
        atUserIds.add(userId);
      }
      mentions.add(
        MentionSegment(
          userId: userId,
          nickname: mentionName,
          startIndex: range.startIndex,
          endIndex: range.endIndex,
        ),
      );
    }
    return (atUserIds: atUserIds, mentions: mentions);
  }

  List<_MentionRange> _parseMentionRanges(String text) {
    final mentions = <_MentionRange>[];
    var index = 0;
    while (index < text.length) {
      if (text[index] != '@') {
        index++;
        continue;
      }
      final nextIndex = index + 1;
      if (nextIndex >= text.length) {
        index++;
        continue;
      }
      final nextChar = text[nextIndex];
      if (_isMentionBoundary(nextChar) || nextChar == '@') {
        index++;
        continue;
      }
      var endIndex = nextIndex;
      while (endIndex < text.length) {
        final currentChar = text[endIndex];
        if (_isMentionBoundary(currentChar) || currentChar == '@') {
          break;
        }
        endIndex++;
      }
      if (endIndex > nextIndex) {
        mentions.add(_MentionRange(startIndex: index, endIndex: endIndex));
        index = endIndex;
        continue;
      }
      index++;
    }
    return mentions;
  }

  bool _isMentionBoundary(String value) =>
      value == ' ' || value == '\t' || value == '\n' || value == '\r';

}
