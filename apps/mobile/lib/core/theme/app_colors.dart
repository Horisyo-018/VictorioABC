import 'package:flutter/material.dart';

/// Victorio ABC brand, surface, and clinical status color tokens.
class VabcColors {
  const VabcColors._();

  // Core Brand Palette
  static const Color navy = Color(0xFF464B71);
  static const Color navyDark = Color(0xFF2B2F4A);
  static const Color navySoft = Color(0xFFEEF0F8);

  static const Color cerulean = Color(0xFF118AB2);
  static const Color ceruleanHover = Color(0xFF0C6E8F);
  static const Color ceruleanSoft = Color(0xFFE3F4FA);

  static const Color mint = Color(0xFF7CD5C7);
  static const Color mintHover = Color(0xFF65C7B8);
  static const Color mintSoft = Color(0xFFE6F7F4);
  static const Color mintInk = Color(0xFF14594E);

  // Surfaces & Text
  static const Color canvas = Color(0xFFF2F2ED);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFE8E8E1);
  static const Color border = Color(0xFFD1D3C9);

  static const Color textPrimary = Color(0xFF2B2F4A);
  static const Color textSecondary = Color(0xFF5B607A);
  static const Color textMuted = Color(0xFF737891);

  // Clinical DOH Exposure Categories
  static const Color cat1Bg = Color(0xFFE6F7F4);
  static const Color cat1Border = Color(0xFF7CD5C7);
  static const Color cat1Fg = Color(0xFF14594E);

  static const Color cat2Bg = Color(0xFFFEF6E4);
  static const Color cat2Border = Color(0xFFF4B942);
  static const Color cat2Fg = Color(0xFF8A5300);

  static const Color cat3Bg = Color(0xFFFDECEC);
  static const Color cat3Border = Color(0xFFE56B6F);
  static const Color cat3Fg = Color(0xFF991B1B);

  static const VabcPalette lightPalette = VabcPalette(
    isDark: false,
    canvas: canvas,
    surface: surface,
    surfaceElevated: surface,
    surfaceSubtle: surfaceSubtle,
    border: border,
    heading: navyDark,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    textMuted: textMuted,
    ceruleanSoft: ceruleanSoft,
    ceruleanText: ceruleanHover,
    mintSoft: mintSoft,
    mintText: mintInk,
    navySoft: navySoft,
    navyText: navy,
    cat1Bg: cat1Bg,
    cat1Fg: cat1Fg,
    cat2Bg: cat2Bg,
    cat2Fg: cat2Fg,
    cat3Bg: cat3Bg,
    cat3Fg: cat3Fg,
    snackBarBg: navyDark,
    topHighlight: Color(0xB3FFFFFF),
  );

  static const VabcPalette darkPalette = VabcPalette(
    isDark: true,
    canvas: Color(0xFF0F121C),
    surface: Color(0xFF181C2A),
    surfaceElevated: Color(0xFF212639),
    surfaceSubtle: Color(0xFF252B40),
    border: Color(0xFF343C57),
    heading: Color(0xFFF3F5FA),
    textPrimary: Color(0xFFF0F2F8),
    textSecondary: Color(0xFFB4BACD),
    textMuted: Color(0xFF8E96AE),
    ceruleanSoft: Color(0xFF142D3B),
    ceruleanText: Color(0xFF56C8EC),
    mintSoft: Color(0xFF152E2C),
    mintText: mint,
    navySoft: Color(0xFF21263D),
    navyText: Color(0xFFBFC7EC),
    cat1Bg: Color(0xFF152E2C),
    cat1Fg: mint,
    cat2Bg: Color(0xFF302614),
    cat2Fg: cat2Border,
    cat3Bg: Color(0xFF331B1F),
    cat3Fg: cat3Border,
    snackBarBg: Color(0xFF252B40),
    topHighlight: Color(0x14FFFFFF),
  );

  /// Returns adaptive surface and text tokens for the active brightness.
  static VabcPalette of(BuildContext context) {
    return fromBrightness(Theme.of(context).brightness);
  }

  /// Returns adaptive surface and text tokens for [brightness].
  static VabcPalette fromBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? darkPalette : lightPalette;
  }
}

/// Brightness-adapted surface and text palette preserving Victorio brand accents.
@immutable
class VabcPalette {
  const VabcPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.border,
    required this.heading,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.ceruleanSoft,
    required this.ceruleanText,
    required this.mintSoft,
    required this.mintText,
    required this.navySoft,
    required this.navyText,
    required this.cat1Bg,
    required this.cat1Fg,
    required this.cat2Bg,
    required this.cat2Fg,
    required this.cat3Bg,
    required this.cat3Fg,
    required this.snackBarBg,
    required this.topHighlight,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color border;
  final Color heading;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color ceruleanSoft;
  final Color ceruleanText;
  final Color mintSoft;
  final Color mintText;
  final Color navySoft;
  final Color navyText;
  final Color cat1Bg;
  final Color cat1Fg;
  final Color cat2Bg;
  final Color cat2Fg;
  final Color cat3Bg;
  final Color cat3Fg;
  final Color snackBarBg;
  final Color topHighlight;
}
