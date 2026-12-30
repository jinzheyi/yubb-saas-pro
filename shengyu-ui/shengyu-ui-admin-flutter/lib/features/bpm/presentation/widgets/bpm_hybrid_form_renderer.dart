import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_dynamic_form.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/providers/profile_providers.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// 混合同源表单控制器：统一向发起页/详情页暴露表单校验与数据导出接口
class BpmHybridFormController {
  _BpmHybridFormRendererState? _state;

  bool get isWebViewActive => _state?._useWebViewActive ?? false;

  Future<({bool valid, String? message, Map<String, dynamic> formData})>
      validateAndExport() async {
    final st = _state;
    if (st == null) {
      return (valid: true, message: null, formData: <String, dynamic>{});
    }
    return st._validateAndExport();
  }

  Future<Map<String, dynamic>> exportData() async {
    final st = _state;
    if (st == null) return <String, dynamic>{};
    return st._exportData();
  }
}

/// 大厂规范级「Flutter 原生审批壳 + WebView 同源表单引擎 + 原生 BpmDynamicForm 降级兜底」渲染器
///
/// 1. 在真机运行时优先加载同源 Vue3 `/bpm-mobile-render`，实现 100% Web 表单设计器能力对齐；
/// 2. 在无 WebView 环境（如单元测试）或 H5 不可达/加载超时时自动无缝降级为原生 `BpmDynamicForm`。
class BpmHybridFormRenderer extends ConsumerStatefulWidget {
  const BpmHybridFormRenderer({
    super.key,
    required this.formConfigJson,
    required this.formData,
    this.controller,
    this.readOnly = false,
    this.fieldPermissions,
    this.processInstanceId,
    this.historyRecords = const [],
    this.onChanged,
  });

  final String? formConfigJson;
  final Map<String, dynamic> formData;
  final BpmHybridFormController? controller;
  final bool readOnly;
  final dynamic fieldPermissions;
  final String? processInstanceId;
  final List<BpmHistoryRecord> historyRecords;
  final void Function(String key, dynamic value)? onChanged;

  @override
  ConsumerState<BpmHybridFormRenderer> createState() =>
      _BpmHybridFormRendererState();
}

class _BpmHybridFormRendererState extends ConsumerState<BpmHybridFormRenderer> {
  WebViewController? _webController;
  bool _fallbackToNative = false;
  bool _bridgeReady = false;
  double _contentHeight = 260;
  Timer? _bootTimeout;
  Brightness? _lastBrightness;
  int _reqSeq = 0;
  final Map<String, Completer<({bool valid, String? message, Map<String, dynamic> formData})>>
      _pendingValidations = {};

  bool get _canAttemptWebView =>
      !_fallbackToNative &&
      WebViewPlatform.instance != null &&
      (widget.formConfigJson?.trim().isNotEmpty ?? false);

  bool get _useWebViewActive => _canAttemptWebView && _bridgeReady;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _initWebViewIfNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (_lastBrightness != null &&
        _lastBrightness != brightness &&
        _useWebViewActive) {
      final theme = brightness == Brightness.dark ? 'dark' : 'light';
      unawaited(
        _webController?.runJavaScript(
          'window.__BPM_HOST__?.setTheme?.(${jsonEncode(theme)});',
        ),
      );
    }
    _lastBrightness = brightness;
  }

  @override
  void didUpdateWidget(covariant BpmHybridFormRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
    }
    if (oldWidget.formConfigJson != widget.formConfigJson ||
        oldWidget.readOnly != widget.readOnly ||
        oldWidget.processInstanceId != widget.processInstanceId) {
      if (_useWebViewActive) {
        unawaited(_pushInitPayload());
      } else if (_webController == null && _canAttemptWebView) {
        _initWebViewIfNeeded();
      }
    }
  }

  @override
  void dispose() {
    _bootTimeout?.cancel();
    for (final c in _pendingValidations.values) {
      if (!c.isCompleted) {
        c.complete((
          valid: false,
          message: '表单已关闭',
          formData: <String, dynamic>{},
        ));
      }
    }
    _pendingValidations.clear();
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    super.dispose();
  }

  void _initWebViewIfNeeded() {
    if (!_canAttemptWebView || _webController != null) return;
    _bootTimeout?.cancel();
    _bootTimeout = Timer(const Duration(seconds: 7), () {
      if (mounted && !_bridgeReady) {
        debugPrint('[BpmHybridForm] WebView boot timeout, fallback to native');
        setState(() => _fallbackToNative = true);
      }
    });

    final url = '${AppConfig.webAppBaseUrl}/bpm-mobile-render';
    final ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'BpmFormBridge',
        onMessageReceived: _onBridgeMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (err) {
            if (err.isForMainFrame == true && mounted && !_bridgeReady) {
              debugPrint(
                '[BpmHybridForm] WebView load error: ${err.description}',
              );
              _bootTimeout?.cancel();
              setState(() => _fallbackToNative = true);
            }
          },
          onHttpError: (err) {
            if ((err.response?.statusCode ?? 0) >= 400 &&
                mounted &&
                !_bridgeReady) {
              _bootTimeout?.cancel();
              setState(() => _fallbackToNative = true);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(url));

    _webController = ctrl;
  }

  void _onBridgeMessage(JavaScriptMessage msg) {
    if (!mounted) return;
    try {
      final data = jsonDecode(msg.message);
      if (data is! Map) return;
      final type = data['type']?.toString() ?? '';
      if (type == 'ready') {
        _bootTimeout?.cancel();
        if (!_bridgeReady) {
          setState(() => _bridgeReady = true);
        }
        unawaited(_pushInitPayload());
      } else if (type == 'height') {
        final h = (data['height'] as num?)?.toDouble();
        if (h != null && h > 40) {
          final clamped = h.clamp(460.0, 8000.0);
          if ((clamped - _contentHeight).abs() > 4) {
            setState(() => _contentHeight = clamped);
          }
        }
      } else if (type == 'validateResult') {
        final reqId = data['reqId']?.toString() ?? '';
        final c = _pendingValidations.remove(reqId);
        if (c != null && !c.isCompleted) {
          final valid = data['valid'] == true;
          final msg = data['message']?.toString();
          final formData = data['formData'] is Map
              ? Map<String, dynamic>.from(data['formData'] as Map)
              : Map<String, dynamic>.from(widget.formData);
          c.complete((valid: valid, message: msg, formData: formData));
        }
      }
    } catch (_) {}
  }

  Future<void> _pushInitPayload() async {
    final ctrl = _webController;
    if (ctrl == null || !mounted) return;
    final session = await ref.read(tokenStorageProvider).readSession();
    final profile = ref.read(currentUserProfileProvider).valueOrNull;
    if (!mounted) return;

    final theme =
        Theme.of(context).brightness == Brightness.dark ? 'dark' : 'light';
    final payload = <String, dynamic>{
      'apiBaseUrl': AppConfig.apiBaseUrl,
      'accessToken': session?.accessToken ?? '',
      'refreshToken': session?.refreshToken ?? '',
      if (session?.tenantId != null) 'tenantId': session!.tenantId.toString(),
      'userId': session?.userId ?? '',
      if (profile != null)
        'userInfo': {
          'id': profile.userId,
          'nickname': profile.nickname,
          'deptName': profile.departmentName,
          'postName': profile.postName,
          'mobile': profile.mobile,
          'avatar': profile.avatarUrl,
        },
      'formConfigJson': widget.formConfigJson,
      'formData': widget.formData,
      'fieldPermissions': widget.fieldPermissions ?? const [],
      'readOnly': widget.readOnly,
      'processInstanceId': widget.processInstanceId,
      'historyRecords': widget.historyRecords
          .map(
            (r) => {
              'nodeName': r.nodeName,
              'operatorName': r.operatorName,
              'operateTime': r.operateTime,
              'opinion': r.opinion,
              'signatureUrl': r.signatureUrl,
            },
          )
          .toList(),
      'theme': theme,
    };

    try {
      await ctrl.runJavaScript(
        'window.__BPM_HOST__?.init?.(${jsonEncode(payload)});',
      );
    } catch (e) {
      debugPrint('[BpmHybridForm] pushInitPayload failed: $e');
    }
  }

  Future<({bool valid, String? message, Map<String, dynamic> formData})>
      _validateAndExport() async {
    if (!_useWebViewActive || _webController == null) {
      return (
        valid: true,
        message: null,
        formData: Map<String, dynamic>.from(widget.formData),
      );
    }
    final reqId = 'v_${++_reqSeq}';
    final completer =
        Completer<({bool valid, String? message, Map<String, dynamic> formData})>();
    _pendingValidations[reqId] = completer;
    try {
      await _webController!.runJavaScript(
        'window.__BPM_HOST__?.validateAndExportAsync?.(${jsonEncode(reqId)});',
      );
      return await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          _pendingValidations.remove(reqId);
          return (
            valid: false,
            message: '表单校验超时，请重试',
            formData: Map<String, dynamic>.from(widget.formData),
          );
        },
      );
    } catch (e) {
      _pendingValidations.remove(reqId);
      debugPrint('[BpmHybridForm] validateAndExport error: $e');
      return (
        valid: false,
        message: '表单校验异常：$e',
        formData: Map<String, dynamic>.from(widget.formData),
      );
    }
  }

  Future<Map<String, dynamic>> _exportData() async {
    if (!_useWebViewActive || _webController == null) {
      return Map<String, dynamic>.from(widget.formData);
    }
    try {
      final raw = await _webController!.runJavaScriptReturningResult(
        'window.__BPM_HOST__ ? window.__BPM_HOST__.exportData() : {}',
      );
      final parsed = _decodeJsResult(raw);
      if (parsed is Map && parsed['formData'] is Map) {
        return Map<String, dynamic>.from(parsed['formData'] as Map);
      }
    } catch (e) {
      debugPrint('[BpmHybridForm] exportData error: $e');
    }
    return Map<String, dynamic>.from(widget.formData);
  }

  dynamic _decodeJsResult(Object? raw) {
    if (raw == null) return null;
    if (raw is Map || raw is List) return raw;
    var s = raw.toString().trim();
    if (s.isEmpty || s == 'null' || s == 'undefined') return null;
    try {
      final first = jsonDecode(s);
      if (first is String) {
        return jsonDecode(first);
      }
      return first;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canAttemptWebView) {
      return BpmDynamicForm(
        formConfigJson: widget.formConfigJson,
        formData: widget.formData,
        readOnly: widget.readOnly,
        fieldPermissions: widget.fieldPermissions,
        processInstanceId: widget.processInstanceId,
        historyRecords: widget.historyRecords,
        onChanged: widget.onChanged,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!_bridgeReady)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final w in const [0.42, 0.95, 0.78, 0.92])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FractionallySizedBox(
                      widthFactor: w,
                      child: Container(
                        height: 18,
                        decoration: BoxDecoration(
                          color: ThemeColors.divider(context)
                              .withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(
          height: _bridgeReady ? _contentHeight : 1,
          child: Opacity(
            opacity: _bridgeReady ? 1 : 0,
            child: WebViewWidget(
              controller: _webController!,
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<HorizontalDragGestureRecognizer>(
                  () => HorizontalDragGestureRecognizer(),
                ),
              },
            ),
          ),
        ),
      ],
    );
  }
}
