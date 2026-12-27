import 'package:flutter/material.dart';

/// 圣钰 IM 全局企业级扁平主题（借鉴圣钰 Web SaaS：纯白面 + 极浅冷灰画布 #F5F7FA + 极细描边 + 零冗余阴影）
abstract final class AppTheme {
  static const Color _brandPrimary = Color(0xFF246BFD);
  static const Color _lightBg = Color(0xFFF5F7FA);
  static const Color _lightBorder = Color(0xFFE5E9F0);
  static const Color _lightTextPrimary = Color(0xFF1D2129);
  static const Color _lightTextSecondary = Color(0xFF64748B);

  static const Color _darkBg = Color(0xFF11141B);
  static const Color _darkSurface = Color(0xFF1B202B);
  static const Color _darkBorder = Color(0xFF282F3D);
  static const Color _darkTextPrimary = Color(0xFFE8EAED);
  static const Color _darkTextSecondary = Color(0xFF8F96A3);

  static ThemeData get light => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _brandPrimary,
          primary: _brandPrimary,
          brightness: Brightness.light,
          surface: Colors.white,
          onSurface: _lightTextPrimary,
          onSurfaceVariant: _lightTextSecondary,
          primaryContainer: const Color(0xFFEEF4FF),
          onPrimaryContainer: _brandPrimary,
        ),
        scaffoldBackgroundColor: _lightBg,
        dividerColor: _lightBorder,
        dividerTheme: const DividerThemeData(
          color: _lightBorder,
          thickness: 0.6,
          space: 1,
        ),
        useMaterial3: false,
        scrollbarTheme: ScrollbarThemeData(
          thumbVisibility: WidgetStateProperty.all(false),
          thickness: WidgetStateProperty.all(4),
          radius: const Radius.circular(999),
          thumbColor: WidgetStateProperty.all(const Color(0x281D2129)),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: _lightTextPrimary, size: 22),
          titleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: _lightTextPrimary,
          ),
        ),
        cardColor: Colors.white,
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: _lightBorder, width: 0.8),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            shadowColor: Colors.transparent,
            backgroundColor: _brandPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 0,
            backgroundColor: _brandPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: _lightTextPrimary,
            minimumSize: const Size(0, 42),
            side: const BorderSide(color: Color(0xFFDCE2EC), width: 0.9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _lightBg,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          hintStyle: const TextStyle(
            fontSize: 14,
            color: Color(0xFF94A3B8),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _lightBorder, width: 0.8),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _lightBorder, width: 0.8),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _brandPrimary, width: 1.2),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: _lightBg,
          selectedColor: const Color(0xFFEEF4FF),
          side: const BorderSide(color: _lightBorder, width: 0.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          labelStyle: const TextStyle(fontSize: 13, color: _lightTextPrimary),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return _brandPrimary;
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(Colors.white),
          side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          iconColor: _lightTextSecondary,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: _lightBorder, width: 0.8),
          ),
          titleTextStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: _lightTextPrimary,
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xEB1E2430),
          contentTextStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 2,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      );

  static ThemeData get dark => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: _brandPrimary,
          primary: _brandPrimary,
          surface: _darkSurface,
          onSurface: _darkTextPrimary,
          onSurfaceVariant: _darkTextSecondary,
          primaryContainer: const Color(0xFF1A3A6B),
          onPrimaryContainer: const Color(0xFF6BA4FF),
        ),
        scaffoldBackgroundColor: _darkBg,
        dividerColor: _darkBorder,
        dividerTheme: const DividerThemeData(
          color: _darkBorder,
          thickness: 0.6,
          space: 1,
        ),
        useMaterial3: false,
        scrollbarTheme: ScrollbarThemeData(
          thumbVisibility: WidgetStateProperty.all(false),
          thickness: WidgetStateProperty.all(4),
          radius: const Radius.circular(999),
          thumbColor: WidgetStateProperty.all(const Color(0x38E8EAED)),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _darkSurface,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: _darkTextPrimary, size: 22),
          titleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: _darkTextPrimary,
          ),
        ),
        cardColor: _darkSurface,
        cardTheme: CardThemeData(
          color: _darkSurface,
          elevation: 0,
          shadowColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: _darkBorder, width: 0.8),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            shadowColor: Colors.transparent,
            backgroundColor: _brandPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 0,
            backgroundColor: _brandPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            elevation: 0,
            backgroundColor: _darkSurface,
            foregroundColor: _darkTextPrimary,
            minimumSize: const Size(0, 42),
            side: const BorderSide(color: _darkBorder, width: 0.9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF232936),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          hintStyle: const TextStyle(
            fontSize: 14,
            color: _darkTextSecondary,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _darkBorder, width: 0.8),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _darkBorder, width: 0.8),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _brandPrimary, width: 1.2),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF232936),
          selectedColor: const Color(0xFF1A3A6B),
          side: const BorderSide(color: _darkBorder, width: 0.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          labelStyle: const TextStyle(fontSize: 13, color: _darkTextPrimary),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return _brandPrimary;
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(Colors.white),
          side: const BorderSide(color: Color(0xFF475569), width: 1.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: _darkSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          iconColor: _darkTextSecondary,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: _darkSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: _darkBorder, width: 0.8),
          ),
          titleTextStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: _darkTextPrimary,
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xEB2A303C),
          contentTextStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 2,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      );
}
