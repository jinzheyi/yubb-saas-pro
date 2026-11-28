import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/app_icon.dart';

/// 录音浮层高频状态数据（用于 ValueNotifier 局部刷新）
class ChatRecordingHudState {
  const ChatRecordingHudState({
    this.elapsedMs = 0,
    this.amplitude = -160,
    this.isCancelReady = false,
  });

  final int elapsedMs;
  final double amplitude;
  final bool isCancelReady;

  ChatRecordingHudState copyWith({
    int? elapsedMs,
    double? amplitude,
    bool? isCancelReady,
  }) {
    return ChatRecordingHudState(
      elapsedMs: elapsedMs ?? this.elapsedMs,
      amplitude: amplitude ?? this.amplitude,
      isCancelReady: isCancelReady ?? this.isCancelReady,
    );
  }
}

/// 录音中浮层遮罩组件
///
/// 独立为组件并结合 RepaintBoundary，避免高频振幅和计时器刷新波及整个聊天页面
class ChatRecordingOverlay extends StatelessWidget {
  const ChatRecordingOverlay({
    super.key,
    required this.recordingElapsedMs,
    required this.recordingAmplitude,
    required this.isCancelReady,
  });

  final int recordingElapsedMs;
  final double recordingAmplitude;
  final bool isCancelReady;

  double _barHeight(int index) {
    final base = ((recordingAmplitude + 160) / 160).clamp(0.0, 1.0);
    final value = 6 + ((index + 1) * 3) + base * 12;
    return value < 6 ? 6 : value;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final elapsed = Duration(milliseconds: recordingElapsedMs);
    final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    final bars = List<int>.generate(5, (index) => index);

    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: ColoredBox(
            color: Colors.transparent,
            child: Center(
              child: Container(
                width: 164,
                height: 172,
                decoration: BoxDecoration(
                  color: isCancelReady
                      ? const Color(0xCCF54A45)
                      : const Color(0xB3000000),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(
                      isCancelReady ? AppIconKind.delete : AppIconKind.mic,
                      color: Colors.white,
                      size: 60,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$minutes:$seconds / 01:00',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isCancelReady
                            ? const Color(0xFFFFE58F)
                            : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!isCancelReady)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final bar in bars)
                            Container(
                              width: 4,
                              height: _barHeight(bar),
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F6FA),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
                    if (!isCancelReady) const SizedBox(height: 10),
                    Text(
                      isCancelReady
                          ? strings.chatRecordingReleaseToCancelShort
                          : strings.chatRecordingSlideToCancel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
