import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Vector-style child car-seat hero illustration for the SeatRight splash screen.
class CarSeatHeroIllustration extends StatelessWidget {
  const CarSeatHeroIllustration({super.key, this.size = 210});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CarSeatHeroPainter()),
    );
  }
}

class _CarSeatHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // Outer translucent halos
    canvas.drawCircle(
      center,
      w * 0.48,
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      center,
      w * 0.39,
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );
    canvas.drawCircle(
      center,
      w * 0.31,
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );

    // Ground shadow under car-seat base
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.72), width: w * 0.38, height: h * 0.06),
      Paint()..color = AppColors.deepBlue.withValues(alpha: 0.12),
    );

    // ISOFIX base platform
    final basePath = Path()
      ..moveTo(w * 0.32, h * 0.67)
      ..lineTo(w * 0.68, h * 0.67)
      ..quadraticBezierTo(w * 0.71, h * 0.67, w * 0.70, h * 0.71)
      ..lineTo(w * 0.31, h * 0.71)
      ..quadraticBezierTo(w * 0.29, h * 0.67, w * 0.32, h * 0.67)
      ..close();
    canvas.drawPath(basePath, Paint()..color = AppColors.deepBlue);

    // ISOFIX green indicator bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.56, h * 0.678, w * 0.09, h * 0.018),
        const Radius.circular(6),
      ),
      Paint()..color = AppColors.safetyGreen,
    );

    // Car-seat outer shell (side profile, modern curved rear-facing silhouette)
    final shellPath = Path()
      ..moveTo(w * 0.36, h * 0.67)
      ..quadraticBezierTo(w * 0.31, h * 0.52, w * 0.35, h * 0.33)
      ..quadraticBezierTo(w * 0.37, h * 0.25, w * 0.45, h * 0.27)
      ..quadraticBezierTo(w * 0.49, h * 0.29, w * 0.48, h * 0.38)
      ..lineTo(w * 0.46, h * 0.52)
      ..quadraticBezierTo(w * 0.56, h * 0.51, w * 0.66, h * 0.54)
      ..quadraticBezierTo(w * 0.70, h * 0.56, w * 0.68, h * 0.64)
      ..lineTo(w * 0.64, h * 0.67)
      ..close();
    canvas.drawPath(
      shellPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.trustBlue, Color(0xFF0A4DA1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Inner cushioned liner (soft sky blue / white)
    final linerPath = Path()
      ..moveTo(w * 0.41, h * 0.62)
      ..quadraticBezierTo(w * 0.38, h * 0.50, w * 0.41, h * 0.35)
      ..quadraticBezierTo(w * 0.43, h * 0.31, w * 0.47, h * 0.33)
      ..lineTo(w * 0.45, h * 0.54)
      ..quadraticBezierTo(w * 0.55, h * 0.54, w * 0.63, h * 0.56)
      ..quadraticBezierTo(w * 0.65, h * 0.58, w * 0.63, h * 0.62)
      ..close();
    canvas.drawPath(linerPath, Paint()..color = const Color(0xFFDCEBFF));

    // Cozy child silhouette inside seat (stylized, friendly)
    final childHead = Offset(w * 0.51, h * 0.39);
    canvas.drawCircle(childHead, w * 0.068, Paint()..color = const Color(0xFFFED7AA));
    // Soft hair cap
    final hairRect = Rect.fromCircle(center: childHead, radius: w * 0.068);
    canvas.drawArc(hairRect, math.pi * 1.05, math.pi * 1.05, true, Paint()..color = AppColors.deepBlue);
    // Happy tiny smile
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.535, h * 0.40), width: w * 0.03, height: w * 0.022),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = AppColors.deepBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Child torso curve
    final bodyPaint = Paint()..color = AppColors.safetyGreen;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.46, h * 0.455, w * 0.11, h * 0.12),
        Radius.circular(w * 0.05),
      ),
      bodyPaint,
    );

    // 5-point safety harness strap & chest clip
    final strapPaint = Paint()
      ..color = AppColors.deepBlue
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.45, h * 0.44), Offset(w * 0.53, h * 0.55), strapPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.495, h * 0.50), width: w * 0.05, height: h * 0.028),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white,
    );

    // Floating safety shield badge (top right)
    final badgeCenter = Offset(w * 0.72, h * 0.28);
    canvas.drawCircle(badgeCenter, w * 0.095, Paint()..color = AppColors.safetyGreen);
    canvas.drawCircle(
      badgeCenter,
      w * 0.095,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final checkPath = Path()
      ..moveTo(badgeCenter.dx - w * 0.036, badgeCenter.dy + w * 0.002)
      ..lineTo(badgeCenter.dx - w * 0.008, badgeCenter.dy + w * 0.03)
      ..lineTo(badgeCenter.dx + w * 0.042, badgeCenter.dy - w * 0.028);
    canvas.drawPath(
      checkPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Subtle decorative sparkle dots
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.75);
    canvas.drawCircle(Offset(w * 0.24, h * 0.30), 4.5, dotPaint);
    canvas.drawCircle(Offset(w * 0.20, h * 0.56), 3.0, dotPaint);
    canvas.drawCircle(Offset(w * 0.79, h * 0.62), 3.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Vector artwork container for onboarding slides.
class OnboardingSlideArtwork extends StatelessWidget {
  const OnboardingSlideArtwork({
    super.key,
    required this.primaryIcon,
    required this.secondaryIcon,
    required this.accentColor,
    required this.badgeText,
  });

  final IconData primaryIcon;
  final IconData secondaryIcon;
  final Color accentColor;
  final String badgeText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  accentColor.withValues(alpha: 0.20),
                  accentColor.withValues(alpha: 0.04),
                ],
              ),
            ),
          ),
          Container(
            width: 146,
            height: 146,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: accentColor.withValues(alpha: 0.22), width: 2),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(primaryIcon, size: 72, color: accentColor),
          ),
          Positioned(
            top: 20,
            right: 22,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.safetyGreen,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.safetyGreen.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(secondaryIcon, color: Colors.white, size: 22),
            ),
          ),
          Positioned(
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.deepBlue,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.deepBlue.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                badgeText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
