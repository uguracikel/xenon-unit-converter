import 'package:flutter/material.dart';

/// Xenon marka renkleri: lacivert, mavi, beyaz.
class XenonColors {
  static const navy900 = Color(0xFF050D22);
  static const navy800 = Color(0xFF081633);
  static const navy700 = Color(0xFF0E2047);
  static const navy600 = Color(0xFF15295A);
  static const navy500 = Color(0xFF1D3670);
  static const blue = Color(0xFF2F7BFF);
  static const cyan = Color(0xFF37C6FF);
  static const white = Color(0xFFFFFFFF);
  static const amber = Color(0xFFFFC145);
  static const lightBg = Color(0xFFF3F6FC);
  static const navyText = Color(0xFF0B1F4B);
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: XenonColors.blue, brightness: b);
  final scheme = base.copyWith(
    primary: dark ? XenonColors.blue : const Color(0xFF0B3D91),
    onPrimary: XenonColors.white,
    secondary: dark ? XenonColors.cyan : XenonColors.blue,
    onSecondary: dark ? XenonColors.navy900 : XenonColors.white,
    surface: dark ? XenonColors.navy800 : XenonColors.white,
    onSurface: dark ? XenonColors.white : XenonColors.navyText,
    surfaceContainerLowest: dark ? XenonColors.navy900 : XenonColors.white,
    surfaceContainerLow: dark ? XenonColors.navy800 : const Color(0xFFF7F9FE),
    surfaceContainer: dark ? XenonColors.navy700 : const Color(0xFFEFF3FB),
    surfaceContainerHigh: dark ? XenonColors.navy600 : const Color(0xFFE6ECF8),
    surfaceContainerHighest: dark ? XenonColors.navy500 : const Color(0xFFDCE4F4),
    outline: dark ? const Color(0xFF3A5291) : const Color(0xFFB4C2E0),
    outlineVariant: dark ? const Color(0xFF243A72) : const Color(0xFFD5DEEF),
  );
  final t = ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? XenonColors.navy900 : XenonColors.lightBg,
    visualDensity: VisualDensity.standard,
  );
  return t.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? XenonColors.navy900 : XenonColors.lightBg,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: scheme.onSurface, letterSpacing: 0.3),
    ),
    cardTheme: CardThemeData(
      color: dark ? XenonColors.navy700 : XenonColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? XenonColors.navy800 : const Color(0xFFF7F9FE),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: scheme.outline)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: scheme.outlineVariant)),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: scheme.secondary, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: t.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: scheme.outlineVariant),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? XenonColors.navy800 : XenonColors.white,
      indicatorColor: scheme.primary.withValues(alpha: dark ? 0.35 : 0.15),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, color: scheme.onSurface)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: dark ? XenonColors.navy800 : XenonColors.white,
      indicatorColor: scheme.primary.withValues(alpha: dark ? 0.35 : 0.15),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? XenonColors.navy500 : XenonColors.navyText,
      contentTextStyle: const TextStyle(color: XenonColors.white),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}

/// Marka gradyanı (başlık kartları).
const LinearGradient kXenonGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF0B3D91), Color(0xFF2F7BFF), Color(0xFF37C6FF)],
);
