/// 移动端动态表单核心引擎：节点字段级权限裁决 + 公式计算 + 金额大写 + 脱敏格式化
enum BpmFieldAccess { editable, readonly, hidden, masked }

abstract final class BpmFieldPermissionResolver {
  /// 解析 `TaskApprovalVO.formConfig` 字段级权限
  static Map<String, BpmFieldAccess> parse(dynamic formPermissions) {
    final result = <String, BpmFieldAccess>{};
    if (formPermissions is List) {
      for (final item in formPermissions) {
        if (item is! Map) continue;
        final key = (item['key'] ?? item['fieldKey'] ?? item['id'] ?? '')
            .toString()
            .trim();
        if (key.isEmpty) continue;
        result[key] = _parseAccess(item);
      }
    } else if (formPermissions is Map) {
      formPermissions.forEach((k, v) {
        final key = k.toString().trim();
        if (key.isEmpty) return;
        if (v is Map) {
          result[key] = _parseAccess(v);
        } else {
          result[key] = _parseCode(v);
        }
      });
    }
    return result;
  }

  static BpmFieldAccess _parseAccess(Map<dynamic, dynamic> map) {
    if (map['hidden'] == true || map['visible'] == false) {
      return BpmFieldAccess.hidden;
    }
    if (map['masked'] == true || map['desensitize'] == true) {
      return BpmFieldAccess.masked;
    }
    if (map['editable'] == true || map['edit'] == true) {
      return BpmFieldAccess.editable;
    }
    if (map['readonly'] == true || map['readOnly'] == true) {
      return BpmFieldAccess.readonly;
    }
    // Web 端节点 extendConfig.formConfig 使用 opera: '0'只读 / '1'编辑 / '2'隐藏
    if (map.containsKey('opera') && map['opera'] != null) {
      final opera = map['opera'].toString().trim();
      return switch (opera) {
        '1' => BpmFieldAccess.editable,
        '2' => BpmFieldAccess.hidden,
        _ => BpmFieldAccess.readonly,
      };
    }
    return _parseCode(map['perm'] ?? map['permission'] ?? map['authority']);
  }

  static BpmFieldAccess _parseCode(dynamic raw) {
    final str = (raw ?? '').toString().trim().toLowerCase();
    // 与 Web 端 extendConfig.formConfig.opera 保持统一：'0'只读 / '1'可编辑 / '2'隐藏 / '3'脱敏
    return switch (str) {
      'e' || 'edit' || 'editable' || '1' => BpmFieldAccess.editable,
      'h' || 'hide' || 'hidden' || '2' => BpmFieldAccess.hidden,
      'm' || 'mask' || 'masked' || '3' => BpmFieldAccess.masked,
      _ => BpmFieldAccess.readonly,
    };
  }

  static String maskValue(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '-';
    if (s.length <= 2) return '${s[0]}*';
    if (s.length <= 6) return '${s[0]}***${s[s.length - 1]}';
    return '${s.substring(0, 3)}****${s.substring(s.length - 4)}';
  }
}

/// 财务金额转中文大写（对标泛微 `moneyCapital` 组件）
abstract final class BpmMoneyCapitalFormatter {
  static const _digits = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖'];
  static const _units = ['', '拾', '佰', '仟'];
  static const _bigUnits = ['', '万', '亿', '兆'];

  static String format(dynamic rawValue) {
    final amount = rawValue is num
        ? rawValue.toDouble()
        : double.tryParse('${rawValue ?? ''}'.replaceAll(',', '').trim());
    if (amount == null || amount.isNaN || amount.isInfinite) return '';
    if (amount == 0) return '零元整';

    final negative = amount < 0;
    final absVal = amount.abs();
    final cents = (absVal * 100).round();
    final intPart = cents ~/ 100;
    final decPart = cents % 100;

    final buf = StringBuffer();
    if (negative) buf.write('负');

    if (intPart == 0) {
      buf.write('零');
    } else {
      final groups = <int>[];
      var remaining = intPart;
      while (remaining > 0) {
        groups.add(remaining % 10000);
        remaining ~/= 10000;
      }
      var zeroPending = false;
      for (var i = groups.length - 1; i >= 0; i--) {
        final g = groups[i];
        if (g == 0) {
          zeroPending = true;
          continue;
        }
        if (zeroPending || (i < groups.length - 1 && g < 1000)) {
          buf.write('零');
        }
        zeroPending = false;
        buf.write(_convertFourDigits(g));
        buf.write(_bigUnits[i]);
      }
    }
    buf.write('元');

    if (decPart == 0) {
      buf.write('整');
    } else {
      final jiao = decPart ~/ 10;
      final fen = decPart % 10;
      if (jiao > 0) {
        buf.write('${_digits[jiao]}角');
      } else if (intPart > 0) {
        buf.write('零');
      }
      if (fen > 0) {
        buf.write('${_digits[fen]}分');
      }
    }
    return buf.toString();
  }

  static String _convertFourDigits(int n) {
    final buf = StringBuffer();
    final str = n.toString();
    var zeroPending = false;
    for (var i = 0; i < str.length; i++) {
      final d = int.parse(str[i]);
      final pos = str.length - 1 - i;
      if (d == 0) {
        zeroPending = true;
      } else {
        if (zeroPending) {
          buf.write('零');
          zeroPending = false;
        }
        buf.write(_digits[d]);
        buf.write(_units[pos]);
      }
    }
    return buf.toString();
  }
}

/// 轻量表单公式求值器（支持四则运算、`SUM(sub.col)`、`AVG(sub.col)`、`COUNT(sub.col)`、`DAYS(end,start)`）
abstract final class BpmFormulaEvaluator {
  static double? evaluate(String expression, Map<String, dynamic> formData) {
    if (expression.trim().isEmpty) return null;
    try {
      var expr = expression.trim();

      // 1. 替换聚合函数 SUM / AVG / COUNT
      expr = expr.replaceAllMapped(
        RegExp(r'\b(SUM|AVG|COUNT)\(([^()]+)\)', caseSensitive: false),
        (m) {
          final fn = m.group(1)!.toUpperCase();
          final arg = m.group(2)!.trim();
          final vals = _resolveSeries(arg, formData);
          if (fn == 'COUNT') return vals.length.toString();
          if (vals.isEmpty) return '0';
          final sum = vals.fold<double>(0, (a, b) => a + b);
          return (fn == 'AVG' ? sum / vals.length : sum).toString();
        },
      );

      // 2. 替换日期差函数 DAYS(endKey, startKey)
      expr = expr.replaceAllMapped(
        RegExp(r'\bDAYS\(([^,()]+),([^,()]+)\)', caseSensitive: false),
        (m) {
          final endVal = formData[m.group(1)!.trim()]?.toString();
          final startVal = formData[m.group(2)!.trim()]?.toString();
          final d1 = endVal != null
              ? DateTime.tryParse(endVal.replaceFirst(' ', 'T'))
              : null;
          final d2 = startVal != null
              ? DateTime.tryParse(startVal.replaceFirst(' ', 'T'))
              : null;
          if (d1 == null || d2 == null) return '0';
          return (d1.difference(d2).inHours / 24.0).toString();
        },
      );

      // 3. 兼容 {fieldKey} 与 bare fieldKey 两种引用形式
      expr = expr.replaceAllMapped(
        RegExp(r'\{([A-Za-z_][A-Za-z0-9_]*)\}'),
        (m) => m.group(1)!,
      );
      expr = expr.replaceAllMapped(RegExp(r'[A-Za-z_][A-Za-z0-9_]*'), (m) {
        final key = m.group(0)!;
        final val = formData[key];
        final numVal = val is num
            ? val.toDouble()
            : double.tryParse('${val ?? ''}'.replaceAll(',', '').trim());
        return (numVal ?? 0).toString();
      });

      return _MathParser(expr).parse();
    } catch (_) {
      return null;
    }
  }

  static List<double> _resolveSeries(
    String path,
    Map<String, dynamic> formData,
  ) {
    final parts = path.split('.');
    if (parts.length == 2) {
      final rows = formData[parts[0].trim()];
      final col = parts[1].trim();
      if (rows is List) {
        final nums = <double>[];
        for (final row in rows) {
          if (row is Map) {
            final v = row[col];
            final n = v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
            if (n != null) nums.add(n);
          }
        }
        return nums;
      }
    }
    return const [];
  }
}

class _MathParser {
  _MathParser(this.input);

  final String input;
  int _pos = 0;

  double parse() {
    final val = _parseExpression();
    return double.parse(val.toStringAsFixed(2));
  }

  double _parseExpression() {
    var left = _parseTerm();
    while (_pos < input.length) {
      _skipWs();
      if (_pos >= input.length) break;
      final ch = input[_pos];
      if (ch == '+') {
        _pos++;
        left += _parseTerm();
      } else if (ch == '-') {
        _pos++;
        left -= _parseTerm();
      } else {
        break;
      }
    }
    return left;
  }

  double _parseTerm() {
    var left = _parseFactor();
    while (_pos < input.length) {
      _skipWs();
      if (_pos >= input.length) break;
      final ch = input[_pos];
      if (ch == '*') {
        _pos++;
        left *= _parseFactor();
      } else if (ch == '/') {
        _pos++;
        final right = _parseFactor();
        left = right == 0 ? 0 : left / right;
      } else {
        break;
      }
    }
    return left;
  }

  double _parseFactor() {
    _skipWs();
    if (_pos >= input.length) return 0;
    if (input[_pos] == '+') {
      _pos++;
      return _parseFactor();
    }
    if (input[_pos] == '-') {
      _pos++;
      return -_parseFactor();
    }
    if (input[_pos] == '(') {
      _pos++;
      final val = _parseExpression();
      _skipWs();
      if (_pos < input.length && input[_pos] == ')') _pos++;
      return val;
    }
    final start = _pos;
    while (_pos < input.length &&
        (RegExp(r'[0-9.]').hasMatch(input[_pos]))) {
      _pos++;
    }
    return double.tryParse(input.substring(start, _pos)) ?? 0;
  }

  void _skipWs() {
    while (_pos < input.length && input[_pos].trim().isEmpty) {
      _pos++;
    }
  }
}
