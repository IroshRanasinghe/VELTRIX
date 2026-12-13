import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../vehicle/domain/entities/vehicle_catalogue.dart';
import '../../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../../../../vehicle/presentation/widgets/vehicle_artwork.dart';
import '../../../../vehicle/presentation/widgets/vehicle_preview.dart';
import '../home_common.dart';

/// The vehicle on the VELTRIX turntable, with its identity below.
///
/// Shows the vehicle saved in the Garage (its illustration in the chosen
/// colour, or the user's photo). With none saved it shows a generic
/// illustration and says so, rather than implying it is the driver's car.
/// Tapping opens the Garage.
class VehicleStage extends StatelessWidget {
  const VehicleStage({
    required this.onOpenGarage,
    this.showCaption = true,
    this.captionForSavedVehicle = true,
    this.showPlatform = true,
    this.carScale = 1,
    super.key,
  });

  final VoidCallback onOpenGarage;
  final bool showCaption;

  /// Off on the wide hero (mockup 02 draws the saved car bare). The generic
  /// illustration always says what it is, so it keeps its caption.
  final bool captionForSavedVehicle;

  /// The artwork's own turntable. Off where the screen draws its own rings
  /// (the wide hero, mockup 02).
  final bool showPlatform;

  /// See [VehiclePreview.carScale].
  final double carScale;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = context.watch<MyVehicleCubit>().state;
    final vehicle = state.vehicle;
    final semantics = vehicle == null
        ? 'Vehicle not set up. Generic illustration. Open Garage'
        : '${vehicle.title}, ${vehicle.year}. '
              '${vehicle.usesPhoto ? 'Your photo' : 'Illustration'}. Open Garage';
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpenGarage,
        borderRadius: AppRadius.lgAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: !state.loaded
                  ? const SizedBox.expand()
                  : VehiclePreview(
                      vehicle: vehicle,
                      showPlatform: showPlatform,
                      carScale: carScale,
                      placeholder: VehicleArtwork(
                        bodyStyle: VehicleBodyStyle.hatchback,
                        showPlatform: showPlatform,
                        carScale: carScale,
                      ),
                    ),
            ),
            if (showCaption && (vehicle == null || captionForSavedVehicle)) ...[
              const SizedBox(height: AppSpacing.xs),
              Eyebrow(
                vehicle == null
                    ? 'My vehicle · generic illustration'
                    : vehicle.usesPhoto
                    ? 'My vehicle · your photo'
                    : 'My vehicle · ${vehicle.paintName ?? 'illustration'}',
              ),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      vehicle == null ? 'Not set up' : '${vehicle.title} · ${vehicle.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.titleMedium,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      vehicle == null ? 'Open Garage ›' : 'Garage ›',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodySmall?.copyWith(color: colors.primary),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
