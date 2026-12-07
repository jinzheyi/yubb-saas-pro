import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/call_launch_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_names.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/controllers/livekit_call_controller.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/models/call_participant_view_model.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/models/call_visual_state.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/providers/livekit_call_session_coordinator.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/widgets/call_control_button.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/widgets/call_end_overlay.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/widgets/call_identity_panel.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/widgets/call_status_banner.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/widgets/direct_video_stage.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/widgets/group_video_grid.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_member.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/providers/group_settings_providers.dart';
import 'package:shengyu_ui_admin_im/features/profile/domain/entities/user_profile.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/providers/profile_providers.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/group_avatar.dart';

class LiveKitCallPage extends ConsumerStatefulWidget {
  const LiveKitCallPage({super.key, required this.args});
  final CallLaunchArgs args;

  @override
  ConsumerState<LiveKitCallPage> createState() => _LiveKitCallPageState();
}

class _LiveKitCallPageState extends ConsumerState<LiveKitCallPage> {
  late final LiveKitCallSessionCoordinator _coordinator;
  late final LiveKitCallController _controller;
  bool _allowPop = false;
  bool _minimizing = false;
  bool _isClosingPage = false;
  bool _popScheduled = false;

  @override
  void initState() {
    super.initState();
    _coordinator = ref.read(liveKitCallSessionCoordinatorProvider);
    _controller = _coordinator.attachOrStart(
      widget.args,
      onLaunchFailure: (failure) {
        if (failure == CallLaunchFailure.groupMemberBusy) {
          _coordinator.forceReleaseOnLaunchFailure();
          unawaited(_allowAndPop(CallPageResult.groupMemberBusy));
        }
      },
    );
    _coordinator.addListener(_refresh);
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
    if (_isClosingPage) return;
    if (!_coordinator.hasActiveCall && !_coordinator.closing) {
      _isClosingPage = true;
      unawaited(_allowAndPop());
      return;
    }
    if (_controller.shouldClose && !_coordinator.closing) {
      _isClosingPage = true;
      unawaited(_showEndThenClose(const Duration(milliseconds: 800)));
    }
  }

  Future<void> _acceptIncoming() => _coordinator.acceptIncoming();

  Future<void> _runDevice(String key, Future<void> Function() operation) =>
      _coordinator.runDeviceOperation(key, operation);

  Future<void> _finishAndClose(Future<void> Function() operation) async {
    if (_isClosingPage || _coordinator.closing) return;
    _isClosingPage = true;
    await _coordinator.finishAndClose((_) => operation());
    await _allowAndPop();
  }

  Future<void> _showEndThenClose(Duration delay) async {
    if (_coordinator.closing) return;
    _isClosingPage = true;
    await _coordinator.finishAndClose(
      (_) => Future<void>.value(),
      endOverlayDelay: delay,
    );
    await _allowAndPop();
  }

  Future<void> _allowAndPop([Object? result]) async {
    if (!mounted || _popScheduled) return;
    _popScheduled = true;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop(result);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(result);
    } else {
      router.goNamed(RouteNames.conversations);
    }
  }

  Future<void> _minimizeToFloatingWindow() async {
    if (_minimizing || _isClosingPage || _coordinator.closing) return;
    _minimizing = true;
    _coordinator.minimizeToFloatingWindow();
    await _allowAndPop();
  }

  void _onPopInvoked(bool didPop, Object? _) {
    if (didPop || _coordinator.closing) return;
    if (_visualState.phase == CallVisualPhase.incoming) {
      unawaited(_finishAndClose(_controller.rejectIncoming));
    } else {
      unawaited(_minimizeToFloatingWindow());
    }
  }

  CallVisualState get _visualState => CallVisualStateResolver.resolve(
    strings: AppLocalizations.of(context),
    args: widget.args,
    accepted: _coordinator.accepted,
    accepting: _coordinator.accepting,
    closing: _coordinator.closing,
    connected: _controller.connected,
    reconnecting: _controller.reconnecting,
    hasRemoteParticipant: _controller.hasRemoteParticipant,
    hasLocalParticipant: _controller.hasLocalParticipant,
    shouldClose: _controller.shouldClose,
    elapsedSeconds: _controller.elapsedSeconds,
    remoteParticipantCount: _controller.room?.remoteParticipants.length ?? 0,
    endReason: _controller.endReason,
  );

  @override
  void dispose() {
    _coordinator.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visual = _visualState;
    final groupMembers = widget.args.isGroupCall && widget.args.groupId != null
        ? ref
              .watch(groupMembersFutureProvider(widget.args.groupId!))
              .asData
              ?.value
        : null;
    final profile = ref.watch(currentUserProfileProvider).asData?.value;
    final participants = _participants(groupMembers, profile, visual);
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            _onPopInvoked(false, null),
      },
      child: Focus(
        autofocus: kIsWeb,
        child: PopScope(
          canPop: _allowPop,
          onPopInvokedWithResult: _onPopInvoked,
          child: Scaffold(
            backgroundColor: const Color(0xFF0B0B0D),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final maxStageWidth = kIsWeb
                    ? visual.isVideo
                          ? 1200.0
                          : 520.0
                    : constraints.maxWidth;
                final stageWidth = constraints.maxWidth > maxStageWidth
                    ? maxStageWidth
                    : constraints.maxWidth;
                final desktopVideo =
                    kIsWeb && visual.isVideo && constraints.maxWidth >= 900;
                final ratioHeight = stageWidth * 9 / 16;
                final stageHeight = desktopVideo
                    ? constraints.maxHeight > ratioHeight
                          ? ratioHeight
                          : constraints.maxHeight
                    : constraints.maxHeight;
                return Center(
                  child: SizedBox(
                    width: stageWidth,
                    height: stageHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _background(visual, participants),
                        if (visual.isVideo)
                          ..._videoOverlays(visual, groupMembers),
                        if (!visual.isVideo)
                          _audioContent(visual, participants, groupMembers),
                        _controls(visual),
                        if (visual.phase != CallVisualPhase.incoming &&
                            visual.phase != CallVisualPhase.ending)
                          SafeArea(
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 16, top: 14),
                                child: Tooltip(
                                  message: '收起小窗',
                                  child: InkWell(
                                    onTap: _minimizeToFloatingWindow,
                                    borderRadius: BorderRadius.circular(20),
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.36),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.16),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.close_fullscreen_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (_coordinator.externalPhoneCallActive)
                          SafeArea(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: CallStatusBanner(
                                  text: '系统通话中，已自动静音',
                                ),
                              ),
                            ),
                          )
                        else if (_controller.reconnecting ||
                            _coordinator.showRecoveredBanner)
                          SafeArea(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: CallStatusBanner(
                                  text: _coordinator.showRecoveredBanner
                                      ? '网络已恢复'
                                      : '网络不稳定，正在恢复…',
                                  recovered: _coordinator.showRecoveredBanner,
                                ),
                              ),
                            ),
                          ),
                        if (_controller.operationMessage != null)
                          Positioned(
                            left: 24,
                            right: 24,
                            bottom: visual.isVideo ? 220 : 160,
                            child: Center(
                              child: CallStatusBanner(
                                text: _controller.operationMessage!,
                              ),
                            ),
                          ),
                        if (visual.phase == CallVisualPhase.ending)
                          CallEndOverlay(
                            text: visual.endText,
                            elapsedText: visual.elapsedText,
                            showElapsed: _controller.elapsedSeconds > 0,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _background(
    CallVisualState visual,
    List<CallParticipantViewModel> participants,
  ) {
    if (!visual.isVideo ||
        const {
          CallVisualPhase.incoming,
          CallVisualPhase.accepting,
          CallVisualPhase.restoring,
        }.contains(visual.phase)) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3765),
            Color(0xFF142546),
            Color(0xFF0E1A32),
          ],
        ),
      ),
    );
    }
    if (visual.isGroup) {
      return Padding(
        // 群视频控制区始终位于网格之外，9 格时也不会遮挡最后一行昵称。
        padding: const EdgeInsets.only(bottom: 190),
        child: RepaintBoundary(child: GroupVideoGrid(participants: participants)),
      );
    }
    final local = participants.where((p) => p.isLocal).firstOrNull;
    final remote = participants.where((p) => !p.isLocal).firstOrNull;
    return RepaintBoundary(
      child: DirectVideoStage(
        local: local,
        remote: remote,
        waitingForRemote: visual.phase == CallVisualPhase.waitingRemote,
      ),
    );
  }

  List<Widget> _videoOverlays(
    CallVisualState visual,
    List<GroupMember>? groupMembers,
  ) {
    final centered = const {
      CallVisualPhase.incoming,
      CallVisualPhase.accepting,
      CallVisualPhase.restoring,
    }.contains(visual.phase);
    return [
      const Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: 170,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x8C000000), Colors.transparent],
            ),
          ),
        ),
      ),
      if (centered)
        SafeArea(
          child: Align(
            alignment: const Alignment(0, -.42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: CallIdentityPanel(
                name: visual.displayName,
                status: visual.statusText,
                avatarUrl: visual.avatarUrl,
                seed: _peerAvatarSeed(visual),
                avatar: _groupIdentityAvatar(visual, groupMembers),
              ),
            ),
          ),
        )
      else
        SafeArea(
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(68, 18, 132, 0),
              child: _buildLiveIdentityPanel(
                visual: visual,
                compact: true,
              ),
            ),
          ),
        ),
    ];
  }

  String _peerAvatarSeed(CallVisualState visual) {
    if (widget.args.isGroupCall) {
      return widget.args.groupId ?? widget.args.chatId;
    }
    final raw = widget.args.entryMode == CallEntryMode.outgoing
        ? widget.args.toUserId
        : (widget.args.fromUserId ?? widget.args.callerId);
    if (raw != null && raw.trim().isNotEmpty) return raw.trim();
    return visual.displayName;
  }

  Widget _buildLiveIdentityPanel({
    required CallVisualState visual,
    String? avatarUrl,
    Widget? avatar,
    bool compact = false,
  }) {
    final seed = _peerAvatarSeed(visual);
    if (visual.phase != CallVisualPhase.connected) {
      return CallIdentityPanel(
        name: visual.displayName,
        status: visual.statusText,
        avatarUrl: avatarUrl,
        seed: seed,
        avatar: avatar,
        compact: compact,
      );
    }
    return ValueListenableBuilder<int>(
      valueListenable: _controller.elapsedSecondsNotifier,
      builder: (context, elapsedSeconds, _) {
        return CallIdentityPanel(
          name: visual.displayName,
          status: formatCallDuration(elapsedSeconds),
          avatarUrl: avatarUrl,
          seed: seed,
          avatar: avatar,
          compact: compact,
        );
      },
    );
  }

  Widget _audioContent(
    CallVisualState visual,
    List<CallParticipantViewModel> participants,
    List<GroupMember>? groupMembers,
  ) {
    return SafeArea(
      child: Align(
        alignment: const Alignment(0, -.34),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLiveIdentityPanel(
                visual: visual,
                avatarUrl: visual.avatarUrl,
                avatar: _groupIdentityAvatar(visual, groupMembers),
              ),
              if (visual.isGroup &&
                  visual.phase == CallVisualPhase.waitingRemote) ...[
                const SizedBox(height: 12),
                Text(
                  '已邀请 ${widget.args.inviteeIds.length} 人 · '
                  '${_controller.room?.remoteParticipants.length ?? 0} 人加入',
                  style: const TextStyle(
                    color: Color(0x99FFFFFF),
                    fontSize: 13,
                  ),
                ),
              ],
              if (visual.isGroup && participants.isNotEmpty) ...[
                const SizedBox(height: 28),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 18,
                  runSpacing: 14,
                  children: [
                    for (final participant in participants)
                      SizedBox(
                        width: 58,
                        child: Column(
                          children: [
                            AppAvatar(
                              name: participant.name,
                              avatarUrl: participant.avatarUrl,
                              seed: participant.identity,
                              size: 48,
                              borderRadius: 24,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              participant.isLocal ? '我' : participant.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls(CallVisualState visual) {
    final incoming =
        visual.phase == CallVisualPhase.incoming ||
        visual.phase == CallVisualPhase.accepting;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24;
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomPadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: incoming
                ? _incomingControls(visual)
                : _activeControls(visual),
          ),
        ),
      ),
    );
  }

  Widget? _groupIdentityAvatar(
    CallVisualState visual,
    List<GroupMember>? members,
  ) {
    if (!visual.isGroup ||
        widget.args.conversationTitle?.trim().isNotEmpty != true) {
      return null;
    }
    if (members == null || members.isEmpty) {
      return AppAvatar(
        name: visual.displayName,
        seed: widget.args.groupId ?? visual.displayName,
        size: 96,
        borderRadius: 48,
        fontSize: 34,
      );
    }
    return GroupAvatarWidget.fromMembers(
      members: members
          .take(4)
          .map(
            (member) => GroupAvatarMember(
              userId: member.userId,
              name: member.nickname,
              avatarUrl: member.avatarUrl,
            ),
          )
          .toList(growable: false),
      size: 96,
      borderRadius: 48,
    );
  }

  Widget _incomingControls(CallVisualState visual) {
    final accepting = visual.phase == CallVisualPhase.accepting;
    return Row(
      key: const ValueKey('incoming-controls'),
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        CallControlButton(
          icon: Icons.call_end,
          label: '拒绝',
          kind: CallControlKind.destructive,
          large: true,
          enabled: !accepting && !_coordinator.closing,
          onPressed: () => _finishAndClose(_controller.rejectIncoming),
        ),
        CallControlButton(
          icon: Icons.call,
          label: '接听',
          kind: CallControlKind.accept,
          large: true,
          enabled: !accepting && !_coordinator.closing,
          loading: accepting,
          onPressed: _acceptIncoming,
        ),
      ],
    );
  }

  Widget _activeControls(CallVisualState visual) {
    final restoring = visual.phase == CallVisualPhase.restoring;
    final mediaEnabled =
        _controller.hasLocalParticipant &&
        !_controller.reconnecting &&
        !_coordinator.closing &&
        !restoring;
    final destructive = CallControlButton(
      icon: Icons.call_end,
      label: callDestructiveLabel(
        strings: AppLocalizations.of(context),
        args: widget.args,
        phase: visual.phase,
      ),
      kind: CallControlKind.destructive,
      large: true,
      enabled: !_coordinator.closing,
      onPressed: () => _finishAndClose(_controller.hangup),
    );
    if (restoring) {
      return Center(
        key: const ValueKey('restoring-controls'),
        child: destructive,
      );
    }
    final microphone = CallControlButton(
      icon: _controller.microphoneEnabled ? Icons.mic : Icons.mic_off,
      label: _controller.microphoneEnabled ? '麦克风已开' : '麦克风已关',
      selected: _controller.microphoneEnabled,
      enabled: mediaEnabled,
      loading: _coordinator.operations.contains('microphone'),
      onPressed: () => _runDevice('microphone', _controller.toggleMicrophone),
    );
    if (!visual.isVideo) {
      final children = <Widget>[microphone, destructive];
      if (_controller.speakerRoutingSupported) {
        children.add(
          CallControlButton(
            icon: _controller.speakerEnabled ? Icons.volume_up : Icons.hearing,
            label: _controller.speakerEnabled ? '扬声器已开' : '扬声器已关',
            selected: _controller.speakerEnabled,
            enabled: mediaEnabled,
            loading: _coordinator.operations.contains('speaker'),
            onPressed: () => _runDevice('speaker', _controller.toggleSpeaker),
          ),
        );
      }
      return Row(
        key: const ValueKey('audio-controls'),
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: children,
      );
    }
    return Column(
      key: const ValueKey('video-controls'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            microphone,
            CallControlButton(
              icon: _controller.cameraEnabled
                  ? Icons.videocam
                  : Icons.videocam_off,
              label: _controller.cameraEnabled ? '摄像头已开' : '摄像头已关',
              selected: _controller.cameraEnabled,
              enabled: mediaEnabled,
              loading: _coordinator.operations.contains('camera'),
              onPressed: () => _runDevice('camera', _controller.toggleCamera),
            ),
            CallControlButton(
              icon: Icons.cameraswitch,
              label: '翻转',
              enabled:
                  mediaEnabled &&
                  _controller.cameraEnabled &&
                  !_coordinator.operations.contains('camera'),
              loading: _coordinator.operations.contains('switchCamera'),
              onPressed: () =>
                  _runDevice('switchCamera', _controller.switchCamera),
            ),
          ],
        ),
        const SizedBox(height: 14),
        destructive,
      ],
    );
  }

  List<CallParticipantViewModel> _participants(
    List<GroupMember>? members,
    UserProfile? profile,
    CallVisualState visual,
  ) {
    final result = <CallParticipantViewModel>[];
    final room = _controller.room;
    final local = room?.localParticipant;
    if (local != null) {
      final publication = local.videoTrackPublications.firstOrNull;
      result.add(
        CallParticipantViewModel(
          identity: local.identity,
          name: profile?.nickname.isNotEmpty == true ? profile!.nickname : '我',
          avatarUrl: profile?.avatarUrl,
          isLocal: true,
          cameraEnabled: _controller.cameraEnabled,
          publicationPresent: publication != null,
          videoTrack: publication?.track is VideoTrack
              ? publication!.track as VideoTrack
              : null,
        ),
      );
    }
    for (final remote
        in room?.remoteParticipants.values ?? const <RemoteParticipant>[]) {
      final member = members
          ?.where((item) => item.userId == remote.identity)
          .firstOrNull;
      final publication = remote.videoTrackPublications.firstOrNull;
      result.add(
        CallParticipantViewModel(
          identity: remote.identity,
          name:
              member?.nickname ?? (visual.isGroup ? '成员' : visual.displayName),
          avatarUrl: member?.avatarUrl ?? visual.avatarUrl,
          isLocal: false,
          cameraEnabled: publication != null && !publication.muted,
          publicationPresent: publication != null,
          videoTrack: publication?.track is VideoTrack
              ? publication!.track as VideoTrack
              : null,
        ),
      );
    }
    return result;
  }
}
