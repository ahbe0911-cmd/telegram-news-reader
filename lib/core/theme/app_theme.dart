import 'package:flutter/material.dart';

abstract final class AppPalette {
  static const primary = Color(0xFF2563EB);
  static const violet = Color(0xFF7161D4);
  static const coral = Color(0xFF479DDD);
  static const mint = Color(0xFF0DAFA9);
  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF65758D);
  static const background = Color(0xFFF7F8FA);
  static const outline = Color(0xFFE5E7EB);
}

/// Use named editorial styles rather than changing widget chrome fonts.
abstract final class AppTypography {
  static const estedad = 'Estedad';
  static const vazirmatn = 'Vazirmatn';
  // Keep the existing semantic aliases so all existing screens migrate.
  static const titr = estedad;
  static const rooznameh = vazirmatn;
  static const nazanin = vazirmatn;
  static const vazir = vazirmatn;

  static const newsHeadline = TextStyle(
    fontFamily: titr, fontFamilyFallback: [vazir],
    fontSize: 20, fontWeight: FontWeight.w700,
    height: 1.4,

  );
  static const newsBody = TextStyle(
    fontFamily: rooznameh, fontFamilyFallback: [vazir],
    fontSize: 12, height: 1.45,

  );
  static const secondary = TextStyle(
    fontFamily: nazanin, fontFamilyFallback: [vazir],
    fontSize: 16, height: 1.5

  );
  static const ui = TextStyle(
    fontFamily: vazir, fontSize: 14,
    height: 1.5

  );
}

abstract final class AppTheme {
  static ThemeData get light => _build(false, false);
  static ThemeData dark({bool amoled = false}) => _build(true, amoled);

  static ThemeData _build(bool dark, bool amoled) {
    final background = dark
        ? (amoled ? Colors.black : const Color(0xFF0B0F19))
        : AppPalette.background;
    final card = dark
        ? (amoled ? const Color(0xFF0B0F19) : const Color(0xFF151B2B))
        : Colors.white;
    final scheme = ColorScheme.fromSeed(
      seedColor: dark ? const Color(0xFF38BDF8) : AppPalette.primary,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: card,
    ).copyWith(
      primary: dark ? const Color(0xFF38BDF8) : AppPalette.primary,
      onPrimary: dark ? const Color(0xFF082F49) : Colors.white,
      secondary: dark ? const Color(0xFF5EEAD4) : AppPalette.mint,
      tertiary: dark ? const Color(0xFF93C5FD) : AppPalette.coral,
      onSurface: dark ? const Color(0xFFF1F5F9) : AppPalette.ink,
      onSurfaceVariant: dark ? const Color(0xFFB6C2D3) : AppPalette.muted,
      outline: dark ? const Color(0xFF354155) : AppPalette.outline,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHighest: dark ? const Color(0xFF263145) : const Color(0xFFE9EDF7),
    );
    const ui = AppTypography.ui;
    final type = (dark ? Typography.material2021().white : Typography.material2021().black).copyWith(
      displayLarge: AppTypography.newsHeadline.copyWith(fontSize: 34),
      displayMedium: AppTypography.newsHeadline.copyWith(fontSize: 30),
      displaySmall: AppTypography.newsHeadline.copyWith(fontSize: 27),
      headlineLarge: AppTypography.newsHeadline.copyWith(fontSize: 27),
      headlineMedium: AppTypography.newsHeadline,
      headlineSmall: AppTypography.newsHeadline.copyWith(fontSize: 22),
      titleLarge: AppTypography.newsHeadline.copyWith(fontSize: 22),
      titleMedium: ui.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
      titleSmall: ui.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: ui.copyWith(fontSize: 16),
      bodyMedium: ui,
      bodySmall: AppTypography.secondary,
      labelLarge: ui.copyWith(fontWeight: FontWeight.w700),
      labelMedium: ui.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
      labelSmall: AppTypography.secondary.copyWith(fontSize: 14),
    ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: AppTypography.vazir,
      fontFamilyFallback: const ['sans-serif'],
      textTheme: type,
      primaryTextTheme: type,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.vazir, fontSize: 20,
          fontWeight: FontWeight.w700, color: scheme.onSurface,

        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: scheme.primary.withValues(alpha: 0.13),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return ui.copyWith(
            fontSize: 11,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            size: selected ? 25 : 23,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: ui.copyWith(color: scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide(color: scheme.primary, width: 1.7),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 48),
          textStyle: ui.copyWith(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          textStyle: ui.copyWith(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(23),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary : scheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary : scheme.surfaceContainerHighest,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline, thickness: 1, space: 1,
      ),
    );
  }
}
