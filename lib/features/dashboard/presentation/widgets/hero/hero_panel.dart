import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../shared/components/hero_surface.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../home_common.dart';
import 'destination_bar.dart';
import 'hero_header.dart';
import 'speed_block.dart';
import 'trip_stats.dart';
import 'vehicle_stage.dart';

/// Callbacks and preferences every hero composition needs.
@immutable
class HeroActions {
  const HeroActions({
    required this.units,
    required this.use24Hour,
    required this.onToggleClock,
    required this.onOpenGarage,
    required this.onOpenDrivingMode,
    required this.onOpenNavigation,
    required this.onOpenStatus,
    required this.onOpenVoice,
  });

  final UnitSystem units;
  final bool use24Hour;
  final VoidCallback onToggleClock;
  final VoidCallback onOpenGarage;
  final VoidCallback onOpenDrivingMode;
  final VoidCallback onOpenNavigation;

  /// Vehicle & device status (the GPS reason chip's "Check status ›").
  final VoidCallback onOpenStatus;

  /// The voice assistant ("Where to?"'s mic).
  final VoidCallback onOpenVoice;
}

/// The fixed, chamfered hero. Layouts choose which parts live inside it:
///
/// - [showcase] (wide landscape, mockups 02 and 05): speed top left, the
///   trip computer top right, the car large on its turntable below, then
///   "Where to?" with the mic and the Home and Work chips. No header: the
///   clock and date are in the status bar, weather in the right column.
/// - otherwise: optional header, the vehicle stage beside (or above, when
///   [stacked]) the speed block, and an optional destination bar.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    required this.actions,
    this.showcase = false,
    this.showHeader = true,
    this.showDestinations = true,
    this.speedFontSize = 124,
    this.destinationHeight = 56,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.stacked = false,
    this.phone = false,
    super.key,
  });

  /// The phone card (mockup 26): the car across the top, then the speed at
  /// the left and the trip lines at the right. Takes its natural height.
  final bool phone;

  /// Vehicle above speed instead of beside it, for narrow phones.
  final bool stacked;

  /// The wide landscape composition (see the class docs).
  final bool showcase;

  final HeroActions actions;
  final bool showHeader;
  final bool showDestinations;
  final double speedFontSize;
  final double destinationHeight;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => HeroSurface(
    padding: padding,
    // The glow sits low behind the car (mockup 02's radial wash).
    glowAlignment: showcase || phone ? const Alignment(0.1, 0.6) : const Alignment(-0.45, 0.35),
    child: phone
        ? _phone(context)
        : showcase
        ? _showcase(context)
        : _classic(context),
  );

  Widget _phone(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Mockup 26's `.car`: a 3:1 box across the card.
        SizedBox(
          height: constraints.maxWidth / 3,
          child: VehicleStage(
            onOpenGarage: actions.onOpenGarage,
            captionForSavedVehicle: false,
            showPlatform: false,
            carScale: _containScale,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: SpeedBlock(
                units: actions.units,
                onOpenDrivingMode: actions.onOpenDrivingMode,
                onOpenStatus: actions.onOpenStatus,
                maxSpeedFontSize: speedFontSize,
                headline: true,
                showLabel: false,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            HeroTripLine(units: actions.units),
          ],
        ),
      ],
    ),
  );

  Widget _showcase(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final labelHeight = scaler.scale(Eyebrow.fontSize) * 1.5;
    // The speed number's bottom: the car may not rise above it, so the
    // reason chip below the number (no fix, mockup 05) floats over the
    // car box's empty top and the car keeps its size.
    final numberBottom = labelHeight + speedFontSize * SpeedBlock.headlineLineHeight;
    final inset = padding.resolve(Directionality.of(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Mockup 02's `.car`: a 3:1 box 10 px wider than the content
              // on each side, resting on "Where to?".
              final boxWidth = constraints.maxWidth + _carOverhang * 2;
              final boxHeight = math.min(
                boxWidth / 3,
                math.max(0.0, constraints.maxHeight - numberBottom),
              );
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -inset.left,
                    right: -inset.right,
                    bottom: 0,
                    height: boxHeight,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _HeroTurntablePainter(
                          accent: Theme.of(context).colorScheme.primary,
                          scale: boxWidth / _mockupCarWidth,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -_carOverhang,
                    right: -_carOverhang,
                    bottom: boxHeight * _groundLift,
                    height: boxHeight,
                    child: VehicleStage(
                      onOpenGarage: actions.onOpenGarage,
                      captionForSavedVehicle: false,
                      showPlatform: false,
                      carScale: _containScale,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SpeedBlock(
                          units: actions.units,
                          onOpenDrivingMode: actions.onOpenDrivingMode,
                          onOpenStatus: actions.onOpenStatus,
                          maxSpeedFontSize: speedFontSize,
                          headline: true,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
                        child: HeroTripStats(units: actions.units),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: _carGap),
        DestinationBar(
          onOpenNavigation: actions.onOpenNavigation,
          onVoice: actions.onOpenVoice,
          height: destinationHeight,
        ),
      ],
    );
  }

  /// Mockup 02: `.car { margin: auto -10px 6px }`.
  static const double _carOverhang = 10;
  static const double _carGap = 6;

  /// Mockup 02's car box width at 1280×720, which its ring sizes refer to.
  static const double _mockupCarWidth = 735;

  /// `VehicleArtwork` without its platform fits a photo at
  /// `0.96 / (1 + 0.02 × aspect)` of its box height × aspect; this undoes
  /// that so the photo is contained in the box like the mockup's
  /// `object-fit: contain` (aspect ≈ 2.8–3).
  static const double _containScale = 1.1;

  /// `VehicleArtwork` stands the photo's transparent ground margin on its
  /// floor, which puts the car this share of the box lower than the
  /// mockup's centred `contain`; the box is lifted to match (10 px at
  /// 1280×720).
  static const double _groundLift = 0.04;

  Widget _classic(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = constraints.maxWidth >= 700 ? AppSpacing.xl : AppSpacing.md;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader) ...[
            HeroHeader(
              units: actions.units,
              use24Hour: actions.use24Hour,
              onToggleClock: actions.onToggleClock,
            ),
            SizedBox(height: gap / 2),
          ],
          Expanded(
            child: Flex(
              direction: stacked ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: stacked ? 4 : 11,
                  child: LayoutBuilder(
                    builder: (context, stage) => VehicleStage(
                      onOpenGarage: actions.onOpenGarage,
                      showCaption: stage.maxHeight >= 150 && stage.maxWidth >= 200,
                    ),
                  ),
                ),
                SizedBox(width: stacked ? 0 : gap, height: stacked ? AppSpacing.sm : 0),
                Expanded(
                  flex: stacked ? 5 : 9,
                  child: SpeedBlock(
                    units: actions.units,
                    onOpenDrivingMode: actions.onOpenDrivingMode,
                    onOpenStatus: actions.onOpenStatus,
                    maxSpeedFontSize: speedFontSize,
                  ),
                ),
              ],
            ),
          ),
          if (showDestinations) ...[
            SizedBox(height: gap / 2),
            DestinationBar(onOpenNavigation: actions.onOpenNavigation, height: destinationHeight),
          ],
        ],
      );
    },
  );
}

/// Mockup 02's `.plat` rings under the car: a solid outer ring (80 % of the
/// hero's width, 80 px tall, Ion at 14 %) and a dashed inner one (56 %,
/// 52 px, 28 %), their bottoms 14 and 26 px above the car box's bottom.
/// Measured at 1280×720 and scaled with the car box.
class _HeroTurntablePainter extends CustomPainter {
  const _HeroTurntablePainter({required this.accent, required this.scale});

  final Color accent;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (widthShare, height, lift, alpha, dashed) in const [
      (0.8, 80.0, 14.0, 0.14, false),
      (0.56, 52.0, 26.0, 0.28, true),
    ]) {
      final bottom = size.height - lift * scale;
      final ring = Rect.fromLTRB(
        size.width * (1 - widthShare) / 2,
        bottom - height * scale,
        size.width * (1 + widthShare) / 2,
        bottom,
      );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = accent.withValues(alpha: alpha);
      if (!dashed) {
        canvas.drawOval(ring, paint);
        continue;
      }
      const dashes = 90;
      const step = 2 * math.pi / dashes;
      for (var i = 0; i < dashes; i++) {
        canvas.drawArc(ring, i * step, step * 0.5, false, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HeroTurntablePainter old) => old.accent != accent || old.scale != scale;
}
