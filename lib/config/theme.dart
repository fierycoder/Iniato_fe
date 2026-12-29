import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'design_system.dart';

/// Iniato theme & design token bridge (Concept C — Modern Organic).
class IniatoTheme {
  // ─── Brand Colors ───
  static const Color green = IniatoColors.primaryGreen;
  static const Color greenLight = IniatoColors.brandGreen;
  static const Color greenMid = IniatoColors.brandGreen;
  static const Color greenDark = IniatoColors.deepGreen;
  static const Color greenSurface = IniatoColors.softMint;
  static const Color lightMint = IniatoColors.lightMint;
  static const Color orange = IniatoColors.brandOrange;
  static const Color softOrange = IniatoColors.softOrange;
  static const Color yellow = IniatoColors.brandOrange;
  static const Color yellowDark = IniatoColors.brandOrange;
  static const Color surface = IniatoColors.background;
  static const Color cardBg = IniatoColors.cardBackground;
  static const Color textPrimary = IniatoColors.textPrimary;
  static const Color textSecondary = IniatoColors.textSecondary;
  static const Color textHint = IniatoColors.textHint;
  static const Color border = IniatoColors.border;
  static const Color divider = IniatoColors.divider;
  static const Color error = IniatoColors.error;
  static const Color success = IniatoColors.success;
  static const Color warning = IniatoColors.warning;

  // ─── Subtle Organic Gradients (used sparingly) ───
  static const LinearGradient brandGradient = LinearGradient(
    colors: [IniatoColors.primaryGreen, IniatoColors.brandGreen],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Colors.white, IniatoColors.lightMint],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient backgroundGradient = heroGradient;

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Colors.white, IniatoColors.lightMint],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [IniatoColors.primaryGreen, IniatoColors.primaryGreen],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Dimensions ───
  static const double radiusXs = 8.0;
  static const double radiusSm = IniatoRadius.sm;
  static const double radiusMd = IniatoRadius.button;
  static const double radiusLg = IniatoRadius.card;
  static const double radiusXl = IniatoRadius.sheet;
  static const double paddingSm = IniatoSpacing.sm;
  static const double paddingMd = IniatoSpacing.lg;
  static const double paddingLg = IniatoSpacing.xxl;

  // ─── Shadows ───
  static List<BoxShadow> cardShadow = IniatoShadows.card;
  static List<BoxShadow> buttonShadow = IniatoShadows.button;
  static List<BoxShadow> floatingShadow = IniatoShadows.floating;

  // ─── Text Styles ───
  static const TextStyle display = IniatoTypography.displayHeading;
  static const TextStyle heading = IniatoTypography.screenHeading;
  static const TextStyle subheading = IniatoTypography.sectionHeading;
  static const TextStyle body = IniatoTypography.body;
  static const TextStyle bodyMedium = IniatoTypography.body;
  static const TextStyle caption = IniatoTypography.caption;
  static const TextStyle label = IniatoTypography.secondary;
  static const TextStyle buttonText = IniatoTypography.button;
  static const TextStyle price = IniatoTypography.fare;

  // ─── Decorations ───
  static BoxDecoration cardDecoration = BoxDecoration(
    color: IniatoColors.cardBackground,
    borderRadius: BorderRadius.circular(IniatoRadius.card),
    border: Border.all(color: IniatoColors.border, width: 1),
    boxShadow: IniatoShadows.card,
  );

  static BoxDecoration chipDecoration(Color color) => BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(IniatoRadius.pill),
      );

  static BoxDecoration glassDecoration = BoxDecoration(
    color: Colors.white.withValues(alpha: 0.94),
    borderRadius: BorderRadius.circular(IniatoRadius.card),
    border: Border.all(color: IniatoColors.border, width: 1),
    boxShadow: IniatoShadows.floating,
  );

  // ─── Input Decoration ───
  static InputDecoration inputDecoration(
    String label, {
    IconData? icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(
        fontFamily: IniatoTypography.fontFamily,
        color: IniatoColors.textSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: const TextStyle(
        fontFamily: IniatoTypography.fontFamily,
        color: IniatoColors.textHint,
        fontSize: 14,
      ),
      prefixIcon: icon != null
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Icon(icon, color: IniatoColors.primaryGreen, size: 20),
            )
          : null,
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(IniatoRadius.input),
        borderSide: const BorderSide(color: IniatoColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(IniatoRadius.input),
        borderSide:
            const BorderSide(color: IniatoColors.primaryGreen, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(IniatoRadius.input),
        borderSide: const BorderSide(color: IniatoColors.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(IniatoRadius.input),
        borderSide: const BorderSide(color: IniatoColors.error, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  // ─── System UI ───
  static void setSystemUI({bool dark = false}) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));
  }

  // ─── Material Theme ───
  static ThemeData get themeData => ThemeData(
        useMaterial3: true,
        fontFamily: IniatoTypography.fontFamily,
        primaryColor: IniatoColors.primaryGreen,
        colorScheme: ColorScheme.fromSeed(
          seedColor: IniatoColors.primaryGreen,
          primary: IniatoColors.primaryGreen,
          secondary: IniatoColors.brandOrange,
          surface: IniatoColors.background,
          error: IniatoColors.error,
        ),
        scaffoldBackgroundColor: IniatoColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: IniatoColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
          ),
          titleTextStyle: TextStyle(
            fontFamily: IniatoTypography.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: IniatoColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: IniatoColors.primaryGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 54),
            elevation: 0,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(IniatoRadius.button),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            textStyle: IniatoTypography.button,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: IniatoColors.primaryGreen,
            minimumSize: const Size(0, 48),
            side:
                const BorderSide(color: IniatoColors.primaryGreen, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(IniatoRadius.button),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            textStyle: IniatoTypography.button.copyWith(
              color: IniatoColors.primaryGreen,
            ),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IniatoRadius.card),
            side: const BorderSide(color: IniatoColors.border, width: 1),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 6),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: IniatoColors.softMint,
          labelStyle: const TextStyle(
            fontFamily: IniatoTypography.fontFamily,
            color: IniatoColors.primaryGreen,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IniatoRadius.pill),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: IniatoColors.textPrimary,
          contentTextStyle: const TextStyle(
            fontFamily: IniatoTypography.fontFamily,
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(IniatoRadius.sm),
          ),
          behavior: SnackBarBehavior.floating,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        dividerTheme: const DividerThemeData(
          color: IniatoColors.divider,
          thickness: 1,
          space: 1,
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: _FadeSlideTransitionBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      );
}

/// Smooth fade+slide transition used across all named routes.
class _FadeSlideTransitionBuilder extends PageTransitionsBuilder {
  const _FadeSlideTransitionBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved =
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Navigate with a smooth slide-up sheet-style transition.
Route<T> slideUpRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, __, ___) => page,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (_, animation, __, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
            .animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

/// Navigate with a fade+scale transition (for dialogs/modals).
Route<T> fadeScaleRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, __, ___) => page,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (_, animation, __, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Navigate with a horizontal slide transition.
Route<T> slideRightRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, __, ___) => page,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (_, animation, __, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(curved),
        child: child,
      );
    },
  );
}
