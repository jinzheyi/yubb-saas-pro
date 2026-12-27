import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/update/domain/app_update_info.dart';
import 'package:shengyu_ui_admin_im/features/update/presentation/providers/update_providers.dart';

class UpdateCheckBinding extends ConsumerStatefulWidget {
  const UpdateCheckBinding({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateCheckBinding> createState() => _UpdateCheckBindingState();
}

class _UpdateCheckBindingState extends ConsumerState<UpdateCheckBinding> {
  bool _checked = false;
  bool _dialogShowing = false;
  bool _downloading = false;
  double? _progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkOnce());
  }

  Future<void> _checkOnce() async {
    if (_checked || !mounted) return;
    _checked = true;
    try {
      final info = await ref.read(updateControllerProvider.notifier).check();
      if (!mounted || !info.hasUpdate) return;
      if (info.forceUpdate) {
        await _showUpdateDialog(info, force: true);
      } else if (info.promptStrategy?.toUpperCase() == 'NORMAL') {
        await _showUpdateDialog(info, force: false);
      }
    } catch (_) {
      // 启动检查失败不阻塞用户进入 App，关于页仍可手动重试。
    }
  }

  Future<void> _showUpdateDialog(
    AppUpdateInfo info, {
    required bool force,
  }) async {
    if (_dialogShowing) return;
    _dialogShowing = true;
    _downloading = false;
    _progress = null;
    await showDialog<void>(
      context: context,
      barrierDismissible: !force,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return PopScope(
              canPop: !force && !_downloading,
              child: AlertDialog(
                title: Text(
                  info.title?.trim().isNotEmpty == true
                      ? info.title!.trim()
                      : '发现新版本',
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      force
                          ? '当前版本过低，请更新到 ${info.versionName ?? '最新版本'} 后继续使用。'
                          : '发现新版本 ${info.versionName ?? ''}，建议立即更新以获得最新功能与修复。',
                      style: TextStyle(color: ThemeColors.textPrimary(context)),
                    ),
                    if (info.changelog?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      Text(
                        info.changelog!.trim(),
                        style: TextStyle(
                          color: ThemeColors.textSecondary(context),
                          height: 1.5,
                        ),
                      ),
                    ],
                    if (_progress != null) ...[
                      const SizedBox(height: 16),
                      LinearProgressIndicator(value: _progress),
                    ],
                  ],
                ),
                actions: [
                  if (!force)
                    TextButton(
                      onPressed: _downloading
                          ? null
                          : () => Navigator.of(dialogContext).pop(),
                      child: const Text('稍后更新'),
                    ),
                  FilledButton(
                    onPressed: _downloading
                        ? null
                        : () async {
                            setDialogState(() {
                              _downloading = true;
                              _progress = 0;
                            });
                            try {
                              await ref
                                  .read(updateControllerProvider.notifier)
                                  .install(
                                    info,
                                    onProgress: (received, total) {
                                      if (total <= 0) return;
                                      setDialogState(() {
                                        _progress = received / total;
                                      });
                                    },
                                  );
                            } catch (error) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(_errorText(error))),
                              );
                            } finally {
                              if (context.mounted) {
                                setDialogState(() {
                                  _downloading = false;
                                  _progress = null;
                                });
                              }
                            }
                          },
                    child: Text(_downloading ? '正在下载...' : '立即更新'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    _dialogShowing = false;
    _downloading = false;
    _progress = null;
  }

  String _errorText(Object error) {
    final text = error.toString();
    if (text.startsWith('StateError: ')) return text.substring(12);
    return '更新失败，请稍后重试';
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
