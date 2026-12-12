import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../shared/components/hero_surface.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import 'destination_bar.dart';
import 'hero_header.dart';
import 'speed_block.dart';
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
  });

  final UnitSystem units;
  final bool use24Hour;
  final VoidCallback onToggleClock;
  final VoidCallback onOpenGarage;
  final VoidCallback onOpenDrivingMode;
  final VoidCallback onOpenNavigation;
}

/// The fixed, chamfered hero: optional header, the vehicle stage beside
/// the speed block, and optional destination bar. Layouts choose which
/// parts live inside the hero and which sit outside it.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    required this.actions,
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

  final HeroActions actions;
  final bool showHeader;
  final bool showDestinations;
  final double speedFontSize;
  final double destinationHeight;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => HeroSurface(
    padding: padding,
    child: LayoutBuilder(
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
    ),
  );
}
