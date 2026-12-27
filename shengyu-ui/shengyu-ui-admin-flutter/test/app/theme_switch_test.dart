import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/app/theme/app_theme.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';

void main() {
  testWidgets(
    'AppTheme light <-> dark transition interpolates cleanly without TextStyle.lerp or ink GlobalKey errors',
    (tester) async {
      final modeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);
      addTearDown(modeNotifier.dispose);

      await tester.pumpWidget(
        ValueListenableBuilder<ThemeMode>(
          valueListenable: modeNotifier,
          builder: (_, mode, _) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: Scaffold(
              appBar: const ImSubPageAppBar(title: '主题切换测试'),
              body: Column(
                children: [
                  ElevatedButton(onPressed: () {}, child: const Text('Elevated')),
                  FilledButton(onPressed: () {}, child: const Text('Filled')),
                  OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
                  ImPrimaryButton(label: '主按钮', onPressed: () {}),
                  ImSoftButton(label: '次按钮', onPressed: () {}),
                ],
              ),
            ),
          ),
        ),
      );

      // Trigger Light -> Dark animated transition and pump mid-animation frames
      modeNotifier.value = ThemeMode.dark;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      // Trigger Dark -> Light animated transition
      modeNotifier.value = ThemeMode.light;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );
}
