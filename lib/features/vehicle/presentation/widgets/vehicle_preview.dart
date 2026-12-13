import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../domain/entities/vehicle_profile.dart';
import 'vehicle_artwork.dart';

/// The best available picture of [vehicle]: the user's own photo when set,
/// otherwise the VELTRIX illustration of its body style in its colour.
///
/// Handles every state: no vehicle ([placeholder]), a photo that is still
/// decoding (loading), and a photo that can no longer be read (unavailable,
/// falling back to the illustration with an explanation).
class VehiclePreview extends StatelessWidget {
  const VehiclePreview({
    required this.vehicle,
    this.placeholder,
    this.showPlatform = true,
    this.tintPlatform = false,
    this.carScale = 1,
    this.dropShadowOpacity = VehicleArtwork.defaultDropShadowOpacity,
    super.key,
  });

  final ResolvedVehicle? vehicle;

  /// Shown when there is no vehicle; defaults to the bare turntable.
  final Widget? placeholder;
  final bool showPlatform;
  final bool tintPlatform;
  final double carScale;

  /// See [VehicleArtwork.dropShadowOpacity].
  final double dropShadowOpacity;

  @override
  Widget build(BuildContext context) {
    final vehicle = this.vehicle;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Widget child;
    if (vehicle == null) {
      child = KeyedSubtree(
        key: const ValueKey('empty'),
        child:
            placeholder ??
            CustomPaint(
              size: Size.infinite,
              painter: EmptyStagePainter(accent: context.colors.primary),
            ),
      );
    } else if (vehicle.photoPath case final path?) {
      child = _VehiclePhoto(
        key: ValueKey('photo:$path'),
        path: path,
        fallback: _artwork(vehicle),
        showPlatform: showPlatform,
      );
    } else {
      child = KeyedSubtree(
        key: ValueKey(
          'art:${vehicle.generation.bodyStyle.name}:${vehicle.bodyArgb}:${vehicle.finish.name}',
        ),
        child: _artwork(vehicle),
      );
    }
    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : AppDurations.medium,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: child,
    );
  }

  Widget _artwork(ResolvedVehicle vehicle) => VehicleArtwork(
    bodyStyle: vehicle.generation.bodyStyle,
    image: vehicle.model.image,
    paint: vehicle.bodyArgb == null ? null : Color(vehicle.bodyArgb!),
    finish: vehicle.finish,
    showPlatform: showPlatform,
    tintPlatform: tintPlatform,
    carScale: carScale,
    dropShadowOpacity: dropShadowOpacity,
  );
}

class _VehiclePhoto extends StatelessWidget {
  const _VehiclePhoto({
    required this.path,
    required this.fallback,
    required this.showPlatform,
    super.key,
  });

  final String path;
  final Widget fallback;
  final bool showPlatform;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final image = Image.file(
          File(path),
          fit: BoxFit.contain,
          // Decode near display size, not at full camera resolution.
          cacheWidth: box.maxWidth.isFinite ? (box.maxWidth * dpr).round() : null,
          frameBuilder: (context, child, frame, synchronous) {
            if (synchronous || frame != null) return child;
            return Center(
              child: Semantics(
                label: 'Loading vehicle photo',
                child: const SizedBox.square(
                  dimension: 32,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              ),
            );
          },
          errorBuilder: (context, _, _) => PreviewUnavailable(
            message: 'Your photo can no longer be opened. Showing the illustration.',
            background: fallback,
          ),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            if (showPlatform) CustomPaint(painter: EmptyStagePainter(accent: colors.primary)),
            Padding(
              padding: EdgeInsets.only(bottom: showPlatform ? box.maxHeight * 0.12 : 0),
              child: ClipRRect(borderRadius: AppRadius.lgAll, child: image),
            ),
          ],
        );
      },
    );
  }
}

/// A preview that cannot be shown as asked, with the reason on top of an
/// optional [background].
class PreviewUnavailable extends StatelessWidget {
  const PreviewUnavailable({required this.message, this.background, super.key});

  final String message;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      fit: StackFit.expand,
      children: [
        ?background,
        Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs + AppSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh.withValues(alpha: 0.92),
                borderRadius: AppRadius.pillAll,
                border: Border.all(color: context.semanticColors.warning.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_not_supported_outlined,
                    size: 18,
                    color: context.semanticColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
