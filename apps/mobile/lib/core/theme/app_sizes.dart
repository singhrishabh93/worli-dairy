/// Design tokens: spacing, radius, font sizes. Keep layout values here so the
/// whole app reads from one scale.
class AppSpace {
  AppSpace._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 40;
}

class AppRadius {
  AppRadius._();
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 18; // card radius
  static const double pill = 999;
}

class AppFont {
  AppFont._();
  static const double caption = 12;
  static const double small = 13;
  static const double body = 15;
  static const double bodyLg = 17;
  static const double title = 21;
  static const double h2 = 24;
  static const double h1 = 30;
  static const double display = 36;
}

class AppSizes {
  AppSizes._();
  /// shortestSide ≥ this → treat as tablet.
  static const double tabletBreakpoint = 600;
  static const double maxContentWidth = 560; // phone-form content on big screens
  static const double buttonHeight = 52;
  static const double inputHeight = 52;
}
