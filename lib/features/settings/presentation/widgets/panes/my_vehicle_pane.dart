import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../shared/components/hero_surface.dart';
import '../../../../vehicle/domain/entities/vehicle_catalogue.dart';
import '../../../../vehicle/domain/entities/vehicle_profile.dart';
import '../../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../../../../vehicle/presentation/widgets/vehicle_artwork.dart';
import '../../../../vehicle/presentation/widgets/vehicle_preview.dart';
import '../settings_rows.dart';

/// Settings › My vehicle (spec §5.4, mockup 20), phase 1: the chamfered
/// "Your car" card with Open Garage. The OBD-II, TPMS, camera, reminder and
/// places rows of the mockup come in later phases and are left out rather
/// than faked.
class MyVehiclePane extends StatelessWidget {
  const MyVehiclePane({super.key});

  @override
  Widget build(BuildContext context) =>
      const Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_YourCarCard()]);
}

/// Mockup 20's `.panel.cut` car card: photo or illustration, make, model
/// and generation years, paint · finish, and Open Garage.
class _YourCarCard extends StatelessWidget {
  const _YourCarCard();

  /// Mockup 20: a 270 dp car column on a card about 120 dp tall.
  static const double _carWidth = 270;
  static const double _carHeight = 92;

  /// Mockup 20's car has only a faint ground shadow (no Garage stage).
  static const double _carShadowOpacity = 0.3;

  /// Below this pane width the card stacks (portrait phones).
  static const double _stackBelow = 560;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MyVehicleCubit>().state;
    final vehicle = state.vehicle;
    final car = SizedBox(
      width: _carWidth,
      height: _carHeight,
      child: !state.loaded
          ? null
          : VehiclePreview(
              vehicle: vehicle,
              showPlatform: false,
              dropShadowOpacity: _carShadowOpacity,
              placeholder: const VehicleArtwork(
                bodyStyle: VehicleBodyStyle.hatchback,
                showPlatform: false,
                dropShadowOpacity: _carShadowOpacity,
              ),
            ),
    );
    final details = _CarDetails(state: state);
    final openGarage = SettingsPillButton(
      key: const ValueKey('open-garage'),
      label: 'Open Garage',
      leading: const SettingsPillDot(),
      prominent: true,
      onPressed: () => context.push(FeatureDestination.vehicle.path),
    );
    return HeroSurface(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
      showGlow: false,
      accentWash: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < _stackBelow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: car),
                const SizedBox(height: AppSpacing.sm),
                details,
                const SizedBox(height: AppSpacing.md),
                openGarage,
              ],
            );
          }
          return Row(
            children: [
              car,
              const SizedBox(width: AppSpacing.lg + AppSpacing.xs),
              Expanded(child: details),
              const SizedBox(width: AppSpacing.lg),
              openGarage,
            ],
          );
        },
      ),
    );
  }
}

class _CarDetails extends StatelessWidget {
  const _CarDetails({required this.state});

  final MyVehicleState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final vehicle = state.vehicle;
    final muted = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SettingsSectionLabel('Your car'),
        const SizedBox(height: AppSpacing.xxs),
        if (!state.loaded)
          // The first lookup is still running: no "Not set up" flash.
          Text(
            '—',
            maxLines: 1,
            style: text.headlineSmall?.copyWith(color: colors.onSurfaceVariant),
          )
        else if (vehicle == null) ...[
          Text(
            'Set up your car',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.headlineSmall,
          ),
          Text(
            'Pick your make, model and paint in the Garage',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
        ] else ...[
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: vehicle.title),
                TextSpan(
                  text: ' ${vehicle.generation.yearsLabel}',
                  style: TextStyle(color: colors.onSurfaceVariant, fontWeight: FontWeight.w400),
                ),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.headlineSmall,
          ),
          Text(_paintLine(vehicle), maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
        ],
      ],
    );
  }

  /// "Gray Metallic · Gloss", or "Your photo" when the car is a photo.
  static String _paintLine(ResolvedVehicle vehicle) => [
    vehicle.paintName ?? 'No paint colour chosen',
    if (vehicle.usesPhoto) 'your photo' else vehicle.finish.label,
  ].join(' · ');
}
