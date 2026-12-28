import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/network/network_monitor_service.dart';
import 'package:shengyu_ui_admin_im/core/websocket/im_socket_client.dart';
import 'package:shengyu_ui_admin_im/core/websocket/socket_state.dart';
import 'package:shengyu_ui_admin_im/core/widgets/network_status_notice_bar.dart';
import 'package:shengyu_ui_admin_im/l10n/generated/app_localizations.dart';

/// WebSocket 连接状态提示条（对标微信静默连接与防抖体验）
///
/// - connected / connecting / 中间态: 静默不显示（消除冷启动闪现）
/// - 无网络 (NetworkStatus.none): 让位给 NetworkStatusNoticeBar，不叠层双栏告警
/// - reconnectWaiting: 延迟 1.5 秒防抖后才展示，短时切网/恢复零闪烁，连上后立即消失
/// - disconnected: 仅在发生过断线/重连失败后展示点击重试
class ConnectionStatusNoticeBar extends ConsumerStatefulWidget {
  const ConnectionStatusNoticeBar({super.key});

  @override
  ConsumerState<ConnectionStatusNoticeBar> createState() =>
      _ConnectionStatusNoticeBarState();
}

class _ConnectionStatusNoticeBarState
    extends ConsumerState<ConnectionStatusNoticeBar> {
  // 对标微信：静默重连 4 秒内且首次重连不打扰用户，避免断网恢复/冷启动/切后台偶发闪现
  static const Duration _reconnectBannerDelay = Duration(milliseconds: 4000);

  Timer? _debounceTimer;
  bool _showReconnectBanner = false;
  bool _hasEverConnectedOrConnecting = false;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _syncStateForBanner(
    ImSocketConnectionState socketState,
    int reconnectAttempts,
    NetworkStatus networkStatus,
  ) {
    if (socketState == ImSocketConnectionState.connected ||
        socketState == ImSocketConnectionState.connecting ||
        socketState == ImSocketConnectionState.authenticating ||
        socketState == ImSocketConnectionState.reauthenticating) {
      _hasEverConnectedOrConnecting = true;
    }

    final shouldDebounceReconnect =
        socketState == ImSocketConnectionState.reconnectWaiting &&
        reconnectAttempts >= 2 &&
        networkStatus != NetworkStatus.none;

    if (!shouldDebounceReconnect) {
      _debounceTimer?.cancel();
      _debounceTimer = null;
      if (_showReconnectBanner) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _showReconnectBanner) {
            setState(() {
              _showReconnectBanner = false;
            });
          }
        });
      }
      return;
    }

    if (!_showReconnectBanner && _debounceTimer == null) {
      _debounceTimer = Timer(_reconnectBannerDelay, () {
        _debounceTimer = null;
        if (mounted) {
          setState(() {
            _showReconnectBanner = true;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final socketStateAsync = ref.watch(socketConnectionStateProvider);
    final reconnectAttemptsAsync = ref.watch(socketReconnectAttemptsProvider);
    final maxReconnectAttempts = ref.watch(socketMaxReconnectAttemptsProvider);
    final networkStatus = ref.watch(networkStatusProvider);

    return socketStateAsync.when(
      data: (socketState) {
        final reconnectAttempts = reconnectAttemptsAsync.value ?? 0;
        _syncStateForBanner(socketState, reconnectAttempts, networkStatus);
        if (networkStatus == NetworkStatus.none) {
          return const SizedBox.shrink();
        }
        return _buildByState(
          context,
          ref,
          socketState,
          reconnectAttempts,
          maxReconnectAttempts,
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildByState(
    BuildContext context,
    WidgetRef ref,
    ImSocketConnectionState state,
    int reconnectAttempts,
    int maxReconnectAttempts,
  ) {
    final strings = AppLocalizations.of(context);
    switch (state) {
      case ImSocketConnectionState.connected:
      case ImSocketConnectionState.connecting:
      case ImSocketConnectionState.probing:
      case ImSocketConnectionState.authenticating:
      case ImSocketConnectionState.reauthenticating:
      case ImSocketConnectionState.invalidated:
        return const SizedBox.shrink();

      case ImSocketConnectionState.reconnectWaiting:
        if (!_showReconnectBanner) {
          return const SizedBox.shrink();
        }
        return _buildNoticeBar(
          color: const Color(0xFFFFF3E0),
          textColor: const Color(0xFFE65100),
          icon: Icons.sync,
          message: '正在连接服务器...',
          isLoading: true,
        );

      case ImSocketConnectionState.disconnected:
        if (!_hasEverConnectedOrConnecting && reconnectAttempts == 0) {
          return const SizedBox.shrink();
        }
        return GestureDetector(
          onTap: () => ref.read(imSocketClientProvider).reconnect(force: true),
          child: _buildNoticeBar(
            color: const Color(0xFFFFEBEE),
            textColor: const Color(0xFFC62828),
            icon: Icons.cloud_off,
            message: strings.serverDisconnectedRetry,
            retryLabel: strings.retry,
            showRetryButton: true,
          ),
        );
    }
  }

  Widget _buildNoticeBar({
    required Color color,
    required Color textColor,
    required IconData icon,
    required String message,
    String? retryLabel,
    bool isLoading = false,
    bool showRetryButton = false,
  }) {
    return Container(
      height: 32,
      color: color,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                valueColor: AlwaysStoppedAnimation<Color>(textColor),
              ),
            )
          else
            Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(message, style: TextStyle(fontSize: 12, color: textColor)),
          if (showRetryButton) ...[
            const SizedBox(width: 8),
            Text(
              retryLabel ?? '',
              style: TextStyle(
                fontSize: 12,
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
