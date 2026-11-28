import 'package:flutter/material.dart';

import 'app_tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppTokens.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppTokens.primary,
      secondary: AppTokens.secondary,
      error: AppTokens.danger,
      surface: AppTokens.card,
      onSurface: AppTokens.text,
    );

    final base = Typography.material2021(platform: TargetPlatform.windows).black;
    final textTheme = base.apply(
      fontFamily: AppTokens.fontFamily,
      bodyColor: AppTokens.text,
      displayColor: AppTokens.text,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: AppTokens.borderRadius,
      borderSide: const BorderSide(color: AppTokens.border),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppTokens.fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppTokens.background,
      visualDensity: VisualDensity.standard,
      cardTheme: CardThemeData(
        color: AppTokens.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.borderRadius,
          side: const BorderSide(color: AppTokens.border),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppTokens.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppType.title.copyWith(color: Colors.white),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppTokens.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(96, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.s2),
          shape: RoundedRectangleBorder(borderRadius: AppTokens.borderRadius),
          textStyle: AppType.bodyBold,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTokens.primary,
          side: const BorderSide(color: AppTokens.primary),
          minimumSize: const Size(96, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.s2),
          shape: RoundedRectangleBorder(borderRadius: AppTokens.borderRadius),
          textStyle: AppType.bodyBold,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppTokens.primary,
          textStyle: AppType.bodyBold,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.s2,
          vertical: 14,
        ),
        labelStyle: AppType.secondary,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppTokens.primary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppTokens.danger),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppTokens.border, space: 1),
      // Scrollbars are always visible (client complaint).
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(true),
        trackVisibility: const WidgetStatePropertyAll(true),
        thickness: const WidgetStatePropertyAll(10),
        radius: const Radius.circular(8),
        thumbColor: WidgetStatePropertyAll(
          AppTokens.primary.withValues(alpha: 0.55),
        ),
        trackColor: WidgetStatePropertyAll(
          AppTokens.primary.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}
