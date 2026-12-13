import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../domain/entities/vehicle_catalogue.dart';
import '../../domain/entities/vehicle_profile.dart';
import '../bloc/garage_cubit.dart';
import 'colour_picker_dialog.dart';
import 'garage_pickers.dart';
import 'vehicle_artwork.dart';
import 'vehicle_preview.dart';

/// Sizes from the approved Garage mockup (`garage-v3`, spec §5.2) that the
/// token scale has no value for.
abstract final class GarageMetrics {
  /// Picker column on wide landscape screens.
  static const double pickerWidth = 500;

  /// Picker column padding and section gap on wide screens.
  static const double pickerPaddingX = 22;
  static const double pickerPaddingY = 20;
  static const double pickerGap = 14;

  /// Car model selector row.
  static const double modelSelectorHeight = 64;
  static const double modelThumbWidth = 88;

  /// The mockup's `.car` box: 3 : 1, the image fitted inside.
  static const double carAspect = 3;

  /// Paint medallion diameter (96 on desktop).
  static const double medallion = 90;
  static const double medallionLarge = 96;
  static const int medallionColumns = 4;
  static const double medallionGap = 10;

  /// Paint name under "MY VEHICLE".
  static const double paintNameSize = 32;
  static const double paintNameSizeCompact = 24;

  /// The car on the stage, relative to its natural fit.
  static const double stageCarScale = 1.22;

  /// Ring between a selected medallion and its Ion outline.
  static const double selectedGap = 3;

  /// Room for a two-line paint name under a medallion.
  static const double medallionNameHeight = 29;

  /// The paint dot at the top of a medallion.
  static const double paintDot = 12;
}

/// Shown under every paint preview. Previews are illustrations; no colour
/// is a verified factory paint match.
const paintDisclaimer = 'Preview colour is approximate — not an exact factory paint match.';

// ── Stage ──────────────────────────────────────────────────────────────────

/// The VELTRIX stage: "MY VEHICLE", the paint name, "Make Model (years) ·
/// Finish", the car on the Ion turntable over a glow of its own paint, and
/// the colour disclaimer with the dashboard chip.
class GarageStage extends StatelessWidget {
  const GarageStage({this.compact = false, this.onReset, super.key});

  /// Short screens: smaller paint name and padding.
  final bool compact;

  /// Shows a reset action in the header when set.
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GarageCubit>().state;
    final vehicle = state.preview;
    final colors = context.colors;
    final text = context.textStyles;
    final glow = vehicle?.bodyArgb == null || vehicle!.usesPhoto
        ? colors.primary.withValues(alpha: 0.11)
        : Color(vehicle.bodyArgb!).withValues(alpha: 0.19);
    final headline = switch (vehicle) {
      null => 'Choose your vehicle',
      ResolvedVehicle(usesPhoto: true) => 'Your photo',
      final v => v.paintName ?? v.title,
    };
    final details = vehicle == null
        ? 'Pick a model from the catalogue to see it here.'
        : vehicle.usesPhoto
        ? vehicle.titleWithYears
        : '${vehicle.titleWithYears} · ${vehicle.finish.label}';
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(colors.surface, colors.surfaceContainerLow, 0.4)!, colors.surface],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, 0.56),
            radius: 0.75,
            colors: [glow, glow.withValues(alpha: 0)],
          ),
        ),
        child: Padding(
          padding: compact
              ? const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                )
              : const EdgeInsets.fromLTRB(30, 22, 30, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MY VEHICLE',
                          style: text.labelSmall?.copyWith(
                            letterSpacing: 1.8,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.headlineMedium?.copyWith(
                            fontSize: compact
                                ? GarageMetrics.paintNameSizeCompact
                                : GarageMetrics.paintNameSize,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          details,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (onReset != null && state.saved != null)
                    IconButton(
                      tooltip: 'Reset vehicle',
                      onPressed: onReset,
                      icon: Icon(Icons.restart_alt_rounded, color: colors.onSurfaceVariant),
                    ),
                ],
              ),
              Expanded(
                child: Semantics(
                  image: true,
                  label: _semanticsLabel(vehicle),
                  excludeSemantics: true,
                  child: VehiclePreview(
                    vehicle: vehicle,
                    tintPlatform: true,
                    carScale: GarageMetrics.stageCarScale,
                  ),
                ),
              ),
              _StageFooter(compact: compact),
            ],
          ),
        ),
      ),
    );
  }

  static String _semanticsLabel(ResolvedVehicle? vehicle) {
    if (vehicle == null) return 'No vehicle chosen yet';
    if (vehicle.usesPhoto) return 'Your photo of your ${vehicle.title}';
    final colour = vehicle.paintName == null ? '' : ' in ${vehicle.paintName}';
    return 'Illustration of ${vehicle.generation.bodyStyle.withArticle}$colour, '
        'representing your ${vehicle.title}';
  }
}

class _StageFooter extends StatelessWidget {
  const _StageFooter({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GarageCubit>().state;
    final vehicle = state.preview;
    final colors = context.colors;
    final semantic = context.semanticColors;
    final (icon, label, tint) = switch ((state.saved != null, state.isDirty)) {
      (true, false) => (Icons.check_rounded, 'Shown on dashboard', colors.primary),
      (true, true) => (Icons.circle, 'Unsaved changes', semantic.warning),
      (false, _) when vehicle != null => (Icons.circle, 'Not saved yet', semantic.warning),
      _ => (Icons.circle_outlined, 'Nothing saved', colors.onSurfaceVariant),
    };
    final hint = Row(
      children: [
        Icon(Icons.info_outline_rounded, size: 16, color: colors.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs + 2),
        Flexible(
          child: Text(
            vehicle != null && !vehicle.usesPhoto && vehicle.model.image == null
                ? 'Illustration · $paintDisclaimer'
                : paintDisclaimer,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ],
    );
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: icon == Icons.check_rounded ? 16 : 8, color: tint),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.labelMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < 460
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                hint,
                const SizedBox(height: AppSpacing.sm),
                chip,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: hint),
                const SizedBox(width: AppSpacing.md),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.45),
                  child: chip,
                ),
              ],
            ),
    );
  }
}

// ── Picker ─────────────────────────────────────────────────────────────────

/// Small uppercase section label, as in the mockup ("CAR MODEL").
class GarageLabel extends StatelessWidget {
  const GarageLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.textStyles.labelSmall?.copyWith(
      letterSpacing: 1.8,
      color: context.colors.onSurfaceVariant,
    ),
  );
}

/// "CAR MODEL" and the model selector, which opens the searchable
/// catalogue (model → year → variant).
class ModelSelector extends StatelessWidget {
  const ModelSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GarageCubit>().state;
    final vehicle = state.preview;
    final colors = context.colors;
    final text = context.textStyles;
    final small = vehicle == null
        ? 'Search the catalogue · ${state.catalogue.modelCount} models'
        : 'Change model or search catalogue';
    return Semantics(
      button: true,
      label: vehicle == null
          ? 'Car model: none. Choose from the catalogue'
          : 'Car model: ${vehicle.titleWithYears}, ${vehicle.subtitle}. Change model',
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: () => unawaited(chooseModel(context)),
          child: SizedBox(
            height: GarageMetrics.modelSelectorHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  SizedBox(
                    width: GarageMetrics.modelThumbWidth,
                    child: vehicle == null
                        ? Icon(Icons.directions_car_outlined, color: colors.onSurfaceVariant)
                        : _CarThumb(vehicle: vehicle),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vehicle?.titleWithYears ?? 'Choose your vehicle',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          small,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.expand_more_rounded, color: colors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the catalogue and applies the choice.
Future<void> chooseModel(BuildContext context) async {
  final cubit = context.read<GarageCubit>();
  final choice = await pickCatalogueModel(context, cubit.state);
  if (choice == null) return;
  cubit
    ..selectModel(choice.makeId, choice.modelId, year: choice.year)
    ..selectVariant(choice.variantId);
}

class _CarThumb extends StatelessWidget {
  const _CarThumb({required this.vehicle});

  final ResolvedVehicle vehicle;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: GarageMetrics.carAspect,
    child: VehicleArtwork(
      bodyStyle: vehicle.generation.bodyStyle,
      image: vehicle.model.image,
      paint: vehicle.bodyArgb == null ? null : Color(vehicle.bodyArgb!),
      finish: vehicle.finish,
      showPlatform: false,
    ),
  );
}

/// "PAINT · 12" and the Gloss / Metallic / Matte switch.
class PaintHeader extends StatelessWidget {
  const PaintHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GarageCubit>().state;
    final count = state.generation == null ? null : state.generation!.paints.length + 1;
    final label = GarageLabel(count == null ? 'Paint' : 'Paint · $count');
    FinishSwitch finish({bool expand = false}) => FinishSwitch(
      value: state.draft.finish,
      enabled: state.preview != null && state.draft.photoPath == null,
      onChanged: context.read<GarageCubit>().selectFinish,
      expand: expand,
    );
    // Side by side as in garage-v3; stacked when the picker is too narrow
    // (the switch grows with large text).
    final sideBySide = MediaQuery.textScalerOf(context).scale(_sideBySide);
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= sideBySide
          ? Row(
              children: [
                Expanded(child: label),
                finish(),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                label,
                const SizedBox(height: AppSpacing.sm),
                finish(expand: true),
              ],
            ),
    );
  }

  /// Narrowest picker that fits the label beside the three-way switch at
  /// 1× text.
  static const double _sideBySide = 380;
}

class FinishSwitch extends StatelessWidget {
  const FinishSwitch({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.expand = false,
    super.key,
  });

  final PaintFinish value;
  final ValueChanged<PaintFinish> onChanged;
  final bool enabled;

  /// Fill the width, sharing it between the segments (narrow pickers).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final finish in PaintFinish.values)
              if (expand) Expanded(child: _segment(context, finish)) else _segment(context, finish),
          ],
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, PaintFinish finish) {
    final colors = context.colors;
    final selected = finish == value;
    return Semantics(
      button: true,
      selected: selected,
      label: '${finish.label} finish',
      excludeSemantics: true,
      child: Material(
        type: selected ? MaterialType.canvas : MaterialType.transparency,
        color: selected ? colors.primary : null,
        borderRadius: AppRadius.smAll,
        child: InkWell(
          borderRadius: AppRadius.smAll,
          onTap: enabled ? () => onChanged(finish) : null,
          child: Container(
            // Container (56) is the touch-height target; each segment
            // fills it less the 4 dp inset.
            height: AppSpacing.minTouchTarget - AppSpacing.sm,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                finish.label,
                maxLines: 1,
                style: context.textStyles.labelMedium?.copyWith(
                  color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Four columns of round medallions, each showing the selected model in
/// that paint; the last is Custom colour.
class PaintMedallions extends StatelessWidget {
  const PaintMedallions({this.medallion = GarageMetrics.medallion, super.key});

  final double medallion;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GarageCubit>().state;
    final generation = state.generation;
    final colors = context.colors;
    if (generation == null) {
      return Text(
        'Choose a car model to see its paints.',
        style: context.textStyles.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
      );
    }
    final cubit = context.read<GarageCubit>();
    final usesPhoto = state.draft.photoPath != null;
    final custom = state.draft.customArgb;
    final grid = LayoutBuilder(
      builder: (context, box) {
        // Four across, as in garage-v3; three when four would shrink the
        // discs below the touch target.
        double cellFor(int columns) =>
            (box.maxWidth - GarageMetrics.medallionGap * (columns - 1)) / columns;
        const ringRoom = 2 * GaragePaintMedallion.ring;
        var cell = cellFor(GarageMetrics.medallionColumns);
        if (cell - ringRoom < AppSpacing.minTouchTarget) {
          cell = cellFor(GarageMetrics.medallionColumns - 1);
        }
        final disc = math.max(AppSpacing.minTouchTarget, math.min(medallion, cell - ringRoom));
        return Wrap(
          spacing: GarageMetrics.medallionGap,
          runSpacing: GarageMetrics.medallionGap,
          children: [
            for (final paint in generation.paints)
              SizedBox(
                width: cell,
                child: _PaintTile(
                  name: paint.name,
                  colour: Color(paint.argb),
                  bodyStyle: generation.bodyStyle,
                  image: state.model?.image,
                  finish: state.draft.finish,
                  size: disc,
                  selected: custom == null && paint.id == state.draft.paintId,
                  onTap: () => cubit.selectPaint(paint.id),
                ),
              ),
            SizedBox(
              width: cell,
              child: _PaintTile(
                name: 'Custom colour',
                colour: custom == null ? null : Color(custom),
                bodyStyle: generation.bodyStyle,
                image: state.model?.image,
                finish: state.draft.finish,
                size: disc,
                selected: custom != null,
                custom: true,
                onTap: () async {
                  final picked = await showColourPicker(
                    context,
                    initial: custom != null
                        ? Color(custom)
                        : state.paint == null
                        ? colors.primary
                        : Color(state.paint!.argb),
                  );
                  if (picked != null) cubit.selectCustomColour(picked.toARGB32());
                },
              ),
            ),
          ],
        );
      },
    );
    if (!usesPhoto) return grid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          "Your photo is shown instead of the illustration, so paints can't be applied. "
          'Remove the photo to choose a paint.',
          style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.sm),
        IgnorePointer(child: Opacity(opacity: 0.35, child: grid)),
      ],
    );
  }
}

/// One paint in the grid: the round [GaragePaintMedallion] with the paint
/// name under it. The whole tile is the touch target.
class _PaintTile extends StatelessWidget {
  const _PaintTile({
    required this.name,
    required this.colour,
    required this.bodyStyle,
    required this.finish,
    required this.size,
    required this.selected,
    required this.onTap,
    this.image,
    this.custom = false,
  });

  final String name;
  final Color? colour;
  final VehicleBodyStyle bodyStyle;
  final PaintFinish finish;
  final VehicleImage? image;
  final double size;
  final bool selected;
  final bool custom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: custom && colour == null ? 'Custom colour, pick any colour' : name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Column(
          children: [
            GaragePaintMedallion(
              colour: colour,
              bodyStyle: bodyStyle,
              image: image,
              finish: finish,
              size: size,
              selected: selected,
              custom: custom,
            ),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: GarageMetrics.medallionNameHeight),
              child: Text(
                name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.bodySmall?.copyWith(
                  fontSize: 12,
                  height: 1.2,
                  color: selected ? colors.onSurface : colors.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round paint medallion (garage-v3): the selected model drawn in this
/// paint over a radial glow of the paint, a paint dot, and an ON tag with
/// an Ion ring when selected. Always [size] × [size].
class GaragePaintMedallion extends StatelessWidget {
  const GaragePaintMedallion({
    required this.colour,
    required this.bodyStyle,
    required this.finish,
    required this.size,
    required this.selected,
    this.image,
    this.custom = false,
    super.key,
  });

  /// The model's picture, shown in this paint (garage-v3).
  final VehicleImage? image;

  /// `null` only for an unset Custom colour medallion.
  final Color? colour;
  final VehicleBodyStyle bodyStyle;
  final PaintFinish finish;
  final double size;
  final bool selected;
  final bool custom;

  /// Selection ring offset outside the disc: the 3 dp gap plus the 2 dp ring.
  static const double ring = GarageMetrics.selectedGap + 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final colour = this.colour;
    final Widget disc;
    if (custom && colour == null) {
      disc = DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: [
              context.semanticColors.danger,
              context.semanticColors.warning,
              context.semanticColors.success,
              colors.primary,
              context.semanticColors.info,
              context.semanticColors.danger,
            ],
          ),
        ),
        child: Padding(
          // A rainbow rim: 10 dp on the 90 dp disc, scaled with it.
          padding: EdgeInsets.all(size / 9),
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: colors.surfaceContainerLow),
            child: Center(
              child: Icon(Icons.add_rounded, size: size * 0.3, color: colors.onSurfaceVariant),
            ),
          ),
        ),
      );
    } else {
      disc = DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.outlineVariant),
          gradient: RadialGradient(
            center: const Alignment(0, -0.24),
            radius: 0.72,
            colors: [
              Color.lerp(colors.surfaceContainerLow, colour, 0.55)!,
              colors.surfaceContainerLow,
            ],
          ),
        ),
        child: Stack(
          children: [
            // The car, slightly larger than the disc so it reads at size:
            // garage-v3's `.disc .car{width:118%}` box, whose 3:1 contain
            // fit leaves the ~2.8:1 photo at about 110% of the disc.
            Positioned(
              left: -size * 0.0525,
              right: -size * 0.0525,
              top: size * 0.06,
              bottom: 0,
              child: VehicleArtwork(
                bodyStyle: bodyStyle,
                image: image,
                paint: colour,
                finish: finish,
                showPlatform: false,
              ),
            ),
            // Paint dot on top.
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: size * 0.09),
                child: Container(
                  width: GarageMetrics.paintDot,
                  height: GarageMetrics.paintDot,
                  decoration: BoxDecoration(
                    color: colour,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.onSurface.withValues(alpha: 0.65), width: 1.5),
                  ),
                ),
              ),
            ),
            if (selected)
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: size * 0.09),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      'ON',
                      maxLines: 1,
                      style: context.textStyles.labelSmall?.copyWith(
                        color: colors.onPrimary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return AnimatedScale(
      scale: selected ? 1.04 : 1,
      duration: reduceMotion ? Duration.zero : AppDurations.fast,
      // The disc keeps its footprint; the selection ring (3 dp gap + 2 dp
      // Ion ring + glow) is drawn outside it, as in garage-v3, so selecting
      // doesn't shift the grid.
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (selected)
              Positioned.fill(
                left: -ring,
                top: -ring,
                right: -ring,
                bottom: -ring,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.primary, width: 2),
                    boxShadow: [
                      BoxShadow(color: colors.primary.withValues(alpha: 0.33), blurRadius: 24),
                    ],
                  ),
                ),
              ),
            Positioned.fill(child: ClipOval(child: disc)),
          ],
        ),
      ),
    );
  }
}

/// Every Garage control in one widget — CAR MODEL and its selector, PAINT
/// with the finish switch, the medallions, and the photo / save actions —
/// so it can be locked as a unit while the vehicle is moving.
class GaragePickerPanel extends StatelessWidget {
  const GaragePickerPanel({
    this.compact = false,
    this.medallion = GarageMetrics.medallion,
    this.scrolls = true,
    super.key,
  });

  /// Short screens: tighter padding and gaps.
  final bool compact;

  /// Largest medallion diameter.
  final double medallion;

  /// Landscape side column: the choices scroll and the actions stay pinned
  /// at its foot. When false (portrait) the panel sizes to its content and
  /// sits inside the page's own scroll view, with the actions last.
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final gap = compact || !scrolls ? AppSpacing.md : GarageMetrics.pickerGap;
    final choices = <Widget>[
      const GarageLabel('Car model'),
      SizedBox(height: gap),
      const ModelSelector(),
      SizedBox(height: gap),
      const PaintHeader(),
      SizedBox(height: gap),
      PaintMedallions(medallion: medallion),
    ];
    if (!scrolls) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...choices,
          const SizedBox(height: AppSpacing.lg),
          const GarageActions(),
        ],
      );
    }
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(left: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: compact
            ? const EdgeInsets.all(AppSpacing.md)
            : const EdgeInsets.symmetric(
                horizontal: GarageMetrics.pickerPaddingX,
                vertical: GarageMetrics.pickerPaddingY,
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: ListView(children: choices)),
            SizedBox(height: gap),
            const GarageActions(),
          ],
        ),
      ),
    );
  }
}

/// "Use my own photo" (or "Remove photo") and "Save vehicle", side by side.
class GarageActions extends StatelessWidget {
  const GarageActions({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GarageCubit>().state;
    final cubit = context.read<GarageCubit>();
    final colors = context.colors;
    final hasPhoto = state.draft.photoPath != null;
    const shape = RoundedRectangleBorder(borderRadius: AppRadius.lgAll);
    const height = Size.fromHeight(AppSpacing.minTouchTarget);
    return Row(
      children: [
        if (state.photoSupported) ...[
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: height,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                shape: shape,
                backgroundColor: colors.surfaceContainerHigh,
                foregroundColor: colors.onSurface,
                side: BorderSide(color: colors.outlineVariant),
              ),
              onPressed: state.preview == null || state.pickingPhoto
                  ? null
                  : hasPhoto
                  ? () => unawaited(cubit.removePhoto())
                  : () => unawaited(cubit.pickPhoto()),
              icon: state.pickingPhoto
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(hasPhoto ? Icons.hide_image_outlined : Icons.upload_rounded),
              label: Text(
                hasPhoto ? 'Remove photo' : 'Use my own photo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md - 2),
        ],
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: height,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              shape: shape,
            ),
            onPressed: state.canSave ? () => unawaited(cubit.save()) : null,
            child: state.saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save vehicle', maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
    );
  }
}

/// The catalogue could not be loaded.
class GarageUnavailable extends StatelessWidget {
  const GarageUnavailable({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.garage_outlined, size: 48, color: context.colors.onSurfaceVariant),
          const SizedBox(height: AppSpacing.md),
          Text(
            'The vehicle list is unavailable',
            textAlign: TextAlign.center,
            style: context.textStyles.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'VELTRIX could not read its vehicle catalogue. Your saved vehicle is not affected.',
            textAlign: TextAlign.center,
            style: context.textStyles.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.tonal(
            onPressed: () => unawaited(context.read<GarageCubit>().load()),
            child: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}
