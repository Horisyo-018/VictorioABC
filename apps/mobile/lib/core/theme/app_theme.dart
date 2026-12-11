import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material + Cupertino theme configured with optical typography and Victorio colors.
class VabcTheme {
  const VabcTheme._();

  static const List<String> iosFontFallback = <String>[
    '-apple-system',
    'SF Pro Text',
    'SF Pro Display',
    'Segoe UI',
    'Roboto',
    'sans-serif',
  ];

  static const List<FontFeature> tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const TextStyle monoIdStyle = TextStyle(
    fontFamily: 'monospace',
    fontSize: 13.5,
    height: 18 / 13.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: VabcColors.navy,
    fontFeatures: tabular,
  );

  /// Adaptive monospace patient/appointment identifier style.
  static TextStyle monoIdStyleOf(BuildContext context) {
    return monoIdStyle.copyWith(color: VabcColors.of(context).navyText);
  }

  static ThemeData light() => _buildTheme(VabcColors.lightPalette);

  static ThemeData dark() => _buildTheme(VabcColors.darkPalette);

  static ThemeData _buildTheme(VabcPalette p) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: VabcColors.cerulean,
      onPrimary: Colors.white,
      primaryContainer: p.ceruleanSoft,
      onPrimaryContainer: p.ceruleanText,
      secondary: VabcColors.navy,
      onSecondary: Colors.white,
      secondaryContainer: p.mintSoft,
      onSecondaryContainer: p.mintText,
      tertiary: VabcColors.mint,
      onTertiary: VabcColors.navyDark,
      error: p.cat3Fg,
      onError: Colors.white,
      errorContainer: p.cat3Bg,
      onErrorContainer: p.cat3Fg,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      outline: p.border,
      outlineVariant: p.surfaceSubtle,
    );

    final baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: p.border.withValues(alpha: 0.85),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      platform: TargetPlatform.iOS,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.canvas,
      splashFactory: NoSplash.splashFactory,
      splashColor: (p.isDark ? Colors.white : VabcColors.navy).withValues(
        alpha: 0.05,
      ),
      highlightColor: (p.isDark ? Colors.white : VabcColors.navy).withValues(
        alpha: 0.04,
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: VabcColors.cerulean,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.heading,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border.withValues(alpha: 0.72)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.snackBarBg,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontSize: 28,
          height: 1.15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          color: p.heading,
          fontFamilyFallback: iosFontFallback,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          height: 1.22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.45,
          color: p.heading,
          fontFamilyFallback: iosFontFallback,
        ),
        titleLarge: TextStyle(
          fontSize: 17,
          height: 1.28,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
          color: p.heading,
          fontFamilyFallback: iosFontFallback,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          height: 1.32,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.15,
          color: p.heading,
          fontFamilyFallback: iosFontFallback,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          height: 1.44,
          fontWeight: FontWeight.w400,
          letterSpacing: -0.1,
          color: p.textPrimary,
          fontFamilyFallback: iosFontFallback,
        ),
        bodyMedium: TextStyle(
          fontSize: 13.5,
          height: 1.38,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.05,
          color: p.textSecondary,
          fontFeatures: tabular,
          fontFamilyFallback: iosFontFallback,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.35,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.05,
          color: p.textMuted,
          fontFeatures: tabular,
          fontFamilyFallback: iosFontFallback,
        ),
        labelSmall: TextStyle(
          fontSize: 11.5,
          height: 1.25,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.65,
          color: p.textSecondary,
          fontFamilyFallback: iosFontFallback,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: VabcColors.cerulean,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.15,
            fontFamilyFallback: iosFontFallback,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: p.heading,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: p.border.withValues(alpha: 0.9)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.15,
            fontFamilyFallback: iosFontFallback,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.ceruleanText,
          minimumSize: const Size(44, 40),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          overlayColor: p.ceruleanSoft.withValues(alpha: p.isDark ? 0.35 : 0.75),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            fontFamilyFallback: iosFontFallback,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceElevated,
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        labelStyle: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.05,
          color: p.textSecondary,
        ),
        hintStyle: TextStyle(
          fontSize: 14,
          color: p.textMuted,
        ),
        border: baseBorder,
        enabledBorder: baseBorder,
        focusedBorder: baseBorder.copyWith(
          borderSide: const BorderSide(color: VabcColors.cerulean, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.border.withValues(alpha: 0.65),
        thickness: 0.6,
        space: 0.6,
      ),
    );
  }
}
