import 'package:equatable/equatable.dart';

import 'vehicle_catalogue.dart';

/// The vehicle the user saved in the Garage, by catalogue ids.
///
/// Ids rather than copies, so catalogue corrections reach saved vehicles.
/// Ids that no longer resolve are dropped when resolving (see
/// [VehicleProfile.resolve]) instead of failing.
final class VehicleProfile extends Equatable {
  const VehicleProfile({
    required this.makeId,
    required this.modelId,
    required this.year,
    this.variantId,
    this.paintId,
    this.customArgb,
    this.finish = PaintFinish.gloss,
    this.photoPath,
  });

  final String makeId;
  final String modelId;
  final int year;
  final String? variantId;

  /// A paint from the generation's list. Ignored when [customArgb] is set.
  final String? paintId;

  /// A colour the user picked with "Custom colour" (opaque ARGB).
  final int? customArgb;
  final PaintFinish finish;

  /// A user-provided picture of their vehicle, stored in app storage. When
  /// set, previews show it instead of the illustration.
  final String? photoPath;

  /// Looks the ids up in [catalogue]. Returns `null` when the make, model
  /// or year no longer exists; an unknown variant is dropped and an unknown
  /// paint falls back to the generation's default.
  ResolvedVehicle? resolve(VehicleCatalogue catalogue, {required int currentYear}) {
    final make = catalogue.make(makeId);
    final model = make?.model(modelId);
    final generation = model?.generationFor(year, currentYear);
    if (make == null || model == null || generation == null) return null;
    return ResolvedVehicle(
      make: make,
      model: model,
      generation: generation,
      year: year,
      variant: generation.variant(variantId),
      paint: customArgb != null
          ? null
          : generation.paint(paintId) ?? (paintId == null ? null : generation.defaultPaint),
      customArgb: customArgb,
      finish: finish,
      photoPath: photoPath,
    );
  }

  @override
  List<Object?> get props => [
    makeId,
    modelId,
    year,
    variantId,
    paintId,
    customArgb,
    finish,
    photoPath,
  ];
}

/// A [VehicleProfile] joined with its catalogue entries, ready to display.
final class ResolvedVehicle extends Equatable {
  const ResolvedVehicle({
    required this.make,
    required this.model,
    required this.generation,
    required this.year,
    this.variant,
    this.paint,
    this.customArgb,
    this.finish = PaintFinish.gloss,
    this.photoPath,
  });

  final VehicleMake make;
  final VehicleModel model;
  final VehicleGeneration generation;
  final int year;
  final VehicleVariant? variant;
  final VehiclePaint? paint;
  final int? customArgb;
  final PaintFinish finish;
  final String? photoPath;

  bool get usesPhoto => photoPath != null;

  /// The body colour to draw, or `null` for the neutral illustration.
  int? get bodyArgb => customArgb ?? paint?.argb;

  /// "Gray metallic" / "Custom #7A3CFF", or `null` with no colour chosen.
  String? get paintName => customArgb != null ? customColourName(customArgb!) : paint?.name;

  /// "Toyota Aqua".
  String get title => '${make.name} ${model.name}';

  /// "Toyota Aqua (2011–2021)", as on the Garage's model selector.
  String get titleWithYears => '$title (${generation.yearsLabel})';

  /// "2022 · 1.5 Hybrid".
  String get subtitle => [year.toString(), ?variant?.name].join(' · ');

  @override
  List<Object?> get props => [
    make,
    model,
    generation,
    year,
    variant,
    paint,
    customArgb,
    finish,
    photoPath,
  ];
}

/// "Custom #7A3CFF".
String customColourName(int argb) =>
    'Custom #${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
