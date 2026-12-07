import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/call_launch_args.dart';
import 'package:shengyu_ui_admin_im/features/im/call/presentation/providers/livekit_call_session_coordinator.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/domain/entities/group_member.dart';
import 'package:shengyu_ui_admin_im/features/im/group_settings/presentation/providers/group_settings_providers.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_avatar.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/group_avatar.dart';

/// 全局通话悬浮层（挂载在 MaterialApp.router builder 顶层）
///
/// - 当处于系统桌面画中画（[isInPipMode]）时，铺满展示轻量级 PiP 专有视图；
/// - 当处于应用内小窗（[isMinimized]）时，展示可拖拽贴边的仿微信悬浮小窗；
/// - 区分 单聊/群聊 与 语音/视频 视觉形态，并实时展示外部系统来电静音状态。
class GlobalCallFloatingOverlay extends ConsumerWidget {
  const GlobalCallFloatingOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coordinator = ref.watch(liveKitCallSessionCoordinatorProvider);
    if (coordinator.isInPipMode) {
      if (!coordinator.hasActiveCall) {
        return const _PipEndedPlaceholder();
      }
      return _CallPipStage(coordinator: coordinator);
    }
    if (!coordinator.hasActiveCall) {
      return const SizedBox.shrink();
    }
    if (coordinator.isMinimized) {
      return _DraggableInAppFloatingWindow(coordinator: coordinator);
    }
    return const SizedBox.shrink();
  }
}

class _DraggableInAppFloatingWindow extends ConsumerStatefulWidget {
  const _DraggableInAppFloatingWindow({required this.coordinator});

  final LiveKitCallSessionCoordinator coordinator;

  @override
  ConsumerState<_DraggableInAppFloatingWindow> createState() =>
      _DraggableInAppFloatingWindowState();
}

class _DraggableInAppFloatingWindowState
    extends ConsumerState<_DraggableInAppFloatingWindow> {
  double? _left;
  double? _top;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final coordinator = widget.coordinator;
    final args = coordinator.args!;
    final isVideo = args.callType == CallType.video;
    final isGroup = args.isGroupCall;

    final cardWidth = isVideo ? (isGroup ? 112.0 : 106.0) : (isGroup ? 98.0 : 90.0);
    final cardHeight = isVideo ? (isGroup ? 168.0 : 158.0) : (isGroup ? 112.0 : 104.0);

    final media = MediaQuery.of(context);
    final safeTop = media.padding.top + 12.0;
    final safeBottom = media.padding.bottom + 24.0;
    const sideMargin = 12.0;

    final minLeft = sideMargin;
    final maxLeft = (media.size.width - cardWidth - sideMargin).clamp(minLeft, 9999.0);
    final minTop = safeTop;
    final maxTop = (media.size.height - cardHeight - safeBottom).clamp(minTop, 9999.0);

    final currentLeft = (_left ?? maxLeft).clamp(minLeft, maxLeft);
    final currentTop = (_top ?? (safeTop + 72.0)).clamp(minTop, maxTop);

    final groupMembers = isGroup && args.groupId != null
        ? ref.watch(groupMembersFutureProvider(args.groupId!)).asData?.value
        : null;

    return Stack(
      children: [
        AnimatedPositioned(
          duration: _dragging
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          left: currentLeft,
          top: currentTop,
          child: GestureDetector(
            onTap: () => coordinator.restoreToFullScreen(),
            onPanStart: (_) => setState(() => _dragging = true),
            onPanUpdate: (details) {
              setState(() {
                _left = ((_left ?? currentLeft) + details.delta.dx).clamp(
                  minLeft,
                  maxLeft,
                );
                _top = ((_top ?? currentTop) + details.delta.dy).clamp(
                  minTop,
                  maxTop,
                );
              });
            },
            onPanEnd: (_) {
              final cur = _left ?? currentLeft;
              final snapRight = cur + cardWidth / 2 >= media.size.width / 2;
              setState(() {
                _dragging = false;
                _left = snapRight ? maxLeft : minLeft;
              });
            },
            child: Material(
              color: Colors.transparent,
              elevation: 10,
              shadowColor: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              child: isVideo
                  ? _VideoFloatingCard(
                      width: cardWidth,
                      height: cardHeight,
                      coordinator: coordinator,
                      groupMembers: groupMembers,
                    )
                  : _AudioFloatingCard(
                      width: cardWidth,
                      height: cardHeight,
                      coordinator: coordinator,
                      groupMembers: groupMembers,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AudioFloatingCard extends StatelessWidget {
  const _AudioFloatingCard({
    required this.width,
    required this.height,
    required this.coordinator,
    this.groupMembers,
  });

  final double width;
  final double height;
  final LiveKitCallSessionCoordinator coordinator;
  final List<GroupMember>? groupMembers;

  @override
  Widget build(BuildContext context) {
    final args = coordinator.args!;
    final controller = coordinator.controller!;
    final isGroup = args.isGroupCall;
    final displayName =
        args.conversationTitle ?? args.callerName ?? args.title ?? '通话中';
    final avatarUrl =
        args.entryMode == CallEntryMode.outgoing
            ? args.peerAvatarUrl
            : args.callerAvatarUrl;
    final memberCount = _resolveParticipantCount(controller, args);
    final isConnected = controller.answered || controller.hasRemoteParticipant;
    final peerSeed = _resolvePeerSeed(args, displayName);

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isConnected
              ? const [Color(0xFFEAF2FF), Color(0xFFD6E6FF)]
              : const [Color(0xFFF6F9FF), Color(0xFFE4EEFF)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: coordinator.externalPhoneCallActive
              ? const Color(0xFFFFB020).withValues(alpha: 0.75)
              : isConnected
              ? const Color(0xFF246BFD).withValues(alpha: 0.45)
              : const Color(0xFF246BFD).withValues(alpha: 0.24),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24246BFD),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              _buildAvatar(
                isGroup: isGroup,
                displayName: displayName,
                avatarUrl: avatarUrl,
                peerSeed: peerSeed,
                groupId: args.groupId,
                members: groupMembers,
                size: 46,
              ),
              if (isGroup)
                Positioned(
                  right: -6,
                  top: -4,
                  child: _GroupCountBadge(count: memberCount),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _FloatingStatusText(
            coordinator: coordinator,
            isVideo: false,
            lightSurface: true,
          ),
        ],
      ),
    );
  }
}

class _VideoFloatingCard extends StatelessWidget {
  const _VideoFloatingCard({
    required this.width,
    required this.height,
    required this.coordinator,
    this.groupMembers,
  });

  final double width;
  final double height;
  final LiveKitCallSessionCoordinator coordinator;
  final List<GroupMember>? groupMembers;

  @override
  Widget build(BuildContext context) {
    final args = coordinator.args!;
    final controller = coordinator.controller!;
    final isGroup = args.isGroupCall;
    final displayName =
        args.conversationTitle ?? args.callerName ?? args.title ?? '视频通话';
    final avatarUrl =
        args.entryMode == CallEntryMode.outgoing
            ? args.peerAvatarUrl
            : args.callerAvatarUrl;
    final memberCount = _resolveParticipantCount(controller, args);
    final activeTrack = _pickPrimaryVideoTrack(controller);
    final peerSeed = _resolvePeerSeed(args, displayName);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF213B6B), Color(0xFF142442)],
          ),
          border: Border.all(
            color: coordinator.externalPhoneCallActive
                ? const Color(0xFFFFB020).withValues(alpha: 0.8)
                : const Color(0xFF79A7FF).withValues(alpha: 0.35),
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (activeTrack != null)
              VideoTrackRenderer(
                activeTrack,
                fit: VideoViewFit.cover,
              )
            else
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF244073), Color(0xFF162849)],
                  ),
                ),
                child: Center(
                  child: _buildAvatar(
                    isGroup: isGroup,
                    displayName: displayName,
                    avatarUrl: avatarUrl,
                    peerSeed: peerSeed,
                    groupId: args.groupId,
                    members: groupMembers,
                    size: 48,
                  ),
                ),
              ),
            if (isGroup)
              Positioned(
                top: 6,
                right: 6,
                child: _GroupCountBadge(count: memberCount),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0xD9101E38),
                    ],
                  ),
                ),
                child: _FloatingStatusText(coordinator: coordinator, isVideo: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Android 系统桌面画中画（PiP）专有视图
class _CallPipStage extends ConsumerWidget {
  const _CallPipStage({required this.coordinator});

  final LiveKitCallSessionCoordinator coordinator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = coordinator.args!;
    final controller = coordinator.controller!;
    final isVideo = args.callType == CallType.video;
    final isGroup = args.isGroupCall;
    final displayName =
        args.conversationTitle ?? args.callerName ?? args.title ?? '通话中';
    final avatarUrl =
        args.entryMode == CallEntryMode.outgoing
            ? args.peerAvatarUrl
            : args.callerAvatarUrl;
    final groupMembers = isGroup && args.groupId != null
        ? ref.watch(groupMembersFutureProvider(args.groupId!)).asData?.value
        : null;
    final activeTrack = isVideo ? _pickPrimaryVideoTrack(controller) : null;
    final memberCount = _resolveParticipantCount(controller, args);
    final peerSeed = _resolvePeerSeed(args, displayName);

    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF213B6B), Color(0xFF152646)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (activeTrack != null)
              VideoTrackRenderer(activeTrack, fit: VideoViewFit.cover)
            else
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildAvatar(
                          isGroup: isGroup,
                          displayName: displayName,
                          avatarUrl: avatarUrl,
                          peerSeed: peerSeed,
                          groupId: args.groupId,
                          members: groupMembers,
                          size: 52,
                        ),
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _FloatingStatusText(coordinator: coordinator, isVideo: false),
                      ],
                    ),
                  ),
                ),
              ),
            if (isVideo && isGroup)
              Positioned(
                top: 8,
                right: 8,
                child: _GroupCountBadge(count: memberCount),
              ),
            if (activeTrack != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  color: const Color(0xB8101E38),
                  child: _FloatingStatusText(coordinator: coordinator, isVideo: true),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatingStatusText extends StatelessWidget {
  const _FloatingStatusText({
    required this.coordinator,
    required this.isVideo,
    this.lightSurface = false,
  });

  final LiveKitCallSessionCoordinator coordinator;
  final bool isVideo;
  final bool lightSurface;

  @override
  Widget build(BuildContext context) {
    final controller = coordinator.controller!;
    if (coordinator.externalPhoneCallActive) {
      final amberColor = lightSurface
          ? const Color(0xFFD47B00)
          : const Color(0xFFFFB020);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.phone_paused_rounded, size: 12, color: amberColor),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              '系统通话中',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: amberColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    return ValueListenableBuilder<int>(
      valueListenable: controller.elapsedSecondsNotifier,
      builder: (context, elapsed, _) {
        final isConnected = controller.answered || controller.hasRemoteParticipant;
        final text = isConnected
            ? _formatDuration(elapsed)
            : (controller.reconnecting ? '重连中' : '等待接听');
        final color = lightSurface
            ? (isConnected ? const Color(0xFF246BFD) : const Color(0xFF335182))
            : (isConnected
                  ? const Color(0xFF79AFFF)
                  : (isVideo ? Colors.white : const Color(0xFFD6E4FF)));
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isVideo ? Icons.videocam_rounded : Icons.call_rounded,
              size: 12,
              color: color,
            ),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GroupCountBadge extends StatelessWidget {
  const _GroupCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xE6246BFD),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count人',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String _resolvePeerSeed(CallLaunchArgs args, String displayName) {
  if (args.isGroupCall) {
    return args.groupId ?? args.chatId;
  }
  final raw = args.entryMode == CallEntryMode.outgoing
      ? args.toUserId
      : (args.fromUserId ?? args.callerId);
  if (raw != null && raw.trim().isNotEmpty) {
    return raw.trim();
  }
  return displayName;
}

Widget _buildAvatar({
  required bool isGroup,
  required String displayName,
  required String? avatarUrl,
  required String peerSeed,
  required String? groupId,
  required List<GroupMember>? members,
  required double size,
}) {
  if (isGroup && members != null && members.isNotEmpty) {
    return GroupAvatarWidget.fromMembers(
      members: members
          .take(4)
          .map(
            (m) => GroupAvatarMember(
              userId: m.userId,
              name: m.nickname,
              avatarUrl: m.avatarUrl,
            ),
          )
          .toList(growable: false),
      size: size,
      borderRadius: 10,
    );
  }
  return AppAvatar(
    name: displayName,
    avatarUrl: isGroup ? null : avatarUrl,
    seed: isGroup ? (groupId ?? displayName) : peerSeed,
    size: size,
    borderRadius: 10,
    fontSize: (size * 0.36).clamp(12, 22).toDouble(),
    fontWeight: FontWeight.w600,
  );
}

int _resolveParticipantCount(
  dynamic controller,
  CallLaunchArgs args,
) {
  final room = controller.room as Room?;
  if (room != null) {
    return 1 + room.remoteParticipants.length;
  }
  return (args.inviteeIds.length + 1).clamp(2, 99);
}

VideoTrack? _pickPrimaryVideoTrack(dynamic controller) {
  final room = controller.room as Room?;
  if (room == null) return null;
  for (final remote in room.remoteParticipants.values) {
    for (final pub in remote.videoTrackPublications) {
      if (!pub.muted && pub.track is VideoTrack) {
        return pub.track as VideoTrack;
      }
    }
  }
  final local = room.localParticipant;
  if (local != null && controller.cameraEnabled == true) {
    for (final pub in local.videoTrackPublications) {
      if (!pub.muted && pub.track is VideoTrack) {
        return pub.track as VideoTrack;
      }
    }
  }
  return null;
}

String _formatDuration(int totalSeconds) {
  final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

class _PipEndedPlaceholder extends StatelessWidget {
  const _PipEndedPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF213B6B), Color(0xFF152646)],
          ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0x33246BFD),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0x6679A7FF),
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.call_end_rounded,
                      color: Color(0xFFD6E4FF),
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '通话已结束',
                    style: TextStyle(
                      color: Color(0xFFEAF2FF),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
