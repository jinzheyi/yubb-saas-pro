import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shengyu_ui_admin_im/core/storage/storage_key_registry.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/message.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/presentation/providers/chat_providers.dart';
import 'package:shengyu_ui_admin_im/infrastructure/cache/im_cache_manager.dart';
import 'package:shengyu_ui_admin_im/shared/enums/message_type.dart';

/// 统一的语音播放与已读同步协调器
/// 解耦自 ChatPage，防止高频音频位置回调触发整页重建，并便于在多页面复用
class ChatVoicePlaybackCoordinator extends ChangeNotifier {
  ChatVoicePlaybackCoordinator({
    required this.ref,
    required this.chatId,
    required this.onError,
  });

  final WidgetRef ref;
  final String chatId;
  final void Function(String message) onError;

  static const Duration _voicePlayedSyncDebounce = Duration(seconds: 2);
  static const int _voicePlayedSyncBatchSize = 30;
  static const Duration _voicePlayedCompensateInterval = Duration(seconds: 30);
  static const int _voicePlayedCompensateMaxIds = 80;
  static const int _voicePlayedCompensateBatchSize = 40;

  String? _activePlayingVoiceMessageId;
  String? _activePausedVoiceMessageId;
  int _activeVoicePlaybackProgressMs = 0;
  int _activeVoicePlaybackDurationMs = 0;
  int _voicePlaybackSession = 0;

  StreamSubscription<Duration>? _voicePositionSubscription;
  StreamSubscription<Duration?>? _voiceDurationSubscription;
  StreamSubscription<PlayerState>? _voicePlayerStateSubscription;

  final Map<String, bool> _voicePlayedPendingSync = <String, bool>{};
  bool _voicePlayedSyncInFlight = false;
  bool _voicePlayedCompensateInFlight = false;
  Timer? _syncTimer;
  Timer? _compensateTimer;
  bool _disposed = false;

  String? get activePlayingId => _activePlayingVoiceMessageId;
  String? get activePausedId => _activePausedVoiceMessageId;
  int get progressMs => _activeVoicePlaybackProgressMs;
  int get durationMs => _activeVoicePlaybackDurationMs;

  bool isPlaying(String messageKey) =>
      messageKey.isNotEmpty && _activePlayingVoiceMessageId == messageKey;

  bool isPaused(String messageKey) =>
      messageKey.isNotEmpty && _activePausedVoiceMessageId == messageKey;

  Future<void> play(
    Message message, {
    required String fileUnavailableMsg,
    required String playUrlFailedMsg,
  }) async {
    final messageKey = message.clientMessageId ?? message.messageId;
    if (messageKey.isEmpty || _activePlayingVoiceMessageId == messageKey) {
      return;
    }
    final localPath = await _resolveVoicePlaybackUrl(message);
    if (localPath == null) {
      if (!_disposed) {
        onError(fileUnavailableMsg);
      }
      return;
    }
    final playback = ref.read(audioPlaybackServiceProvider);
    final session = ++_voicePlaybackSession;
    try {
      await playback.stop();
      await _bindVoicePlayback(messageKey, session);
      if (localPath.startsWith('/') || localPath.startsWith('file://')) {
        await playback.setFilePath(localPath);
      } else {
        await playback.setUrl(localPath);
      }
      await playback.seek(Duration.zero);
      if (_disposed || session != _voicePlaybackSession) {
        return;
      }
      _activePlayingVoiceMessageId = messageKey;
      _activePausedVoiceMessageId = null;
      _activeVoicePlaybackProgressMs = 0;
      _activeVoicePlaybackDurationMs =
          message.extra.durationMs ??
          ((message.extra.duration ?? 1).clamp(1, 60) * 1000);
      notifyListeners();
      await playback.play();
      markVoicePlayedOnOpen(message);
    } catch (error) {
      if (!_disposed) {
        onError(playUrlFailedMsg);
      }
    }
  }

  Future<void> pause(Message message) async {
    final messageKey = message.clientMessageId ?? message.messageId;
    if (messageKey.isEmpty || _activePlayingVoiceMessageId != messageKey) {
      return;
    }
    final playback = ref.read(audioPlaybackServiceProvider);
    await playback.pause();
  }

  Future<void> resume(
    Message message, {
    required String fileUnavailableMsg,
    required String playUrlFailedMsg,
  }) async {
    final messageKey = message.clientMessageId ?? message.messageId;
    if (messageKey.isEmpty) {
      return;
    }
    if (_activePausedVoiceMessageId != messageKey) {
      await play(
        message,
        fileUnavailableMsg: fileUnavailableMsg,
        playUrlFailedMsg: playUrlFailedMsg,
      );
      return;
    }
    final playback = ref.read(audioPlaybackServiceProvider);
    await playback.play();
  }

  Future<void> replay(
    Message message, {
    required String fileUnavailableMsg,
    required String playUrlFailedMsg,
  }) async {
    final messageKey = message.clientMessageId ?? message.messageId;
    if (messageKey.isNotEmpty &&
        (_activePlayingVoiceMessageId == messageKey ||
            _activePausedVoiceMessageId == messageKey)) {
      final playback = ref.read(audioPlaybackServiceProvider);
      try {
        await playback.seek(Duration.zero);
        if (!_disposed) {
          _activePlayingVoiceMessageId = messageKey;
          _activePausedVoiceMessageId = null;
          _activeVoicePlaybackProgressMs = 0;
          _activeVoicePlaybackDurationMs =
              message.extra.durationMs ??
              ((message.extra.duration ?? 1).clamp(1, 60) * 1000);
          notifyListeners();
          await playback.play();
          markVoicePlayedOnOpen(message);
          return;
        }
      } catch (_) {
        // fallback
      }
    }
    await play(
      message,
      fileUnavailableMsg: fileUnavailableMsg,
      playUrlFailedMsg: playUrlFailedMsg,
    );
  }

  Future<String?> _resolveVoicePlaybackUrl(Message message) async {
    final fileId = message.extra.fileId?.trim() ?? '';
    String url;
    if (fileId.isNotEmpty && fileId != '0') {
      url =
          (await ref
                  .read(fileRepositoryProvider)
                  .getPresignedGetUrl(fileId: fileId))
              .toString();
    } else {
      final directUrl = message.extra.fileUrl?.trim() ?? '';
      if (directUrl.isEmpty) {
        return null;
      }
      url = directUrl;
    }
    if (kIsWeb) {
      return url;
    }
    return AudioCacheManager.getAudioFile(url);
  }

  Future<void> _bindVoicePlayback(String messageKey, int session) async {
    final playback = ref.read(audioPlaybackServiceProvider);
    await _voicePositionSubscription?.cancel();
    await _voiceDurationSubscription?.cancel();
    await _voicePlayerStateSubscription?.cancel();

    _voicePositionSubscription = playback.positionStream.listen((position) {
      if (_disposed || session != _voicePlaybackSession) {
        return;
      }
      if (_activePlayingVoiceMessageId == messageKey ||
          _activePausedVoiceMessageId == messageKey) {
        _activeVoicePlaybackProgressMs = position.inMilliseconds;
        notifyListeners();
      }
    });

    _voiceDurationSubscription = playback.durationStream.listen((duration) {
      if (_disposed || duration == null || session != _voicePlaybackSession) {
        return;
      }
      if (_activePlayingVoiceMessageId == messageKey ||
          _activePausedVoiceMessageId == messageKey) {
        _activeVoicePlaybackDurationMs = duration.inMilliseconds;
        notifyListeners();
      }
    });

    _voicePlayerStateSubscription = playback.playerStateStream.listen((state) {
      if (_disposed || session != _voicePlaybackSession) {
        return;
      }
      if (state.processingState == ProcessingState.completed) {
        if (_activePlayingVoiceMessageId == messageKey ||
            _activePausedVoiceMessageId == messageKey) {
          _activePlayingVoiceMessageId = null;
          _activePausedVoiceMessageId = null;
          _activeVoicePlaybackProgressMs = 0;
          _activeVoicePlaybackDurationMs = 0;
          notifyListeners();
        }
        return;
      }
      if (state.playing) {
        _activePlayingVoiceMessageId = messageKey;
        _activePausedVoiceMessageId = null;
        notifyListeners();
        return;
      }
      if (state.processingState == ProcessingState.ready &&
          _activePlayingVoiceMessageId == messageKey) {
        _activePausedVoiceMessageId = messageKey;
        _activePlayingVoiceMessageId = null;
        notifyListeners();
      }
    });
  }

  void handleRemoteVoicePlayed(String messageId) {
    if (messageId.isEmpty || messageId == '0') {
      return;
    }
    _voicePlayedPendingSync.remove(messageId);
    ref
        .read(chatTimelineControllerProvider(chatId).notifier)
        .markVoicePlayed(messageId: messageId);
    unawaited(_persistVoicePlayed(messageId));
  }

  void markVoicePlayedOnOpen(Message message) {
    final targetChatId = chatId.trim();
    final messageId = message.messageId.trim();
    if (targetChatId.isEmpty ||
        targetChatId == '0' ||
        message.isOutgoing ||
        messageId.isEmpty ||
        messageId == '0' ||
        (message.extra.voicePlayed ?? false)) {
      return;
    }
    ref
        .read(chatTimelineControllerProvider(targetChatId).notifier)
        .markVoicePlayed(messageId: messageId);
    unawaited(_persistVoicePlayed(messageId));
    _scheduleVoicePlayedSync(messageId);
  }

  Future<void> _persistVoicePlayed(String messageId) async {
    if (messageId.isEmpty || messageId == '0') {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_voicePlayedStorageKey(messageId), '1');
  }

  Future<bool> hasVoiceBeenPlayed(String messageId) async {
    if (messageId.isEmpty || messageId == '0') {
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_voicePlayedStorageKey(messageId)) == '1';
  }

  String _voicePlayedStorageKey(String messageId) =>
      '${StorageKeyRegistry.voicePlayedPrefix}.$messageId';

  void _scheduleVoicePlayedSync(String messageId) {
    if (messageId.isEmpty || messageId == '0') {
      return;
    }
    _voicePlayedPendingSync.putIfAbsent(messageId, () => true);
    if (_syncTimer == null || !_syncTimer!.isActive) {
      _syncTimer = Timer(_voicePlayedSyncDebounce, () {
        unawaited(flushVoicePlayedSyncQueue());
      });
    }
  }

  Future<void> flushVoicePlayedSyncQueue({bool force = false}) async {
    if (force) {
      _syncTimer?.cancel();
    }
    if (_voicePlayedSyncInFlight) {
      if (!force && _voicePlayedPendingSync.isNotEmpty) {
        _scheduleNextVoicePlayedSync();
      }
      return;
    }
    if (_voicePlayedPendingSync.isEmpty) {
      return;
    }
    _voicePlayedSyncInFlight = true;
    final repository = ref.read(messageRepositoryProvider);
    try {
      while (_voicePlayedPendingSync.isNotEmpty) {
        final batchIds = _takeVoicePlayedSyncBatch(_voicePlayedSyncBatchSize);
        if (batchIds.isEmpty) {
          break;
        }
        try {
          if (batchIds.length == 1) {
            await repository.markVoicePlayed(messageId: batchIds.first);
          } else {
            await repository.markVoicePlayedBatch(messageIds: batchIds);
          }
        } catch (_) {
          for (final id in batchIds) {
            _voicePlayedPendingSync.putIfAbsent(id, () => true);
          }
          break;
        }
      }
    } finally {
      _voicePlayedSyncInFlight = false;
    }
    if (!force && _voicePlayedPendingSync.isNotEmpty) {
      _scheduleNextVoicePlayedSync();
    }
  }

  void _scheduleNextVoicePlayedSync() {
    if (_syncTimer == null || !_syncTimer!.isActive) {
      _syncTimer = Timer(_voicePlayedSyncDebounce, () {
        unawaited(flushVoicePlayedSyncQueue());
      });
    }
  }

  List<String> _takeVoicePlayedSyncBatch(int maxSize) {
    final keys = _voicePlayedPendingSync.keys
        .take(maxSize)
        .toList(growable: false);
    for (final key in keys) {
      _voicePlayedPendingSync.remove(key);
    }
    return keys;
  }

  void startVoicePlayedCompensation() {
    _compensateTimer?.cancel();
    _compensateTimer = Timer.periodic(
      _voicePlayedCompensateInterval,
      (_) => unawaited(_restoreVoicePlayedCompensationOnce()),
    );
  }

  Future<void> _restoreVoicePlayedCompensationOnce() async {
    final targetChatId = chatId.trim();
    if (targetChatId.isEmpty ||
        targetChatId == '0' ||
        _voicePlayedCompensateInFlight) {
      return;
    }
    final pendingVoiceIds = await _collectUnplayedVoiceMessageIds(
      _voicePlayedCompensateMaxIds,
    );
    if (_disposed || pendingVoiceIds.isEmpty) {
      return;
    }
    _voicePlayedCompensateInFlight = true;
    try {
      final repository = ref.read(messageRepositoryProvider);
      var offset = 0;
      while (offset < pendingVoiceIds.length) {
        if (_disposed) break;
        final batch = pendingVoiceIds
            .skip(offset)
            .take(_voicePlayedCompensateBatchSize)
            .toList(growable: false);
        offset += _voicePlayedCompensateBatchSize;
        if (batch.isEmpty) {
          continue;
        }
        final playedIds = await repository.getVoicePlayedStatus(
          chatId: targetChatId,
          messageIds: batch,
        );
        if (playedIds.isEmpty) {
          continue;
        }
        for (final playedId in playedIds) {
          if (_disposed) break;
          _voicePlayedPendingSync.remove(playedId);
          await _persistVoicePlayed(playedId);
          ref
              .read(chatTimelineControllerProvider(targetChatId).notifier)
              .markVoicePlayed(messageId: playedId);
        }
      }
    } catch (_) {
      // Ignore compensation failure and retry on next interval.
    } finally {
      _voicePlayedCompensateInFlight = false;
    }
  }

  Future<List<String>> _collectUnplayedVoiceMessageIds(int limit) async {
    if (_disposed) return <String>[];
    final result = <String>[];
    final seen = <String>{};
    final List<Message> messages;
    try {
      messages = ref
          .read(chatTimelineControllerProvider(chatId))
          .messages;
    } catch (_) {
      return <String>[];
    }
    for (final item in messages.reversed) {
      if (item.isOutgoing || item.type != MessageType.voice) {
        continue;
      }
      final messageId = item.messageId.trim();
      if (messageId.isEmpty ||
          messageId == '0' ||
          item.extra.voicePlayed == true ||
          seen.contains(messageId)) {
        continue;
      }
      if (await hasVoiceBeenPlayed(messageId)) {
        continue;
      }
      seen.add(messageId);
      result.add(messageId);
      if (result.length >= limit) {
        break;
      }
    }
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    _syncTimer?.cancel();
    _compensateTimer?.cancel();
    _voicePositionSubscription?.cancel();
    _voiceDurationSubscription?.cancel();
    _voicePlayerStateSubscription?.cancel();
    super.dispose();
  }
}
