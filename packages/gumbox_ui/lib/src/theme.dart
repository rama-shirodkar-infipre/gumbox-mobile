import 'package:flutter/material.dart';

/// Exact design tokens mirrored from Gumbox_UI_Source CSS files.
class GumboxColors {
  GumboxColors._();

  static const paper = Color(0xFFF6F6F0);
  static const outerBg = Color(0xFFEDF0E9);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202821);
  static const muted = Color(0xFF59635A);
  static const leaf = Color(0xFF173F32);
  static const leaf2 = Color(0xFF205743);
  static const brandInk = Color(0xFF163B30);
  static const brandDot = Color(0xFF6F9024);
  static const greenGlow = Color(0xFF335F4D);
  static const heroGlow = Color(0xFF387050);
  static const lime = Color(0xFFE4F47B);
  static const limeSoft = Color(0xFFE1F384);
  static const limeInk = Color(0xFF1E3024);
  static const line = Color(0xFFDEE3D8);
  static const soft = Color(0xFFEDF2E7);
  static const navActiveBg = Color(0xFFE6F0DF);
  static const subnavHoverBg = Color(0xFFE5EBE0);
  static const inputBorder = Color(0xFFB9C4B8);
  static const secondaryBorder = Color(0xFFABBCAF);
  static const focusRing = Color(0xFF08795A);
  static const helpBg = Color(0xFFF2F5ED);
  static const helpBorder = Color(0xFFB5C6B5);
  static const helpAsideBg = Color(0xFFEAF0E5);
  static const helpAsideBorder = Color(0xFFCDDAC9);
  static const helpAsideInk = Color(0xFF234535);
  static const sampleBoxBg = Color(0xFFEDF2E9);
  static const sampleBoxInk = Color(0xFF244734);
  static const noticeBg = Color(0xFF1B4133);
  static const darkMuted = Color(0xFFDCEADB);
  static const heroText = Color(0xFFE4EEE0);
  static const tableHeadBg = Color(0xFFF3F6EF);
  static const tableHeadInk = Color(0xFF475A4C);
  static const timelineLine = Color(0xFFC9D6C6);
  static const categoryPressedBg = Color(0xFFEAF1E3);
  static const categoryPressedBorder = Color(0xFF9BB29A);
  static const visitSummaryBg = Color(0xFFEDF3E7);

  // Pills
  static const pillBg = Color(0xFFE8EFE2);
  static const pillInk = Color(0xFF244532);
  static const pillWarmBg = Color(0xFFF6ECD3);
  static const pillWarmInk = Color(0xFF6B4717);
  static const pillRedBg = Color(0xFFFAE6DE);
  static const pillRedInk = Color(0xFF812F22);
  static const pillLightInk = Color(0xFF223626);

  // Danger
  static const dangerInk = Color(0xFF8C3220);
  static const dangerBorder = Color(0xFFDDB3A8);
  static const errorInk = Color(0xFF842C1D);

  // Default tile
  static const defaultTile = Color(0xFFEAF1E4);
  static const tileInk = Color(0xFF29463B);

  // Subtle interaction tints & drag handle
  static const pressedSurface = Color(0xFFEEF3E8);
  static const disabledSurface = Color(0xFFECEFE8);
  static const dragHandle = Color(0xFFD0D8CB);
  static const shimmerBase = Color(0xFFEDF2E7);
  static const shimmerHighlight = Color(0xFFE2E9DC);
  static const onlineDot = Color(0xFF4ADE80);
  static const accentWarmBorder = Color(0xFFC98A2C);

  // Refined soft ambient shadow keeping approved aesthetic
  static const cardShadow = BoxShadow(
    color: Color(0x0D173F32),
    blurRadius: 20,
    offset: Offset(0, 6),
  );

  // Bottom nav shadow matching CSS: 0 -6px 24px #243d3010
  static const navShadow = BoxShadow(
    color: Color(0x10243D30),
    blurRadius: 24,
    offset: Offset(0, -6),
  );

  static Color categoryTileColor(String serviceOrKey) {
    return switch (serviceOrKey.toLowerCase()) {
      'ac' => const Color(0xFFE2EDF5),
      'power' || 'electrical' => const Color(0xFFF4EDCC),
      'water' || 'plumbing' => const Color(0xFFE3EFF0),
      'clean' || 'cleaning' => const Color(0xFFE8EDDA),
      'appliance' || 'appliances' => const Color(0xFFEDE9F4),
      'tools' || 'carpentry' => const Color(0xFFF5E9DE),
      'pest' => const Color(0xFFE9F0DF),
      'paint' || 'painting' => const Color(0xFFF7E9EB),
      _ => defaultTile,
    };
  }
}

ThemeData buildGumboxTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: GumboxColors.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: GumboxColors.leaf,
      primary: GumboxColors.leaf,
      onPrimary: GumboxColors.white,
      secondary: GumboxColors.leaf2,
      surface: GumboxColors.white,
      onSurface: GumboxColors.ink,
      error: GumboxColors.dangerInk,
    ),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: GumboxColors.ink,
      displayColor: GumboxColors.ink,
      fontFamilyFallback: const ['Inter', 'Segoe UI', 'Roboto', 'Arial'],
    ),
    splashColor: GumboxColors.pressedSurface,
    highlightColor: GumboxColors.pressedSurface.withValues(alpha: 0.6),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: GumboxColors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: GumboxColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: GumboxColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: GumboxColors.focusRing, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: GumboxColors.dangerInk),
      ),
      hintStyle: const TextStyle(color: GumboxColors.muted, fontSize: 15),
    ),
    dividerTheme: const DividerThemeData(
      color: GumboxColors.line,
      thickness: 1,
      space: 1,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? GumboxColors.leaf
            : GumboxColors.white,
      ),
      side: const BorderSide(color: GumboxColors.inputBorder, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? GumboxColors.leaf
            : GumboxColors.muted,
      ),
    ),
  );
}
