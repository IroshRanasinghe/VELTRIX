import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_semantic_colors.dart';
import '../../app/theme/app_tokens.dart';

/// The VELTRIX signature panel: rounded corners with one angled top-right
/// corner (the chamfer), a navy gradient and a faint accent glow. Used for
/// hero panels only; other panels use the plain radius scale.
class HeroSurface extends StatelessWidget {
  const HeroSurface({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.chamfer = defaultChamfer,
    this.glowAlignment = const Alignment(-0.45, 0.35),
    this.showGlow = true,
    this.accentWash = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double chamfer;

  /// Where the accent glow is centred, e.g. behind the vehicle.
  final Alignment glowAlignment;

  /// Off for flat hero cards with no stage behind them (Settings' car and
  /// version cards, mockups 20 and 23).
  final bool showGlow;

  /// Daylight only: a left-to-right white → pale-accent wash (mockup 20's
  /// car card, `linear-gradient(120deg, s2, #E3F4FA)`). At night the usual
  /// navy gradient is kept.
  final bool accentWash;

  /// Accent share of the wash's far end (#E3F4FA ≈ 11% Ion on white).
  static const double _washAccentAlpha = 0.11;

  /// Mockup `.day .panel` shadow geometry: `0 6px 20px`. Its colour is
  /// `AppSemanticColors.panelShadow` (transparent at night).
  static const Offset panelShadowOffset = Offset(0, 6);
  static const double panelShadowBlur = 20;

  static const double radius = AppRadius.xl;
  static const double defaultChamfer = 28;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = ChamferBorder(
      radius: radius,
      chamfer: chamfer,
      side: BorderSide(color: scheme.outlineVariant),
    );
    final wash = accentWash && scheme.brightness == Brightness.light;
    final shadow = Theme.of(context).extension<AppSemanticColors>()?.panelShadow;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: [
          if (shadow != null && shadow.a > 0)
            BoxShadow(color: shadow, offset: panelShadowOffset, blurRadius: panelShadowBlur),
        ],
        gradient: LinearGradient(
          begin: wash ? Alignment.centerLeft : Alignment.topLeft,
          end: wash ? Alignment.centerRight : Alignment.bottomRight,
          colors: [
            scheme.surfaceContainer,
            if (wash)
              Color.alphaBlend(
                scheme.primary.withValues(alpha: _washAccentAlpha),
                scheme.surfaceContainer,
              )
            else
              scheme.surfaceContainerLow,
          ],
        ),
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (showGlow)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: glowAlignment,
                        radius: 0.9,
                        colors: [scheme.primary.withValues(alpha: 0.12), Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Rounded rectangle whose top-right corner is cut at 45°.
class ChamferBorder extends OutlinedBorder {
  const ChamferBorder({this.radius = 24, this.chamfer = 28, super.side});

  final double radius;
  final double chamfer;

  Path _path(Rect rect) {
    final r = math.min(radius, rect.shortestSide / 2);
    final c = math.min(chamfer, rect.shortestSide / 2);
    return Path()
      ..moveTo(rect.left + r, rect.top)
      ..lineTo(rect.right - c, rect.top)
      ..lineTo(rect.right, rect.top + c)
      ..lineTo(rect.right, rect.bottom - r)
      ..arcToPoint(Offset(rect.right - r, rect.bottom), radius: Radius.circular(r))
      ..lineTo(rect.left + r, rect.bottom)
      ..arcToPoint(Offset(rect.left, rect.bottom - r), radius: Radius.circular(r))
      ..lineTo(rect.left, rect.top + r)
      ..arcToPoint(Offset(rect.left + r, rect.top), radius: Radius.circular(r))
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  ChamferBorder copyWith({BorderSide? side}) =>
      ChamferBorder(radius: radius, chamfer: chamfer, side: side ?? this.side);

  @override
  ShapeBorder scale(double t) =>
      ChamferBorder(radius: radius * t, chamfer: chamfer * t, side: side.scale(t));

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);
}
