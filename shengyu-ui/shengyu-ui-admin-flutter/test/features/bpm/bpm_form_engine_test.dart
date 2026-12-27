import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/features/bpm/domain/bpm_form_engine.dart';

void main() {
  group('BpmMoneyCapitalFormatter', () {
    test('formats zero, integers, decimals and negatives', () {
      expect(BpmMoneyCapitalFormatter.format(0), '零元整');
      expect(BpmMoneyCapitalFormatter.format(100), '壹佰元整');
      expect(BpmMoneyCapitalFormatter.format(1234.56), '壹仟贰佰叁拾肆元伍角陆分');
      expect(BpmMoneyCapitalFormatter.format(-50.5), '负伍拾元伍角');
    });
  });

  group('BpmFormulaEvaluator', () {
    test('evaluates arithmetic expressions with field references', () {
      final result = BpmFormulaEvaluator.evaluate(
        '({price} * {qty}) + {tax}',
        {'price': 25.5, 'qty': 4, 'tax': 8},
      );
      expect(result, closeTo(110.0, 0.0001));
    });

    test('evaluates SUM, AVG, COUNT over subform rows', () {
      final data = {
        'items': [
          {'amount': 100},
          {'amount': 200},
          {'amount': 300},
        ],
      };
      expect(BpmFormulaEvaluator.evaluate('SUM(items.amount)', data), 600);
      expect(BpmFormulaEvaluator.evaluate('AVG(items.amount)', data), 200);
      expect(BpmFormulaEvaluator.evaluate('COUNT(items.amount)', data), 3);
    });

    test('evaluates DAYS(end, start) between two dates', () {
      final data = {'start': '2026-05-01', 'end': '2026-05-04'};
      expect(BpmFormulaEvaluator.evaluate('DAYS(end, start)', data), 3);
    });
  });

  group('BpmFieldPermissionResolver', () {
    test('resolves map and list permission formats and masks values', () {
      final mapPerms = BpmFieldPermissionResolver.parse({
        'salary': 'hidden',
        'idCard': 'masked',
        'dept': 'readonly',
        'reason': 'editable',
      });
      expect(mapPerms['salary'], BpmFieldAccess.hidden);
      expect(mapPerms['idCard'], BpmFieldAccess.masked);
      expect(mapPerms['dept'], BpmFieldAccess.readonly);
      expect(mapPerms['reason'], BpmFieldAccess.editable);

      expect(BpmFieldPermissionResolver.maskValue('13812345678'), '138****5678');
      expect(BpmFieldPermissionResolver.maskValue('张三'), '张*');
    });
  });
}
