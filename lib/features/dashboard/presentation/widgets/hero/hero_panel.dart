import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../shared/components/hero_surface.dart';
import '../../../../settings/domain/entities/app_settings.dart';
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
    super.key,
  });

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
    glowAlignment: showcase ? const Alignment(0.1, 0.6) : const Alignment(-0.45, 0.35),
    child: showcase ? _showcase(context) : _classic(context),
  );

  Widget _showcase(BuildContext context) {
    // The stage starts under the speed number, so the reason chip below it
    // (no fix, mockup 05) floats over the stage's empty top instead of
    // shrinking the car: the car is the same size in mockups 02 and 05.
    final scaler = MediaQuery.textScalerOf(context);
    final labelHeight = scaler.scale(Theme.of(context).textTheme.labelSmall?.fontSize ?? 12) * 1.5;
    final stageTop = labelHeight + speedFontSize * SpeedBlock.headlineLineHeight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                top: stageTop,
                child: VehicleStage(
                  onOpenGarage: actions.onOpenGarage,
                  captionForSavedVehicle: false,
                ),
              ),
              LayoutBuilder(
                builder: (context, constraints) => Row(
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
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topRight,
                        child: HeroTripStats(units: actions.units),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs + AppSpacing.xxs),
        DestinationBar(
          onOpenNavigation: actions.onOpenNavigation,
          onVoice: actions.onOpenVoice,
          height: destinationHeight,
        ),
      ],
    );
  }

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
