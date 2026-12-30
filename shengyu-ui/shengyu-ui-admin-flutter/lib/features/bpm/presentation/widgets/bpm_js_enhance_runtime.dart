import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// 通用表单 JS 增强运行时（基于 WebView 原生 V8/WKWebView 执行 `onFormLoad` / `onFieldChange` / `beforeSubmit`）
///
/// 与 Web 端 `use-form-enhance` 暴露完全一致的 `ctx` API：
/// - `ctx.getValue(key)` / `ctx.setValue(key, val)`
/// - `ctx.getSubformRows(subKey)` / `ctx.getRowValue(subKey, rowIdx, colKey)` / `ctx.setRowValue(subKey, rowIdx, colKey, val)`
/// - `ctx.setRowCellState(subKey, rowIdx, colKey, state)`
/// - `await ctx.callDataSource(dsCode, params)`
/// - `ctx.message.info/warning/success/error(msg)`
class BpmJsEnhanceRuntime {
  BpmJsEnhanceRuntime({
    required this.onSetValue,
    required this.onSetRowValue,
    required this.onSetRowCellState,
    required this.onCallDataSource,
    required this.onMessage,
  });

  final void Function(String key, dynamic value) onSetValue;
  final void Function(String subformKey, int rowIndex, String colKey, dynamic value)
      onSetRowValue;
  final void Function(
    String subformKey,
    int rowIndex,
    String colKey,
    Map<String, dynamic> state,
  ) onSetRowCellState;
  final Future<dynamic> Function(String dsCode, Map<String, dynamic> params)
      onCallDataSource;
  final void Function(String level, String text) onMessage;

  WebViewController? _controller;
  bool _ready = false;
  bool _disposed = false;
  int _seq = 0;
  final Map<String, Completer<dynamic>> _pendingCalls = {};
  final List<Future<void> Function()> _readyQueue = [];

  bool get isSupported => WebViewPlatform.instance != null;

  void initIfNeeded() {
    if (_controller != null || !isSupported || _disposed) return;
    final ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'BpmBridge',
        onMessageReceived: _handleBridgeMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (_disposed) return;
            _ready = true;
            final queued = List<Future<void> Function()>.from(_readyQueue);
            _readyQueue.clear();
            for (final fn in queued) {
              unawaited(fn());
            }
          },
        ),
      )
      ..loadHtmlString(_bootstrapHtml);
    _controller = ctrl;
  }

  Widget buildHostWidget() {
    if (_controller == null) return const SizedBox.shrink();
    // 1x1 透明占位确保 Android/iOS PlatformView 正常挂载并执行 JS
    return SizedBox(
      width: 1,
      height: 1,
      child: IgnorePointer(
        child: Opacity(
          opacity: 0,
          child: WebViewWidget(controller: _controller!),
        ),
      ),
    );
  }

  Future<dynamic> execute({
    required String script,
    required Map<String, dynamic> formData,
    String? fieldKey,
    int? rowIndex,
  }) async {
    if (_disposed || script.trim().isEmpty || !isSupported) return null;
    initIfNeeded();
    if (!_ready) {
      final c = Completer<dynamic>();
      _readyQueue.add(() async {
        try {
          final res = await execute(
            script: script,
            formData: formData,
            fieldKey: fieldKey,
            rowIndex: rowIndex,
          );
          if (!c.isCompleted) c.complete(res);
        } catch (e) {
          if (!c.isCompleted) c.completeError(e);
        }
      });
      return c.future;
    }

    final callId = 'c_${++_seq}';
    final completer = Completer<dynamic>();
    _pendingCalls[callId] = completer;

    final payload = jsonEncode({
      'callId': callId,
      'script': script,
      'formData': formData,
      'fieldKey': fieldKey,
      'rowIndex': rowIndex,
    });

    try {
      await _controller!.runJavaScript('window.__bpmExec($payload);');
    } catch (e) {
      _pendingCalls.remove(callId);
      if (!completer.isCompleted) completer.completeError(e);
    }
    return completer.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        _pendingCalls.remove(callId);
        return null;
      },
    );
  }

  void _handleBridgeMessage(JavaScriptMessage msg) {
    if (_disposed) return;
    try {
      final data = jsonDecode(msg.message);
      if (data is! Map) return;
      final type = data['type']?.toString() ?? '';
      switch (type) {
        case 'setValue':
          onSetValue(data['key']?.toString() ?? '', data['value']);
          break;
        case 'setRowValue':
          onSetRowValue(
            data['subformKey']?.toString() ?? '',
            (data['rowIndex'] as num?)?.toInt() ?? 0,
            data['colKey']?.toString() ?? '',
            data['value'],
          );
          break;
        case 'setRowCellState':
          final rawState = data['state'];
          onSetRowCellState(
            data['subformKey']?.toString() ?? '',
            (data['rowIndex'] as num?)?.toInt() ?? 0,
            data['colKey']?.toString() ?? '',
            rawState is Map
                ? Map<String, dynamic>.from(rawState)
                : const <String, dynamic>{},
          );
          break;
        case 'message':
          onMessage(
            data['level']?.toString() ?? 'info',
            data['text']?.toString() ?? '',
          );
          break;
        case 'callDataSource':
          final reqId = data['reqId']?.toString() ?? '';
          final dsCode = data['dsCode']?.toString() ?? '';
          final rawParams = data['params'];
          final params = rawParams is Map
              ? Map<String, dynamic>.from(rawParams)
              : const <String, dynamic>{};
          unawaited(_dispatchDataSource(reqId, dsCode, params));
          break;
        case 'done':
          final callId = data['callId']?.toString() ?? '';
          final c = _pendingCalls.remove(callId);
          if (c != null && !c.isCompleted) {
            c.complete(data['result']);
          }
          break;
        case 'error':
          final callId = data['callId']?.toString() ?? '';
          final c = _pendingCalls.remove(callId);
          if (c != null && !c.isCompleted) {
            c.complete(null);
          }
          break;
      }
    } catch (_) {}
  }

  Future<void> _dispatchDataSource(
    String reqId,
    String dsCode,
    Map<String, dynamic> params,
  ) async {
    try {
      final res = await onCallDataSource(dsCode, params);
      if (_disposed || _controller == null) return;
      final resJson = jsonEncode(res);
      await _controller!.runJavaScript(
        'window.__bpmResolveDs(${jsonEncode(reqId)}, true, $resJson);',
      );
    } catch (e) {
      if (_disposed || _controller == null) return;
      await _controller!.runJavaScript(
        'window.__bpmResolveDs(${jsonEncode(reqId)}, false, ${jsonEncode(e.toString())});',
      );
    }
  }

  void dispose() {
    _disposed = true;
    for (final c in _pendingCalls.values) {
      if (!c.isCompleted) c.complete(null);
    }
    _pendingCalls.clear();
    _readyQueue.clear();
    _controller = null;
  }

  static const String _bootstrapHtml = '''<!DOCTYPE html>
<html><head><meta charset="utf-8"></head><body>
<script>
(function() {
  var dsResolvers = {};
  var dsSeq = 0;
  function post(obj) {
    if (window.BpmBridge && window.BpmBridge.postMessage) {
      window.BpmBridge.postMessage(JSON.stringify(obj));
    }
  }
  window.__bpmResolveDs = function(reqId, ok, payload) {
    var entry = dsResolvers[reqId];
    if (!entry) return;
    delete dsResolvers[reqId];
    if (ok) entry.resolve(payload);
    else entry.reject(new Error(String(payload || 'DataSource error')));
  };
  window.__bpmExec = async function(payload) {
    var callId = payload.callId;
    var state = payload.formData || {};
    var fieldKey = payload.fieldKey;
    var rowIndex = payload.rowIndex;
    var ctx = {
      isMobile: true,
      getValue: function(k) { return state[k]; },
      setValue: function(k, v) {
        state[k] = v;
        post({ type: 'setValue', key: k, value: v });
      },
      getSubformRows: function(sub) {
        return Array.isArray(state[sub]) ? state[sub] : [];
      },
      getRowValue: function(sub, idx, col) {
        var rows = Array.isArray(state[sub]) ? state[sub] : [];
        var r = rows[idx];
        return r && typeof r === 'object' ? r[col] : undefined;
      },
      setRowValue: function(sub, idx, col, v) {
        if (!Array.isArray(state[sub])) state[sub] = [];
        while (state[sub].length <= idx) state[sub].push({});
        if (!state[sub][idx] || typeof state[sub][idx] !== 'object') state[sub][idx] = {};
        state[sub][idx][col] = v;
        post({ type: 'setRowValue', subformKey: sub, rowIndex: idx, colKey: col, value: v });
      },
      setRowCellState: function(sub, idx, col, st) {
        post({ type: 'setRowCellState', subformKey: sub, rowIndex: idx, colKey: col, state: st || {} });
      },
      callDataSource: function(dsCode, params) {
        return new Promise(function(resolve, reject) {
          var reqId = 'ds_' + (++dsSeq);
          dsResolvers[reqId] = { resolve: resolve, reject: reject };
          post({ type: 'callDataSource', reqId: reqId, dsCode: dsCode, params: params || {} });
        });
      },
      message: {
        info: function(m) { post({ type: 'message', level: 'info', text: String(m || '') }); },
        warning: function(m) { post({ type: 'message', level: 'warning', text: String(m || '') }); },
        success: function(m) { post({ type: 'message', level: 'success', text: String(m || '') }); },
        error: function(m) { post({ type: 'message', level: 'error', text: String(m || '') }); }
      }
    };
    try {
      var AsyncFunction = Object.getPrototypeOf(async function(){}).constructor;
      var fn = new AsyncFunction('ctx', 'fieldKey', 'rowIndex', payload.script);
      var result = await fn(ctx, fieldKey, rowIndex);
      post({ type: 'done', callId: callId, result: result === undefined ? null : result });
    } catch (err) {
      post({ type: 'error', callId: callId, error: String(err && err.message ? err.message : err) });
    }
  };
})();
</script>
</body></html>''';
}
