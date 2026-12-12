import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../home_common.dart';

/// The vehicle on the VELTRIX turntable, with its identity below.
///
/// No vehicle can be chosen yet (the Garage module is not built), so this
/// shows an original, generic illustration and says so, rather than
/// implying it is the driver's car. Tapping opens the Garage.
class VehicleStage extends StatelessWidget {
  const VehicleStage({required this.onOpenGarage, this.showCaption = true, super.key});

  final VoidCallback onOpenGarage;
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'Vehicle not set up. Generic illustration. Open Garage',
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpenGarage,
        borderRadius: AppRadius.lgAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                painter: VehicleStagePainter(
                  accent: colors.primary,
                  body: _bodyColors(context),
                  glass: Color.alphaBlend(
                    colors.primary.withValues(alpha: 0.06),
                    const Color(0xFF0A111C),
                  ),
                  tyre: const Color(0xFF05070A),
                  rim: colors.onSurfaceVariant,
                  tailLight: context.semanticColors.danger,
                  shadow: Theme.of(context).brightness == Brightness.dark
                      ? Colors.black
                      : const Color(0xFF3A4557),
                ),
              ),
            ),
            if (showCaption) ...[
              const SizedBox(height: AppSpacing.xs),
              const Eyebrow('My vehicle · generic illustration'),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Not set up',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.titleMedium,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Open Garage ›',
                    maxLines: 1,
                    style: context.textStyles.bodySmall?.copyWith(color: colors.primary),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Neutral satin silver that reads on both navy and daylight surfaces.
  static (Color, Color) _bodyColors(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? (const Color(0xFFC9D2E0), const Color(0xFF56627A))
      : (const Color(0xFFDDE3EC), const Color(0xFF6C7890));
}

/// Paints the turntable (floor glow, shadow, three perspective rings, the
/// inner one dashed) and a generic compact hatchback facing right.
///
/// The car is an original VELTRIX drawing in normalized coordinates, not a
/// trace of any manufacturer's or app's artwork.
class VehicleStagePainter extends CustomPainter {
  const VehicleStagePainter({
    required this.accent,
    required this.body,
    required this.glass,
    required this.tyre,
    required this.rim,
    required this.tailLight,
    required this.shadow,
  });

  final Color accent;
  final (Color, Color) body;
  final Color glass;
  final Color tyre;
  final Color rim;
  final Color tailLight;
  final Color shadow;

  /// Width ÷ height of the car drawing.
  static const double carAspect = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // The platform needs ~28% of the car height below the wheels.
    final carWidth = math.min(size.width * 0.8, size.height / (1 / carAspect + 0.12) * 0.95);
    final carHeight = carWidth / carAspect;
    final floorY = math.min(size.height - carWidth * 0.06, size.height / 2 + carHeight * 0.55);
    final car = Rect.fromLTWH(
      (size.width - carWidth) / 2,
      floorY - carHeight * 0.95,
      carWidth,
      carHeight,
    );
    _paintPlatform(canvas, Offset(size.width / 2, floorY), carWidth);
    _paintCar(canvas, car);
  }

  void _paintPlatform(Canvas canvas, Offset center, double carWidth) {
    final glow = Rect.fromCenter(center: center, width: carWidth * 1.5, height: carWidth * 0.26);
    canvas.drawOval(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withValues(alpha: 0.30), accent.withValues(alpha: 0)],
        ).createShader(glow),
    );
    for (final (scale, alpha, dashed) in [
      (1.3, 0.14, false),
      (1.08, 0.28, false),
      (0.86, 0.55, true),
    ]) {
      final ring = Rect.fromCenter(
        center: center,
        width: carWidth * scale,
        height: carWidth * scale * 0.16,
      );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, carWidth * 0.004)
        ..color = accent.withValues(alpha: alpha);
      if (dashed) {
        _dashedOval(canvas, ring, paint, dashes: 48);
      } else {
        canvas.drawOval(ring, paint);
      }
    }
    final shadowRect = Rect.fromCenter(
      center: center.translate(0, -carWidth * 0.005),
      width: carWidth * 0.86,
      height: carWidth * 0.07,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..color = shadow.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, carWidth * 0.015),
    );
  }

  void _dashedOval(Canvas canvas, Rect oval, Paint paint, {required int dashes}) {
    const sweep = 2 * math.pi;
    final step = sweep / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(oval, i * step, step * 0.55, false, paint);
    }
  }

  void _paintCar(Canvas canvas, Rect r) {
    Offset p(double x, double y) => Offset(r.left + x * r.width, r.top + y * r.height);
    final wheelRadius = r.height * 0.17;
    const wheelY = 0.80;
    const rearX = 0.215;
    const frontX = 0.79;
    final archRadius = wheelRadius * 1.16;

    // Body silhouette: short tail, steep hatch, long roof, raked screen.
    final bodyPath = Path()
      ..moveTo(p(0.035, 0.78).dx, p(0.035, 0.78).dy)
      ..lineTo(p(0.02, 0.60).dx, p(0.02, 0.60).dy)
      ..quadraticBezierTo(p(0.02, 0.46).dx, p(0.02, 0.46).dy, p(0.05, 0.40).dx, p(0.05, 0.40).dy)
      ..quadraticBezierTo(p(0.10, 0.17).dx, p(0.10, 0.17).dy, p(0.22, 0.13).dx, p(0.22, 0.13).dy)
      ..lineTo(p(0.52, 0.11).dx, p(0.52, 0.11).dy)
      ..quadraticBezierTo(p(0.58, 0.11).dx, p(0.58, 0.11).dy, p(0.62, 0.16).dx, p(0.62, 0.16).dy)
      ..lineTo(p(0.73, 0.37).dx, p(0.73, 0.37).dy)
      ..quadraticBezierTo(p(0.92, 0.41).dx, p(0.92, 0.41).dy, p(0.965, 0.49).dx, p(0.965, 0.49).dy)
      ..quadraticBezierTo(p(0.99, 0.55).dx, p(0.99, 0.55).dy, p(0.985, 0.66).dx, p(0.985, 0.66).dy)
      ..lineTo(p(0.975, 0.78).dx, p(0.975, 0.78).dy);
    // Wheel arches cut into the sill line, front then rear.
    for (final x in [frontX, rearX]) {
      final center = p(x, wheelY);
      bodyPath
        ..lineTo(center.dx + archRadius, p(0, 0.78).dy)
        ..arcToPoint(
          Offset(center.dx - archRadius, p(0, 0.78).dy),
          radius: Radius.circular(archRadius),
          clockwise: false,
        );
    }
    bodyPath.close();

    final (light, dark) = body;
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light, Color.lerp(light, dark, 0.45)!, dark],
          stops: const [0.15, 0.55, 1],
        ).createShader(r),
    );
    // Shoulder highlight.
    canvas.drawPath(
      Path()
        ..moveTo(p(0.06, 0.45).dx, p(0.06, 0.45).dy)
        ..quadraticBezierTo(p(0.5, 0.40).dx, p(0.5, 0.40).dy, p(0.93, 0.47).dx, p(0.93, 0.47).dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r.height * 0.012
        ..color = Colors.white.withValues(alpha: 0.35),
    );

    // Glasshouse, split by the B-pillar.
    final glassPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(glass, Colors.white, 0.10)!, glass],
      ).createShader(r);
    canvas
      ..drawPath(
        Path()
          ..moveTo(p(0.085, 0.39).dx, p(0.085, 0.39).dy)
          ..quadraticBezierTo(
            p(0.13, 0.21).dx,
            p(0.13, 0.21).dy,
            p(0.23, 0.18).dx,
            p(0.23, 0.18).dy,
          )
          ..lineTo(p(0.40, 0.165).dx, p(0.40, 0.165).dy)
          ..lineTo(p(0.40, 0.39).dx, p(0.40, 0.39).dy)
          ..close(),
        glassPaint,
      )
      ..drawPath(
        Path()
          ..moveTo(p(0.425, 0.163).dx, p(0.425, 0.163).dy)
          ..lineTo(p(0.53, 0.155).dx, p(0.53, 0.155).dy)
          ..quadraticBezierTo(
            p(0.575, 0.16).dx,
            p(0.575, 0.16).dy,
            p(0.60, 0.20).dx,
            p(0.60, 0.20).dy,
          )
          ..lineTo(p(0.69, 0.37).dx, p(0.69, 0.37).dy)
          ..lineTo(p(0.425, 0.39).dx, p(0.425, 0.39).dy)
          ..close(),
        glassPaint,
      );

    // VELTRIX signature: an accent light line along the flank.
    final line = Path()
      ..moveTo(p(0.08, 0.55).dx, p(0.08, 0.55).dy)
      ..quadraticBezierTo(p(0.5, 0.52).dx, p(0.5, 0.52).dy, p(0.94, 0.56).dx, p(0.94, 0.56).dy);
    canvas
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.height * 0.03
          ..color = accent.withValues(alpha: 0.25)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.height * 0.02),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, r.height * 0.008)
          ..color = accent.withValues(alpha: 0.8),
      );

    // Lamps.
    final head = Rect.fromLTRB(p(0.90, 0.455).dx, p(0, 0.455).dy, p(0.975, 0.5).dx, p(0, 0.5).dy);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(head.inflate(r.height * 0.02), Radius.circular(r.height * 0.04)),
        Paint()
          ..color = accent.withValues(alpha: 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.height * 0.03),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(head, Radius.circular(r.height * 0.02)),
        Paint()..color = Color.lerp(accent, Colors.white, 0.55)!,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(p(0.022, 0.43).dx, p(0, 0.43).dy, p(0.05, 0.52).dx, p(0, 0.52).dy),
          Radius.circular(r.height * 0.02),
        ),
        Paint()..color = tailLight,
      );

    // Wheels.
    for (final x in [rearX, frontX]) {
      final center = p(x, wheelY);
      canvas
        ..drawCircle(center, wheelRadius, Paint()..color = tyre)
        ..drawCircle(
          center,
          wheelRadius * 0.64,
          Paint()
            ..shader = RadialGradient(
              colors: [rim.withValues(alpha: 0.9), rim.withValues(alpha: 0.35)],
            ).createShader(Rect.fromCircle(center: center, radius: wheelRadius * 0.64)),
        );
      final spoke = Paint()
        ..color = tyre.withValues(alpha: 0.75)
        ..strokeWidth = math.max(1, wheelRadius * 0.09)
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 5; i++) {
        final angle = i * 2 * math.pi / 5 - math.pi / 2;
        canvas.drawLine(
          center + Offset(math.cos(angle), math.sin(angle)) * wheelRadius * 0.2,
          center + Offset(math.cos(angle), math.sin(angle)) * wheelRadius * 0.58,
          spoke,
        );
      }
      canvas.drawCircle(center, wheelRadius * 0.14, Paint()..color = accent.withValues(alpha: 0.9));
    }
  }

  @override
  bool shouldRepaint(VehicleStagePainter old) =>
      old.accent != accent ||
      old.body != body ||
      old.glass != glass ||
      old.tyre != tyre ||
      old.rim != rim ||
      old.tailLight != tailLight ||
      old.shadow != shadow;
}
