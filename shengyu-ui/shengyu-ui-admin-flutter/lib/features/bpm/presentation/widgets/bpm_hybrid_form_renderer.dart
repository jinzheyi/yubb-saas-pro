import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_refresh_service.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_form_engine.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/widgets/bpm_work_calendar_picker_sheet.dart';
import 'package:shengyu_ui_admin_im/features/profile/presentation/providers/profile_providers.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// 企业级 WebView 预热复用池（对标钉钉/飞书同源表单容器）：
///
/// 1. 维护全局复用的 `/bpm-mobile-render` WebView 实例，首次加载完成后常驻内存；
/// 2. 再次打开任意审批发起/详情页时直接复用已 `ready` 的引擎，通过 `postMessage` 注入新表单
///    Schema 与 Data，实现秒开；
/// 3. 释放时主动调用 `__BPM_HOST__.reset()` 清空上一张单据状态，杜绝残影；
/// 4. 预热或加载失败时立即感知并标记 `_loadFailed`，不让后续页面干等超时；
/// 5. 在单元测试（无 `WebViewPlatform`）时不激活平台实例。
class BpmHybridWebViewPool {
  BpmHybridWebViewPool._();
  static final BpmHybridWebViewPool instance = BpmHybridWebViewPool._();

  WebViewController? _controller;
  String? _loadedUrl;
  bool _bridgeReady = false;
  bool _loadFailed = false;
  String? _lastError;
  bool _inUse = false;
  int _prewarmRetryCount = 0;
  Timer? _prewarmRetryTimer;
  void Function(JavaScriptMessage msg)? _activeListener;
  void Function(String reason)? _activeErrorListener;

  bool get isReady => _bridgeReady && !_loadFailed && _controller != null;
  String? get lastError => _lastError;

  /// 在登录后或工作台空闲时提前预热一次（等待局域网域名解析完成，幂等、失败自动静默重试）
  void prewarm() {
    if (WebViewPlatform.instance == null) return;
    unawaited(
      AppConfig.ensureLocalHostResolved().then((_) {
        if (WebViewPlatform.instance == null) return;
        final targetUrl = '${AppConfig.webAppBaseUrl}/mobile-render.html';
        if (_controller != null && _loadedUrl == targetUrl && !_loadFailed) {
          return;
        }
        _prewarmRetryCount = 0;
        _create(targetUrl);
      }),
    );
  }

  WebViewController acquire({
    required String targetUrl,
    required void Function(JavaScriptMessage msg) onMessage,
    required void Function(String reason) onError,
  }) {
    // 若池中实例之前预热/加载失败，立即销毁重建，不让当前页面白等超时
    if (_controller != null && _loadFailed && !_inUse) {
      invalidate(_controller!);
    }

    if (_controller != null && _loadedUrl == targetUrl && !_inUse) {
      _activeListener = onMessage;
      _activeErrorListener = onError;
      _inUse = true;
      if (!_bridgeReady) {
        // 若此前预热已完成挂载但 ready 消息在无监听期间发出，主动探测 __BPM_HOST__
        unawaited(
          _controller!
              .runJavaScript(
                'if (window.__BPM_HOST__) { window.BpmFormBridge?.postMessage?.(JSON.stringify({type:"ready"})); }',
              )
              .catchError((_) {}),
        );
      }
      return _controller!;
    }

    if (_controller == null || _loadedUrl != targetUrl) {
      _activeListener = onMessage;
      _activeErrorListener = onError;
      _create(targetUrl);
      _inUse = true;
      return _controller!;
    }

    // 池中实例正被主表单占用（如详情页同时渲染节点子表单），创建独立实例（绝不覆盖主表单监听器）
    return _buildStandaloneController(
      targetUrl: targetUrl,
      onMessage: onMessage,
      onError: onError,
    );
  }

  void release(WebViewController controller) {
    if (identical(controller, _controller)) {
      _inUse = false;
      _activeListener = null;
      _activeErrorListener = null;
      if (_bridgeReady && !_loadFailed) {
        unawaited(
          controller
              .runJavaScript('window.__BPM_HOST__?.reset?.();')
              .catchError((_) {}),
        );
      }
    } else {
      unawaited(
        controller
            .runJavaScript('window.__BPM_HOST__?.reset?.();')
            .catchError((_) {}),
      );
    }
  }

  void invalidate(WebViewController controller) {
    if (identical(controller, _controller)) {
      _controller = null;
      _loadedUrl = null;
      _bridgeReady = false;
      _loadFailed = false;
      _lastError = null;
      _inUse = false;
      _activeListener = null;
      _activeErrorListener = null;
    }
  }

  /// 登出或切换租户时强制销毁全局复用的 WebView 池并清空缓存，防止跨账号/跨租户认证态与表单残影泄露
  void disposeAll() {
    _prewarmRetryTimer?.cancel();
    _prewarmRetryTimer = null;
    _prewarmRetryCount = 0;
    final ctrl = _controller;
    _controller = null;
    _loadedUrl = null;
    _bridgeReady = false;
    _loadFailed = false;
    _lastError = null;
    _inUse = false;
    _activeListener = null;
    _activeErrorListener = null;
    if (ctrl != null) {
      unawaited(ctrl.clearCache().catchError((_) {}));
      unawaited(ctrl.clearLocalStorage().catchError((_) {}));
    }
  }

  void _create(String targetUrl) {
    _bridgeReady = false;
    _loadFailed = false;
    _lastError = null;
    _loadedUrl = targetUrl;
    _controller = _buildStandaloneController(
      targetUrl: targetUrl,
      onMessage: (msg) {
        try {
          final parsed = jsonDecode(msg.message);
          if (parsed is Map && parsed['type'] == 'ready') {
            _bridgeReady = true;
            _loadFailed = false;
            _lastError = null;
            _prewarmRetryCount = 0;
            _prewarmRetryTimer?.cancel();
          }
        } catch (_) {}
        _activeListener?.call(msg);
      },
      onError: (reason) {
        _bridgeReady = false;
        _loadFailed = true;
        _lastError = reason;
        _activeErrorListener?.call(reason);
        if (!_inUse && _prewarmRetryCount < 2) {
          final delaySec = _prewarmRetryCount == 0 ? 3 : 8;
          _prewarmRetryCount++;
          _prewarmRetryTimer?.cancel();
          _prewarmRetryTimer = Timer(Duration(seconds: delaySec), () {
            if (!_inUse && _loadFailed) {
              _create(targetUrl);
            }
          });
        }
      },
    );
  }

  WebViewController _buildStandaloneController({
    required String targetUrl,
    required void Function(JavaScriptMessage msg) onMessage,
    void Function(String reason)? onError,
  }) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'BpmFormBridge',
        onMessageReceived: onMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            final reqUri = Uri.tryParse(req.url);
            final allowedUri = Uri.tryParse(targetUrl);
            if (reqUri == null) return NavigationDecision.prevent;
            if (reqUri.scheme == 'about' || reqUri.scheme == 'blob') {
              return NavigationDecision.navigate;
            }
            // 同源白名单拦截：禁止跳离应用自身域名，防止第三方页面访问特权通道 BpmFormBridge
            if (allowedUri != null &&
                reqUri.scheme == allowedUri.scheme &&
                reqUri.host == allowedUri.host &&
                reqUri.port == allowedUri.port) {
              return NavigationDecision.navigate;
            }
            debugPrint(
              '[BpmHybridForm] Blocked external navigation: ${req.url}',
            );
            return NavigationDecision.prevent;
          },
          onWebResourceError: (err) {
            if (err.isForMainFrame == true) {
              debugPrint(
                '[BpmHybridForm] WebView load error: ${err.description}',
              );
              onError?.call(
                err.description.isNotEmpty ? err.description : '页面加载失败',
              );
            }
          },
          onHttpError: (err) {
            final status = err.response?.statusCode ?? 0;
            final mainPath = Uri.tryParse(targetUrl)?.path ?? '';
            final reqPath = err.request?.uri.path ?? '';
            if (status >= 400 && (reqPath.isEmpty || reqPath == mainPath)) {
              onError?.call('HTTP $status');
            }
          },
        ),
      );
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      unawaited(
        platform.setOnShowFileSelector((params) async {
          try {
            final result = await FilePicker.platform.pickFiles(
              allowMultiple: params.mode == FileSelectorMode.openMultiple,
            );
            if (result == null) return const [];
            return result.files
                .where((f) => f.path != null && f.path!.isNotEmpty)
                .map((f) => Uri.file(f.path!).toString())
                .toList();
          } catch (e) {
            debugPrint('[BpmHybridForm] Android file selector error: $e');
            return const [];
          }
        }),
      );
    }
    return controller..loadRequest(Uri.parse(targetUrl));
  }
}

/// 同源 WebView 表单控制器：统一向发起页/详情页暴露表单校验与数据导出接口
class BpmHybridFormController {
  _BpmHybridFormRendererState? _state;

  bool get isWebViewActive => _state?._useWebViewActive ?? false;

  Future<({bool valid, String? message, Map<String, dynamic> formData})>
      validateAndExport() async {
    final st = _state;
    if (st == null) {
      return (
        valid: false,
        message: '表单尚未初始化，请稍候',
        formData: <String, dynamic>{},
      );
    }
    return st._validateAndExport();
  }

  Future<Map<String, dynamic>> exportData() async {
    final st = _state;
    if (st == null) return <String, dynamic>{};
    return st._exportData();
  }
}

/// 企业级「Flutter 原生审批壳 + WebView 同源表单引擎」渲染器（唯一表单渲染源，100% 对齐 Web 设计器能力）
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
    this.onFormDataChanged,
  });

  final String? formConfigJson;
  final Map<String, dynamic> formData;
  final BpmHybridFormController? controller;
  final bool readOnly;
  final dynamic fieldPermissions;
  final String? processInstanceId;
  final List<BpmHistoryRecord> historyRecords;
  final void Function(String key, dynamic value)? onChanged;
  final void Function(Map<String, dynamic> formData)? onFormDataChanged;

  @override
  ConsumerState<BpmHybridFormRenderer> createState() =>
      _BpmHybridFormRendererState();
}

class _BpmHybridFormRendererState extends ConsumerState<BpmHybridFormRenderer> {
  static const Duration _bootTimeoutDuration = Duration(seconds: 12);

  WebViewController? _webController;
  String? _loadError;
  bool _bridgeReady = false;
  double _contentHeight = 240;
  Timer? _bootTimeout;
  Brightness? _lastBrightness;
  int _reqSeq = 0;
  final Map<
      String,
      Completer<
          ({
            bool valid,
            String? message,
            Map<String, dynamic> formData,
          })>> _pendingValidations = {};

  bool get _hasSchema => widget.formConfigJson?.trim().isNotEmpty ?? false;

  bool get _canUseWebView => WebViewPlatform.instance != null && _hasSchema;

  bool get _useWebViewActive =>
      _canUseWebView && _bridgeReady && _loadError == null;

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
        oldWidget.fieldPermissions != widget.fieldPermissions ||
        oldWidget.processInstanceId != widget.processInstanceId) {
      if (_useWebViewActive) {
        unawaited(_pushInitPayload());
      } else if (_webController == null && _canUseWebView && _loadError == null) {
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
    final ctrl = _webController;
    if (ctrl != null) {
      BpmHybridWebViewPool.instance.release(ctrl);
      _webController = null;
    }
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    super.dispose();
  }

  void _initWebViewIfNeeded() {
    if (!_canUseWebView || _webController != null) return;
    _loadError = null;
    final url = '${AppConfig.webAppBaseUrl}/mobile-render.html';
    final ctrl = BpmHybridWebViewPool.instance.acquire(
      targetUrl: url,
      onMessage: _onBridgeMessage,
      onError: (reason) {
        if (!mounted) return;
        _bootTimeout?.cancel();
        final current = _webController;
        if (current != null) {
          BpmHybridWebViewPool.instance.invalidate(current);
          _webController = null;
        }
        setState(() {
          _bridgeReady = false;
          _loadError = reason;
        });
      },
    );
    _webController = ctrl;

    // 池中 WebView 已预热完成：跳过 loading 与超时，立即推送当前表单数据实现秒开
    if (BpmHybridWebViewPool.instance.isReady &&
        identical(ctrl, BpmHybridWebViewPool.instance._controller)) {
      _bridgeReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_pushInitPayload());
        }
      });
      return;
    }

    _bootTimeout?.cancel();
    _bootTimeout = Timer(_bootTimeoutDuration, () {
      if (mounted && !_bridgeReady) {
        debugPrint('[BpmHybridForm] WebView boot timeout ($url)');
        final current = _webController;
        if (current != null) {
          BpmHybridWebViewPool.instance.invalidate(current);
          _webController = null;
        }
        setState(() {
          _loadError = '表单引擎加载超时，请检查网络或服务地址';
        });
      }
    });
  }

  void _retryLoad() {
    _bootTimeout?.cancel();
    final current = _webController;
    if (current != null) {
      BpmHybridWebViewPool.instance.invalidate(current);
      _webController = null;
    }
    setState(() {
      _bridgeReady = false;
      _loadError = null;
    });
    _initWebViewIfNeeded();
  }

  void _onBridgeMessage(JavaScriptMessage msg) {
    if (!mounted) return;
    try {
      final data = jsonDecode(msg.message);
      if (data is! Map) return;
      final type = data['type']?.toString() ?? '';
      if (type == 'ready') {
        _bootTimeout?.cancel();
        if (!_bridgeReady || _loadError != null) {
          setState(() {
            _bridgeReady = true;
            _loadError = null;
          });
        }
        unawaited(_pushInitPayload());
      } else if (type == 'height') {
        final h = (data['height'] as num?)?.toDouble();
        if (h != null && h > 40) {
          final clamped = h.clamp(120.0, 50000.0);
          if ((clamped - _contentHeight).abs() > 4) {
            setState(() => _contentHeight = clamped);
          }
        }
      } else if (type == 'fieldChange') {
        if (data['formData'] is Map) {
          widget.onFormDataChanged?.call(
            Map<String, dynamic>.from(data['formData'] as Map),
          );
        }
      } else if (type == 'inputFocus') {
        if (mounted) {
          unawaited(
            Scrollable.ensureVisible(
              context,
              alignment: 0.2,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            ),
          );
        }
      } else if (type == 'initError') {
        _bootTimeout?.cancel();
        setState(() {
          _loadError = data['message']?.toString() ?? '表单初始化失败';
        });
      } else if (type == 'authError') {
        unawaited(_handleAuthError(data['message']?.toString()));
      } else if (type == 'pickDateTime') {
        unawaited(_handlePickDateTime(Map<String, dynamic>.from(data)));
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

  Future<void> _handlePickDateTime(Map<String, dynamic> data) async {
    final reqId = data['reqId']?.toString() ?? '';
    final ctrl = _webController;
    if (reqId.isEmpty || ctrl == null || !mounted) return;
    final mode = (data['mode'] ?? 'date').toString();
    final title = data['title']?.toString();
    final showWorkCalendar = data['linkWorkCalendar'] != false;
    final picked = await BpmWorkCalendarPickerSheet.show(
      context,
      mode: mode,
      initialValue: data['value'],
      title: title,
      showWorkCalendar: showWorkCalendar,
    );
    if (!mounted) return;
    try {
      await ctrl.runJavaScript(
        'window.__BPM_HOST__ && window.__BPM_HOST__.resolveDateTimePick && window.__BPM_HOST__.resolveDateTimePick(${jsonEncode(reqId)}, ${jsonEncode(picked)});',
      );
    } catch (e) {
      debugPrint('[BpmHybridForm] resolveDateTimePick error: $e');
    }
  }

  bool _refreshingAuth = false;

  Future<void> _handleAuthError(String? message) async {
    if (_refreshingAuth || !mounted) return;
    _refreshingAuth = true;
    try {
      await ref.read(refreshTokenCoordinatorProvider).refresh(
            () => ref.read(authRefreshServiceProvider).refreshCurrentSession(),
          );
      if (mounted && _useWebViewActive) {
        // 仅轻量刷新内存态 Token，绝不重调 init() 重置表单丢失用户输入
        await _pushAuthUpdate();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message ?? '登录状态已过期，请重新登录'),
          ),
        );
      }
    } finally {
      _refreshingAuth = false;
    }
  }

  Future<void> _pushAuthUpdate() async {
    final ctrl = _webController;
    if (ctrl == null || !mounted) return;
    final session = await ref.read(tokenStorageProvider).readSession();
    if (!mounted) return;
    final authPayload = <String, dynamic>{
      'apiBaseUrl': AppConfig.apiBaseUrl,
      'accessToken': session?.accessToken ?? '',
      if (session?.tenantId != null) 'tenantId': session!.tenantId.toString(),
      'userId': session?.userId ?? '',
    };
    try {
      await ctrl.runJavaScript(
        'window.__BPM_HOST__ && window.__BPM_HOST__.updateAuth && window.__BPM_HOST__.updateAuth(${jsonEncode(authPayload)});',
      );
    } catch (e) {
      debugPrint('[BpmHybridForm] updateAuth error: $e');
    }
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
        valid: false,
        message: _loadError ?? '表单尚未加载完成，请稍候或重试',
        formData: Map<String, dynamic>.from(widget.formData),
      );
    }
    final reqId = 'v_${++_reqSeq}';
    final completer = Completer<
        ({bool valid, String? message, Map<String, dynamic> formData})>();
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
        'JSON.stringify(window.__BPM_HOST__ ? window.__BPM_HOST__.exportData() : {})',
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
    final s = raw.toString().trim();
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
    if (!_hasSchema) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            '暂无表单内容',
            style: TextStyle(
              fontSize: 13.5,
              color: ThemeColors.textSecondary(context),
            ),
          ),
        ),
      );
    }

    if (WebViewPlatform.instance == null) {
      return _buildNativeReadOnlyFallback(
        context,
        headerNotice: '当前环境不支持 WebView，已切换为只读降级视图',
      );
    }

    if (_loadError != null) {
      return _buildNativeReadOnlyFallback(
        context,
        headerNotice: '表单引擎加载失败（${_loadError!}），已切换为只读降级视图',
        onRetry: _retryLoad,
      );
    }

    return Stack(
      children: [
        // 保持真实可用视口高度，确保 Android/iOS WebView 排版与 ResizeObserver 正常测量
        SizedBox(
          height: _bridgeReady ? _contentHeight : 220,
          child: Opacity(
            opacity: _bridgeReady ? 1 : 0.01,
            child: _webController == null
                ? const SizedBox.shrink()
                : WebViewWidget(
                    controller: _webController!,
                    gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                      Factory<HorizontalDragGestureRecognizer>(
                        () => HorizontalDragGestureRecognizer(),
                      ),
                    },
                  ),
          ),
        ),
        if (!_bridgeReady)
          Positioned.fill(
            child: Container(
              color: ThemeColors.surface(context),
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
          ),
      ],
    );
  }

  Widget _buildNativeReadOnlyFallback(
    BuildContext context, {
    required String headerNotice,
    VoidCallback? onRetry,
  }) {
    final permMap = BpmFieldPermissionResolver.parse(widget.fieldPermissions);
    final items = _extractFallbackFields(permMap);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ThemeColors.surfaceDim(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: ThemeColors.divider(context).withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: ThemeColors.textSecondary(context),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  headerNotice,
                  style: TextStyle(
                    fontSize: 12,
                    color: ThemeColors.textSecondary(context),
                  ),
                ),
              ),
              if (onRetry != null)
                TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 15),
                  label: const Text('重试'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
            ],
          ),
          if (items.isEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '暂无可展示的表单字段数据',
              style: TextStyle(
                fontSize: 13,
                color: ThemeColors.textSecondary(context),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            for (final entry in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 108,
                      child: Text(
                        entry.label,
                        style: TextStyle(
                          fontSize: 13,
                          color: ThemeColors.textSecondary(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: ThemeColors.textPrimary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  List<({String label, String value})> _extractFallbackFields(
    Map<String, BpmFieldAccess> permMap,
  ) {
    final result = <({String label, String value})>[];
    final seenKeys = <String>{};

    void visitNode(dynamic node) {
      if (node is List) {
        for (final item in node) {
          visitNode(item);
        }
        return;
      }
      if (node is! Map) return;
      final key = (node['key'] ?? node['id'] ?? '').toString().trim();
      final label = (node['label'] ?? node['name'] ?? key).toString().trim();
      final type = (node['type'] ?? '').toString().trim();
      const layoutTypes = {'grid', 'col', 'tabs', 'tabsCol', 'collapse', 'collapseCol', 'inline'};
      if (key.isNotEmpty && !layoutTypes.contains(type) && seenKeys.add(key)) {
        final access = permMap[key] ?? permMap[node['id']?.toString() ?? ''];
        if (access != BpmFieldAccess.hidden) {
          final rawVal = widget.formData[key];
          final formatted = _formatFallbackValue(rawVal, access);
          result.add((label: label.isNotEmpty ? label : key, value: formatted));
        }
      }
      for (final childKey in const ['list', 'fields', 'columns', 'rows', 'children']) {
        if (node[childKey] != null) {
          visitNode(node[childKey]);
        }
      }
    }

    final rawSchema = widget.formConfigJson?.trim() ?? '';
    if (rawSchema.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSchema);
        if (decoded is Map && decoded['formStructure'] != null) {
          visitNode(decoded['formStructure']);
        } else {
          visitNode(decoded);
        }
      } catch (_) {}
    }

    if (result.isEmpty && widget.formData.isNotEmpty) {
      widget.formData.forEach((k, v) {
        final access = permMap[k];
        if (access == BpmFieldAccess.hidden) return;
        result.add((label: k, value: _formatFallbackValue(v, access)));
      });
    }
    return result;
  }

  String _formatFallbackValue(dynamic raw, BpmFieldAccess? access) {
    if (raw == null) return '-';
    final str = raw is List || raw is Map ? jsonEncode(raw) : raw.toString();
    if (str.trim().isEmpty) return '-';
    if (access == BpmFieldAccess.masked) {
      return BpmFieldPermissionResolver.maskValue(str);
    }
    return str;
  }
}
