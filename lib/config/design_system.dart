import 'package:flutter/material.dart';

/// Concept C — Modern Organic color palette for Iniato.
class IniatoColors {
  IniatoColors._();

  // Brand Greens
  static const Color brandGreen = Color(0xFF559447);
  static const Color primaryGreen = Color(0xFF326B34);
  static const Color deepGreen = Color(0xFF1B5E20);

  // Brand Orange & Highlights
  static const Color brandOrange = Color(0xFFF5A623);
  static const Color softOrange = Color(0xFFFFF4E2);

  // Mint Surfaces
  static const Color softMint = Color(0xFFEDF7EA);
  static const Color lightMint = Color(0xFFF3F9F1);

  // Neutral Surfaces & Text
  static const Color background = Color(0xFFF8FAF7);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF19251C);
  static const Color textSecondary = Color(0xFF68756B);
  static const Color textHint = Color(0xFF98A49B);
  static const Color border = Color(0xFFE1E8DF);
  static const Color divider = Color(0xFFE1E8DF);

  // Semantic
  static const Color error = Color(0xFFDC3545);
  static const Color softError = Color(0xFFFDECEC);
  static const Color success = Color(0xFF268A38);
  static const Color warning = Color(0xFFF5A623);
}

/// Consistent spacing scale (4–48dp).
class IniatoSpacing {
  IniatoSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double section = 24.0;
  static const double screenHorizontal = 20.0;
  static const double huge = 40.0;
  static const double giant = 48.0;
}

/// Consistent corner radius tokens.
class IniatoRadius {
  IniatoRadius._();

  static const double sm = 12.0;
  static const double button = 16.0;
  static const double input = 16.0;
  static const double card = 20.0;
  static const double cardLg = 24.0;
  static const double sheet = 30.0;
  static const double pill = 999.0;
}

/// Diffused, low-opacity organic shadows.
class IniatoShadows {
  IniatoShadows._();

  static List<BoxShadow> card = [
    BoxShadow(
      color: IniatoColors.textPrimary.withValues(alpha: 0.05),
      blurRadius: 18,
      spreadRadius: 0,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: IniatoColors.textPrimary.withValues(alpha: 0.03),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> floating = [
    BoxShadow(
      color: IniatoColors.textPrimary.withValues(alpha: 0.09),
      blurRadius: 20,
      spreadRadius: 0,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> sheet = [
    BoxShadow(
      color: IniatoColors.textPrimary.withValues(alpha: 0.08),
      blurRadius: 24,
      spreadRadius: 0,
      offset: const Offset(0, -6),
    ),
  ];

  static List<BoxShadow> button = [
    BoxShadow(
      color: IniatoColors.primaryGreen.withValues(alpha: 0.22),
      blurRadius: 14,
      offset: const Offset(0, 5),
    ),
  ];
}

/// Plus Jakarta Sans typographic scale.
class IniatoTypography {
  IniatoTypography._();

  static const String fontFamily = 'PlusJakartaSans';

  static const TextStyle displayHeading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    color: IniatoColors.textPrimary,
    letterSpacing: -0.6,
    height: 1.15,
  );

  static const TextStyle screenHeading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: IniatoColors.textPrimary,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static const TextStyle sectionHeading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: IniatoColors.textPrimary,
    letterSpacing: -0.3,
    height: 1.25,
  );

  static const TextStyle cardHeading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: IniatoColors.textPrimary,
    letterSpacing: -0.2,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: IniatoColors.textPrimary,
    height: 1.45,
  );

  static const TextStyle secondary = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: IniatoColors.textSecondary,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: IniatoColors.textSecondary,
    height: 1.35,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: 0.1,
  );

  static const TextStyle fare = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: IniatoColors.primaryGreen,
    letterSpacing: -0.5,
    height: 1.1,
  );

  static const TextStyle fareLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    color: IniatoColors.primaryGreen,
    letterSpacing: -0.6,
    height: 1.1,
  );
}
