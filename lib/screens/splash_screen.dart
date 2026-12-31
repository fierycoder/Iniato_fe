import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../config/theme.dart';
import '../services/auth_service.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_illustrations.dart';
import 'login_screen.dart';
import 'main_nav_screen.dart';

/// Splash screen — Concept C (Modern Organic).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    IniatoTheme.setSystemUI(dark: false);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _scaleAnim = Tween(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            loggedIn ? const MainNavScreen() : const LoginScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const Spacer(flex: 2),
            FadeTransition(
              opacity:
                  reduceMotion ? const AlwaysStoppedAnimation(1.0) : _fadeAnim,
              child: ScaleTransition(
                scale: reduceMotion
                    ? const AlwaysStoppedAnimation(1.0)
                    : _scaleAnim,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: IniatoSpacing.xxl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const IniatoLogo(height: 150),
                      const SizedBox(height: 16),
                      Text(
                        'Shared autos, simpler journeys.',
                        textAlign: TextAlign.center,
                        style: IniatoTypography.sectionHeading.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: IniatoColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(flex: 1),
            LayoutBuilder(
              builder: (context, constraints) {
                final sceneHeight = (MediaQuery.sizeOf(context).height * 0.30)
                    .clamp(180.0, 290.0);
                return SplashStreetScene(height: sceneHeight);
              },
            ),
          ],
        ),
      ),
    );
  }
}
