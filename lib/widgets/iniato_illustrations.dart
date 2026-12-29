import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../config/design_system.dart';

/// Custom 3/4-view green & yellow Indian auto-rickshaw illustration.
class AutoRickshawIllustration extends StatelessWidget {
  final double size;
  final bool facingRight;

  const AutoRickshawIllustration({
    super.key,
    this.size = 64,
    this.facingRight = true,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.flip(
      flipX: !facingRight,
      child: CustomPaint(
        size: Size(size, size * 0.82),
        painter: _AutoRickshawPainter(),
      ),
    );
  }
}

class _AutoRickshawPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.90),
        width: w * 0.78,
        height: h * 0.14,
      ),
      Paint()..color = IniatoColors.textPrimary.withValues(alpha: 0.10),
    );

    // Rear & front tires
    final tirePaint = Paint()..color = const Color(0xFF232B25);
    final rimPaint = Paint()..color = const Color(0xFFD5DDD6);

    void drawWheel(double cx, double cy, double r) {
      canvas.drawCircle(Offset(cx, cy), r, tirePaint);
      canvas.drawCircle(Offset(cx, cy), r * 0.45, rimPaint);
    }

    drawWheel(w * 0.24, h * 0.80, h * 0.13);
    drawWheel(w * 0.74, h * 0.80, h * 0.13);

    // Lower green body
    final bodyPath = Path()
      ..moveTo(w * 0.12, h * 0.52)
      ..lineTo(w * 0.84, h * 0.52)
      ..quadraticBezierTo(w * 0.92, h * 0.54, w * 0.90, h * 0.74)
      ..lineTo(w * 0.14, h * 0.78)
      ..quadraticBezierTo(w * 0.08, h * 0.74, w * 0.12, h * 0.52)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = IniatoColors.primaryGreen);

    // Lighter green side highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.16, h * 0.55, w * 0.34, h * 0.17),
        Radius.circular(h * 0.05),
      ),
      Paint()..color = IniatoColors.brandGreen,
    );

    // Yellow canopy roof
    final roofPath = Path()
      ..moveTo(w * 0.13, h * 0.52)
      ..lineTo(w * 0.16, h * 0.20)
      ..quadraticBezierTo(w * 0.19, h * 0.10, w * 0.34, h * 0.09)
      ..lineTo(w * 0.68, h * 0.10)
      ..quadraticBezierTo(w * 0.82, h * 0.12, w * 0.86, h * 0.52)
      ..close();
    canvas.drawPath(roofPath, Paint()..color = const Color(0xFFF7C927));

    // Canopy stripe accent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.48, w * 0.72, h * 0.05),
        const Radius.circular(3),
      ),
      Paint()..color = IniatoColors.brandOrange,
    );

    // Cabin interior cutout (passenger opening)
    final cabinPath = Path()
      ..moveTo(w * 0.22, h * 0.50)
      ..lineTo(w * 0.24, h * 0.23)
      ..quadraticBezierTo(w * 0.26, h * 0.18, w * 0.36, h * 0.18)
      ..lineTo(w * 0.52, h * 0.18)
      ..lineTo(w * 0.52, h * 0.50)
      ..close();
    canvas.drawPath(cabinPath, Paint()..color = const Color(0xFF2B3A2F));

    // Windshield
    final windshieldPath = Path()
      ..moveTo(w * 0.58, h * 0.48)
      ..lineTo(w * 0.58, h * 0.18)
      ..lineTo(w * 0.74, h * 0.19)
      ..quadraticBezierTo(w * 0.80, h * 0.22, w * 0.82, h * 0.48)
      ..close();
    canvas.drawPath(
      windshieldPath,
      Paint()..color = const Color(0xFFD8E8EC),
    );

    // Windshield reflection
    canvas.drawLine(
      Offset(w * 0.63, h * 0.24),
      Offset(w * 0.72, h * 0.42),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Front headlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.76, h * 0.58, w * 0.11, h * 0.09),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFFFF8D6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bottom street-scene illustration matching Concept-C/01-welcome.png (Splash).
class SplashStreetScene extends StatelessWidget {
  final double height;

  const SplashStreetScene({super.key, this.height = 250});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _SplashStreetPainter(),
      ),
    );
  }
}

class _SplashStreetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Distant soft mint/cream horizon
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          IniatoColors.lightMint,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.55));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.55), skyPaint);

    // Distant palace/landmark silhouette
    final landmarkPaint = Paint()..color = const Color(0xFFE7DFD3);
    final baseY = h * 0.46;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.36, baseY - h * 0.14, w * 0.28, h * 0.14),
      landmarkPaint,
    );
    // Central dome & side domes
    canvas.drawCircle(
        Offset(w * 0.50, baseY - h * 0.16), w * 0.055, landmarkPaint);
    canvas.drawCircle(
        Offset(w * 0.40, baseY - h * 0.13), w * 0.032, landmarkPaint);
    canvas.drawCircle(
        Offset(w * 0.60, baseY - h * 0.13), w * 0.032, landmarkPaint);

    // Rolling soft green hills
    final hillPath = Path()
      ..moveTo(0, h * 0.48)
      ..quadraticBezierTo(w * 0.25, h * 0.36, w * 0.55, h * 0.46)
      ..quadraticBezierTo(w * 0.80, h * 0.54, w, h * 0.42)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, Paint()..color = const Color(0xFFD7ECD1));

    // Curved organic road
    final roadPath = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.42, h * 0.66, w * 0.72, h * 0.48)
      ..lineTo(w * 0.82, h * 0.48)
      ..quadraticBezierTo(w * 0.56, h * 0.74, w * 0.44, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(roadPath, Paint()..color = const Color(0xFFDEE4DD));

    // Dotted orange centerline along road
    final dashPaint = Paint()
      ..color = IniatoColors.brandOrange
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 9; i++) {
      final t = i / 9.0;
      final x = w * (0.20 + t * 0.54);
      final y = h * (0.85 - math.pow(t, 0.85) * 0.34);
      canvas.drawLine(Offset(x, y), Offset(x + 8, y - 3), dashPaint);
    }

    // Lush trees on left
    final treeDark = Paint()..color = const Color(0xFF4C8E43);
    final treeMid = Paint()..color = const Color(0xFF6AB05C);
    final treeLight = Paint()..color = const Color(0xFF8FD07D);

    canvas.drawCircle(Offset(w * 0.05, h * 0.26), w * 0.12, treeDark);
    canvas.drawCircle(Offset(w * 0.15, h * 0.32), w * 0.10, treeMid);
    canvas.drawCircle(Offset(w * 0.09, h * 0.20), w * 0.09, treeLight);
    // Trunk
    canvas.drawLine(
      Offset(w * 0.08, h * 0.34),
      Offset(w * 0.08, h * 0.62),
      Paint()
        ..color = const Color(0xFF6F5744)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // Foreground bushes on right
    canvas.drawCircle(Offset(w * 0.88, h * 0.76), w * 0.14, treeMid);
    canvas.drawCircle(Offset(w * 0.78, h * 0.88), w * 0.12, treeDark);
    canvas.drawCircle(Offset(w * 0.96, h * 0.88), w * 0.13, treeLight);

    // Auto-rickshaw on the road
    canvas.save();
    canvas.translate(w * 0.12, h * 0.56);
    _drawMiniAuto(canvas, Size(w * 0.34, h * 0.34));
    canvas.restore();
  }

  void _drawMiniAuto(Canvas canvas, Size s) {
    final p = _AutoRickshawPainter();
    p.paint(canvas, s);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Hero illustration for Login/Signup matching Concept-C/01-welcome.png (Right).
class LoginHeroIllustration extends StatelessWidget {
  final double height;

  const LoginHeroIllustration({super.key, this.height = 240});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _LoginHeroPainter(),
      ),
    );
  }
}

class _LoginHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft organic mint backdrop
    final bgRect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, IniatoColors.softMint],
        ).createShader(bgRect),
    );

    // Distant landmark silhouette
    final landmarkPaint = Paint()..color = const Color(0xFFE5DFD5);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.40, w * 0.26, h * 0.25),
      landmarkPaint,
    );
    canvas.drawCircle(Offset(w * 0.57, h * 0.38), w * 0.045, landmarkPaint);
    canvas.drawCircle(Offset(w * 0.48, h * 0.41), w * 0.025, landmarkPaint);
    canvas.drawCircle(Offset(w * 0.66, h * 0.41), w * 0.025, landmarkPaint);

    // Tree foliage top-right & left
    final leafLight = Paint()
      ..color = const Color(0xFF93D180).withValues(alpha: 0.7);
    final leafMid = Paint()
      ..color = const Color(0xFF69AE5B).withValues(alpha: 0.8);
    canvas.drawCircle(Offset(w * 0.88, h * 0.14), w * 0.14, leafMid);
    canvas.drawCircle(Offset(w * 0.74, h * 0.08), w * 0.10, leafLight);
    canvas.drawCircle(Offset(w * 0.10, h * 0.30), w * 0.12, leafLight);

    // Road ground
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.66, w, h * 0.34),
      Paint()..color = const Color(0xFFE7ECE6),
    );

    // Auto-rickshaw on right
    canvas.save();
    canvas.translate(w * 0.52, h * 0.36);
    _AutoRickshawPainter().paint(canvas, Size(w * 0.42, h * 0.46));
    canvas.restore();

    // Friendly passenger silhouette/character on left holding phone
    // Backpack
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.42, w * 0.09, h * 0.20),
        const Radius.circular(12),
      ),
      Paint()..color = IniatoColors.primaryGreen,
    );
    // Kurta / torso
    final torsoPath = Path()
      ..moveTo(w * 0.22, h * 0.40)
      ..lineTo(w * 0.36, h * 0.40)
      ..lineTo(w * 0.39, h * 0.76)
      ..lineTo(w * 0.20, h * 0.76)
      ..close();
    canvas.drawPath(torsoPath, Paint()..color = const Color(0xFFF9FBF8));
    // Scarf / dupatta accent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.23, h * 0.42, w * 0.06, h * 0.22),
        const Radius.circular(6),
      ),
      Paint()..color = IniatoColors.brandOrange.withValues(alpha: 0.35),
    );
    // Hair
    canvas.drawCircle(
      Offset(w * 0.28, h * 0.26),
      w * 0.075,
      Paint()..color = const Color(0xFF232B25),
    );
    // Face
    canvas.drawCircle(
      Offset(w * 0.30, h * 0.28),
      w * 0.058,
      Paint()..color = const Color(0xFFE2AD87),
    );
    // Phone in hand
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.38, h * 0.38, w * 0.045, h * 0.09),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF2B3A2F),
    );

    // Organic curved white wave transition at the bottom
    final wavePath = Path()
      ..moveTo(0, h * 0.84)
      ..quadraticBezierTo(w * 0.5, h * 0.72, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wavePath, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
