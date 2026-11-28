part of 'chat_page.dart';

extension _ChatPageVoiceExt on _ChatPageState {
  Future<void> _startVoiceRecording(Offset globalPosition) async {
    if (_isRecording) {
      return;
    }
    if (!_ensureConversationWritable(context)) {
      return;
    }
    _isVoicePressActive = true;
    final session = ++_voicePressSession;
    final service = ref.read(audioRecordingServiceProvider);
    final hasPermission = await service.ensurePermission();
    if (!_isVoicePressCurrent(session)) {
      return;
    }
    if (!hasPermission) {
      _isVoicePressActive = false;
      if (mounted) {
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatRecordPermissionDenied,
        );
      }
      return;
    }
    await service.prepareProfile();
    final path = await _buildVoiceRecordingPath(service.fileExtension);
    try {
      await service.start(path: path);
      if (!_isVoicePressCurrent(session)) {
        await service.cancel();
        return;
      }
      _recordAmplitudeSubscription?.cancel();
      _recordAmplitudeSubscription = service
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen((amplitude) {
            if (!mounted) {
              return;
            }
            _recordingHudNotifier.value = _recordingHudNotifier.value.copyWith(
              amplitude: amplitude.current,
            );
          });
      _timerManager.cancel('recording');
      _timerManager.setPeriodic(
        'recording',
        Timer.periodic(const Duration(milliseconds: 100), (_) {
          final startAt = _recordStartAt;
          if (!mounted || startAt == null) {
            return;
          }
          final elapsed = DateTime.now().difference(startAt).inMilliseconds;
          if (elapsed >= _ChatPageState._maxVoiceDurationMs) {
            _finishVoiceRecording();
            return;
          }
          _recordingHudNotifier.value = _recordingHudNotifier.value.copyWith(
            elapsedMs: elapsed,
          );
        }),
      );
      _recordingHudNotifier.value = const ChatRecordingHudState();
      _updateState(() {
        _recordStartY = globalPosition.dy;
        _recordStartAt = DateTime.now();
        _isCancelReady = false;
        _isRecording = true;
      });
    } catch (error) {
      if (mounted) {
        _showAttachmentError(context, error.toString());
      }
    }
  }

  void _updateVoiceRecordingGesture(Offset globalPosition) {
    if (!_isRecording) {
      return;
    }
    final nextCancelReady =
        (_recordStartY - globalPosition.dy) >= _ChatPageState._voiceCancelThreshold;
    if (nextCancelReady == _isCancelReady || !mounted) {
      return;
    }
    _recordingHudNotifier.value = _recordingHudNotifier.value.copyWith(
      isCancelReady: nextCancelReady,
    );
    _updateState(() {
      _isCancelReady = nextCancelReady;
    });
  }

  Future<void> _finishVoiceRecording() async {
    _isVoicePressActive = false;
    if (!_isRecording) {
      return;
    }
    final service = ref.read(audioRecordingServiceProvider);
    final shouldCancel = _isCancelReady;
    _timerManager.cancel('recording');
    _recordAmplitudeSubscription?.cancel();
    _recordAmplitudeSubscription = null;
    final durationMs = _recordingHudNotifier.value.elapsedMs;
    _resetVoiceRecordingUi();
    if (shouldCancel) {
      return;
    }
    if (!mounted) {
      return;
    }
    if (durationMs < _ChatPageState._minVoiceDurationMs) {
      _showAttachmentError(
        context,
        ref.read(appStringsProvider).chatRecordTooShort,
      );
      return;
    }
    try {
      final path = await service.stop();
      if (!mounted) {
        return;
      }
      if (path == null || path.trim().isEmpty) {
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatRecordFileCreateFailed,
        );
        return;
      }
      if (durationMs >
          _ChatPageState._maxVoiceDurationMs + _ChatPageState._voiceDurationOverflowToleranceMs) {
        _showAttachmentError(context, _buildVoiceDurationInvalidHint());
        return;
      }
      final localPath = path.trim();
      final uploadBytes = await _resolveVoiceUploadBytes(localPath);
      if (!mounted) {
        return;
      }
      if (kIsWeb && (uploadBytes == null || uploadBytes.isEmpty)) {
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatRecordFileCreateFailed,
        );
        return;
      }
      final sourceSize = await _resolveVoiceSourceSize(
        localPath,
        uploadBytes: uploadBytes,
      );
      if (!mounted) {
        return;
      }
      if (sourceSize != null && sourceSize > _ChatPageState._maxVoiceSize) {
        _showAttachmentError(context, _buildVoiceTooLargeHint(sourceSize));
        return;
      }
      await _uploadVoiceMessage(
        localPath,
        durationMs,
        uploadBytes: uploadBytes,
        sourceSize: sourceSize,
      );
    } catch (error) {
      _resetVoiceRecordingUi();
      if (mounted) {
        _showAttachmentError(context, error.toString());
      }
    }
  }

  Future<void> _cancelVoiceRecording() async {
    _isVoicePressActive = false;
    if (!_isRecording) {
      return;
    }
    _timerManager.cancel('recording');
    _recordAmplitudeSubscription?.cancel();
    _recordAmplitudeSubscription = null;
    try {
      await ref.read(audioRecordingServiceProvider).cancel();
    } finally {
      _resetVoiceRecordingUi();
    }
  }

  void _resetVoiceRecordingUi() {
    if (!mounted) {
      return;
    }
    _recordingHudNotifier.value = const ChatRecordingHudState();
    _updateState(() {
      _isRecording = false;
      _isCancelReady = false;
      _recordStartY = 0;
      _recordStartAt = null;
    });
  }

  Future<void> _uploadVoiceMessage(
    String localPath,
    int durationMs, {
    Uint8List? uploadBytes,
    int? sourceSize,
  }) async {
    await _performVoiceUpload(
      localPath: localPath,
      durationMs: durationMs,
      uploadBytes: uploadBytes,
      sourceSize: sourceSize,
    );
  }

  Future<bool> _retryVoiceMessage(Message message) async {
    if (message.status != MessageStatus.failed) {
      return false;
    }
    final localPath = message.extra.localPath?.trim() ?? '';
    if (localPath.isEmpty) {
      return false;
    }
    return _performVoiceUpload(
      localPath: localPath,
      durationMs:
          message.extra.durationMs ??
          ((message.extra.duration ?? 1).clamp(1, 60) * 1000),
      retryMessage: message,
      sourceSize: message.extra.fileSize,
    );
  }

  Future<bool> _performVoiceUpload({
    required String localPath,
    required int durationMs,
    Message? retryMessage,
    Uint8List? uploadBytes,
    int? sourceSize,
  }) async {
    if (durationMs < _ChatPageState._minVoiceDurationMs) {
      if (mounted) {
        _showAttachmentError(
          context,
          ref.read(appStringsProvider).chatRecordTooShort,
        );
      }
      return false;
    }
    if (durationMs > _ChatPageState._maxVoiceDurationMs + _ChatPageState._voiceDurationOverflowToleranceMs) {
      if (mounted) {
        _showAttachmentError(context, _buildVoiceDurationInvalidHint());
      }
      return false;
    }
    final resolvedUploadBytes =
        uploadBytes ?? await _resolveVoiceUploadBytes(localPath);
    final resolvedSourceSize =
        sourceSize ??
        await _resolveVoiceSourceSize(
          localPath,
          uploadBytes: resolvedUploadBytes,
        );
    if (resolvedSourceSize != null && resolvedSourceSize > _ChatPageState._maxVoiceSize) {
      if (mounted) {
        _showAttachmentError(
          context,
          _buildVoiceTooLargeHint(resolvedSourceSize),
        );
      }
      return false;
    }
    final durationSeconds = (durationMs / 1000).round().clamp(1, 60);
    final recordingService = ref.read(audioRecordingServiceProvider);
    final format = retryMessage?.extra.fileType?.trim().isNotEmpty == true
        ? retryMessage!.extra.fileType!.trim()
        : recordingService.formatLabel;
    final mimeType = _voiceMimeTypeForFormat(format);
    final displayName = 'voice.$format';
    final localMessage =
        retryMessage ??
        ref
            .read(optimisticMessageFactoryProvider)
            .createVoice(
              chatId: widget.args.chatId,
              localPath: localPath,
              duration: durationSeconds,
              durationMs: durationMs,
              fileSize: resolvedSourceSize ?? 0,
              format: format,
            );
    final retryKey = localMessage.clientMessageId ?? localMessage.messageId;
    if (retryMessage == null) {
      ref
          .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
          .appendSingleMessage(localMessage);
    } else {
      ref
          .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
          .markSendingByClientMessageId(clientMessageId: retryKey);
    }
    ref
        .read(conversationListControllerProvider.notifier)
        .upsertLocalMessage(
          chatId: localMessage.chatId,
          title:
              ref.read(chatControllerProvider(widget.args.chatId)).chatTitle ??
              '',
          conversationType: widget.args.conversationType,
          targetId: widget.args.targetId,
          messageId: retryKey,
          messageSequence: localMessage.sequence,
          preview:
              createConversationPreviewFormatter(
                ref.read(appLocaleProvider),
              ).call(
                type: localMessage.type,
                content: localMessage.content,
                customType: localMessage.extra.customType,
                fileName: localMessage.extra.fileName,
                systemEventKey: localMessage.extra.systemEventKey,
                systemEventParams: localMessage.extra.systemEventParams,
                conversationType: widget.args.conversationType,
                isSelf: localMessage.isOutgoing,
                senderName: localMessage.senderName,
              ),
          messageType: localMessage.type,
          senderName: localMessage.senderName,
          isSelf: localMessage.isOutgoing,
          customType: localMessage.extra.customType,
          fileName: localMessage.extra.fileName,
          systemEventKey: localMessage.extra.systemEventKey,
          systemEventParams: localMessage.extra.systemEventParams,
          messageStatus: MessageStatus.sending,
          updatedAt: DateTime.now(),
          resetUnread: true,
        );
    try {
      final upload = await ref
          .read(fileRepositoryProvider)
          .uploadAndCreateFile(
            taskId: retryKey,
            purpose: UploadPurpose.chatVoice,
            scope: _resolveUploadScope(),
            localUri: localPath,
            displayName: displayName,
            mimeType: mimeType,
            bytes: resolvedUploadBytes,
            maxSize: _ChatPageState._maxVoiceSize,
          );
      final target = _resolveLegacySendTarget();
      final sent = await ref
          .read(messageRepositoryProvider)
          .sendVoiceMessage(
            chatId: widget.args.chatId,
            fileId: upload.file.fileId,
            url: upload.file.url,
            duration: durationSeconds,
            size: upload.file.size > _ChatPageState._maxVoiceSize
                ? _ChatPageState._maxVoiceSize
                : upload.file.size,
            durationMs: durationMs,
            format: format,
            md5: upload.file.md5 ?? '',
            clientMessageId: retryKey,
            receiverId: target.receiverId,
            groupId: target.groupId,
          );
      final normalizedSent = _normalizeSentVoiceMessage(
        fallback: localMessage,
        message: sent.message,
        durationSeconds: durationSeconds,
        durationMs: durationMs,
        fileSize: upload.file.size,
        format: format,
        mimeType: mimeType,
        fileId: upload.file.fileId,
        fileUrl: upload.file.url,
        md5: upload.file.md5 ?? '',
      );
      ref
          .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
          .replaceSingleMessage(
            clientMessageId: retryKey,
            message: normalizedSent,
          );
      ref
          .read(conversationListControllerProvider.notifier)
          .upsertLocalMessage(
            chatId: normalizedSent.chatId,
            title:
                ref
                    .read(chatControllerProvider(widget.args.chatId))
                    .chatTitle ??
                '',
            conversationType: widget.args.conversationType,
            targetId: widget.args.targetId,
            messageId: normalizedSent.messageId,
            messageSequence: normalizedSent.sequence,
            preview:
                createConversationPreviewFormatter(
                  ref.read(appLocaleProvider),
                ).call(
                  type: normalizedSent.type,
                  content: normalizedSent.content,
                  customType: normalizedSent.extra.customType,
                  fileName: normalizedSent.extra.fileName,
                  systemEventKey: normalizedSent.extra.systemEventKey,
                  systemEventParams: normalizedSent.extra.systemEventParams,
                  conversationType: widget.args.conversationType,
                  isSelf: normalizedSent.isOutgoing,
                  senderName: normalizedSent.senderName,
                ),
            messageType: normalizedSent.type,
            senderName: normalizedSent.senderName,
            isSelf: normalizedSent.isOutgoing,
            customType: normalizedSent.extra.customType,
            fileName: normalizedSent.extra.fileName,
            systemEventKey: normalizedSent.extra.systemEventKey,
            systemEventParams: normalizedSent.extra.systemEventParams,
            messageStatus: normalizedSent.status,
            updatedAt: normalizedSent.sentAt,
            resetUnread: true,
          );
      return true;
    } catch (error) {
      if (!mounted) {
        return false;
      }
      if (_handleGroupLifecycleRequestError(
        context,
        error,
        fallbackNotice: ref.read(appStringsProvider).chatGroupRemovedCannotSend,
      )) {
        return false;
      }
      ref
          .read(chatTimelineControllerProvider(widget.args.chatId).notifier)
          .markFailedByClientMessageId(clientMessageId: retryKey);
      ref
          .read(conversationListControllerProvider.notifier)
          .patchLastMessageStatus(
            chatId: localMessage.chatId,
            messageId: retryKey,
            status: MessageStatus.failed,
          );
      if (mounted) {
        _showAttachmentError(context, error.toString());
      }
      return false;
    }
  }

  bool _isVoicePressCurrent(int session) {
    return mounted && _isVoicePressActive && _voicePressSession == session;
  }

  Future<String> _buildVoiceRecordingPath(String extension) async {
    final fileName =
        'voice_${DateTime.now().microsecondsSinceEpoch}.$extension';
    if (kIsWeb) {
      return fileName;
    }
    final tempDir = await getTemporaryDirectory();
    return '${tempDir.path}/$fileName';
  }

  String _voiceMimeTypeForFormat(String format) {
    switch (format.toLowerCase()) {
      case 'wav':
        return 'audio/wav';
      case 'pcm':
      case 'pcm16bits':
        return 'audio/pcm';
      case 'webm':
      case 'opus':
        return 'audio/webm';
      case 'm4a':
      case 'aac':
      default:
        return 'audio/mp4';
    }
  }

  Message _normalizeSentVoiceMessage({
    required Message fallback,
    required Message message,
    required int durationSeconds,
    required int durationMs,
    required int fileSize,
    required String format,
    required String mimeType,
    required String fileId,
    required String fileUrl,
    required String md5,
  }) {
    final base = message.copyWith(
      type: MessageType.voice,
      status: message.status == MessageStatus.sending
          ? MessageStatus.sent
          : message.status,
      content: '',
      isOutgoing: true,
      clientMessageId: message.clientMessageId ?? fallback.clientMessageId,
    );
    return base.copyWith(
      extra: base.extra.copyWith(
        localPath: fallback.extra.localPath,
        fileId: fileId,
        fileUrl: fileUrl,
        mimeType: mimeType,
        fileType: format,
        fileName: 'voice.$format',
        fileSize: fileSize,
        duration: durationSeconds,
        durationMs: durationMs,
        voicePlayed: true,
        md5: md5,
      ),
    );
  }

  Future<int?> _resolveVoiceSourceSize(
    String localPath, {
    Uint8List? uploadBytes,
  }) async {
    if (uploadBytes != null) {
      return uploadBytes.lengthInBytes;
    }
    return loadLocalFileSize(localPath);
  }

  Future<Uint8List?> _resolveVoiceUploadBytes(String localPath) async {
    if (!kIsWeb) {
      return null;
    }
    final normalized = localPath.trim();
    if (normalized.isEmpty) {
      return null;
    }
    if (normalized.startsWith('blob:') || normalized.startsWith('data:')) {
      return loadLocalUriBytes(normalized);
    }
    return null;
  }

  String _buildVoiceDurationInvalidHint() {
    return '录音时长异常，请重新录制';
  }

  String _buildVoiceTooLargeHint([int? sizeBytes]) {
    final limitText = _formatBytes(_ChatPageState._maxVoiceSize);
    if (sizeBytes != null && sizeBytes > 0) {
      return '语音大小超出限制（${_formatBytes(sizeBytes)} / $limitText）';
    }
    return '语音大小超出限制，最多支持 $limitText';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

}
