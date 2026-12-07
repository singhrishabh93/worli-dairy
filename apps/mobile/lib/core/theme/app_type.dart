import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Worli Dairy type system.
///
/// Two deliberate families (per the design brief):
///  • Plus Jakarta Sans — all UI / body text (clean, friendly, legible).
///  • Fraunces — display: the wordmark, big numbers, and screen titles. A warm
///    heritage serif that suits "pure Indian breed" dairy and avoids the
///    generic default-sans look.
class AppType {
  AppType._();

  /// Base UI text theme applied app-wide.
  static TextTheme textTheme(TextTheme base) =>
      GoogleFonts.plusJakartaSansTextTheme(base);

  /// Fraunces display style — use for the wordmark and large headings.
  static TextStyle display({
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = -0.5,
    double? height,
  }) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
        // Fraunces is a variable font; a touch of optical softness reads warm.
      );

  /// Plus Jakarta style — ergonomic helper for ad-hoc UI text.
  static TextStyle ui({
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w500,
    double letterSpacing = 0,
    double? height,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );
}
