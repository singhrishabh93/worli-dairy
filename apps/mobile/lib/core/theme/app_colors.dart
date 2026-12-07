import 'package:flutter/material.dart';

/// Worli Dairy brand palette. Primary blue ties to the crest logo + admin
/// panel; amber accent carries the dairy (milk/butter/ghee) warmth. Delivery
/// status colors are first-class because the rider flow leans on them.
///
/// Semantic colors live in [AppPalette] (a ThemeExtension) so widgets read them
/// via `context.palette` and they flip correctly between light and dark.
class AppColors {
  AppColors._();

  // Raw brand references (see the hex table in the mobile README).
  static const brandLight = Color(0xFF0A6CD6);
  static const brandDark = Color(0xFF5AA2FF);
  static const accentLight = Color(0xFFF4A62A);
  static const accentDark = Color(0xFFFBB64A);
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brand,
    required this.brandContainer,
    required this.onBrand,
    required this.accent,
    required this.accentContainer,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.outline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
  });

  final Color brand;
  final Color brandContainer;
  final Color onBrand;
  final Color accent;
  final Color accentContainer;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color outline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  static const light = AppPalette(
    brand: AppColors.brandLight,
    brandContainer: Color(0xFFE1EDFB),
    onBrand: Color(0xFFFFFFFF),
    accent: AppColors.accentLight,
    accentContainer: Color(0xFFFDEFD6),
    background: Color(0xFFF7F9FC),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEEF2F7),
    outline: Color(0xFFDCE3EC),
    textPrimary: Color(0xFF0E1726),
    textSecondary: Color(0xFF5B6676),
    textTertiary: Color(0xFF9AA6B4),
    success: Color(0xFF1E9E6A),
    warning: Color(0xFFE08A00),
    danger: Color(0xFFE0483D),
    info: AppColors.brandLight,
  );

  static const dark = AppPalette(
    brand: AppColors.brandDark,
    brandContainer: Color(0xFF0C2F52),
    onBrand: Color(0xFF04121F),
    accent: AppColors.accentDark,
    accentContainer: Color(0xFF3A2B10),
    background: Color(0xFF0E141B),
    surface: Color(0xFF161E27),
    surfaceMuted: Color(0xFF1E2831),
    outline: Color(0xFF2A3742),
    textPrimary: Color(0xFFEAF0F7),
    textSecondary: Color(0xFF9FB0C0),
    textTertiary: Color(0xFF6B7B8A),
    success: Color(0xFF35C488),
    warning: Color(0xFFF4A62A),
    danger: Color(0xFFFF6B5E),
    info: AppColors.brandDark,
  );

  @override
  AppPalette copyWith({
    Color? brand,
    Color? brandContainer,
    Color? onBrand,
    Color? accent,
    Color? accentContainer,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? outline,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
  }) {
    return AppPalette(
      brand: brand ?? this.brand,
      brandContainer: brandContainer ?? this.brandContainer,
      onBrand: onBrand ?? this.onBrand,
      accent: accent ?? this.accent,
      accentContainer: accentContainer ?? this.accentContainer,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      outline: outline ?? this.outline,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      brand: Color.lerp(brand, other.brand, t)!,
      brandContainer: Color.lerp(brandContainer, other.brandContainer, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentContainer: Color.lerp(accentContainer, other.accentContainer, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}

/// `context.palette` — ergonomic access to the semantic colors.
extension PaletteX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
