import 'package:equatable/equatable.dart';

/// Silhouette family a vehicle is drawn with. VELTRIX artwork is drawn per
/// body style, not per model, so it is an illustration of the *kind* of car
/// rather than an exact model render.
///
/// Adding a style: add it here and give it a geometry in
/// `presentation/widgets/vehicle_artwork.dart`. Unknown styles in catalogue
/// data fall back to [hatchback].
enum VehicleBodyStyle {
  hatchback('Hatchback', 'a hatchback'),
  tallWagon('Tall wagon', 'a tall wagon'),
  liftback('Liftback', 'a liftback'),
  sedan('Sedan', 'a sedan'),
  compactSuv('Compact SUV', 'a compact SUV'),
  suv('SUV', 'an SUV');

  const VehicleBodyStyle(this.label, this.withArticle);

  final String label;

  /// For sentences: "Illustration of an SUV".
  final String withArticle;

  static VehicleBodyStyle parse(String? name) =>
      values.firstWhere((style) => style.name == name, orElse: () => VehicleBodyStyle.hatchback);
}

/// The finish the user picks in the Garage (Gloss · Metallic · Matte). It
/// changes the preview's shading only: no preview is a calibrated
/// reproduction of a factory paint.
enum PaintFinish {
  gloss('Gloss'),
  metallic('Metallic'),
  matte('Matte');

  const PaintFinish(this.label);

  final String label;

  static PaintFinish parse(String? name) =>
      values.firstWhere((finish) => finish.name == name, orElse: () => PaintFinish.gloss);
}

/// An exterior colour offered for a generation. [name] is a descriptive
/// colour name (e.g. "Pearl white"), not a manufacturer paint code, unless
/// the catalogue marks the generation's paints as [VehicleGeneration.paintsVerified].
final class VehiclePaint extends Equatable {
  const VehiclePaint({required this.id, required this.name, required this.argb});

  final String id;
  final String name;
  final int argb;

  @override
  List<Object?> get props => [id, name, argb];
}

/// A trim / powertrain combination, e.g. "1.5 Hybrid · 4WD".
final class VehicleVariant extends Equatable {
  const VehicleVariant({required this.id, required this.name, this.description});

  final String id;
  final String name;
  final String? description;

  @override
  List<Object?> get props => [id, name, description];
}

/// One generation of a model: a year range sharing a body, variants and
/// paints. A model with a facelift that changes none of these keeps one
/// generation.
final class VehicleGeneration extends Equatable {
  const VehicleGeneration({
    required this.id,
    required this.label,
    required this.yearFrom,
    required this.bodyStyle,
    this.yearTo,
    this.variants = const [],
    this.paints = const [],
    this.paintsVerified = false,
  });

  final String id;

  /// Short generation label, e.g. "2nd generation".
  final String label;
  final int yearFrom;

  /// Last model year, or `null` while still in production.
  final int? yearTo;
  final VehicleBodyStyle bodyStyle;
  final List<VehicleVariant> variants;

  /// Offered colours, the first being the default.
  final List<VehiclePaint> paints;

  /// Paint names and colours were checked against manufacturer data. When
  /// false the UI calls them descriptive colours.
  final bool paintsVerified;

  /// Years this generation covers, newest first. Open-ended generations run
  /// to [currentYear].
  List<int> years(int currentYear) {
    final last = yearTo ?? currentYear;
    if (last < yearFrom) return [yearFrom];
    return [for (var year = last; year >= yearFrom; year--) year];
  }

  bool covers(int year, int currentYear) => year >= yearFrom && year <= (yearTo ?? currentYear);

  /// "2021–" (still sold) / "2011–2021", as in garage-v3.
  String get yearsLabel => '$yearFrom–${yearTo ?? ''}';

  VehicleVariant? variant(String? id) => _find(variants, (v) => v.id == id);

  VehiclePaint? paint(String? id) => _find(paints, (p) => p.id == id);

  VehiclePaint? get defaultPaint => paints.isEmpty ? null : paints.first;

  @override
  List<Object?> get props => [
    id,
    label,
    yearFrom,
    yearTo,
    bodyStyle,
    variants,
    paints,
    paintsVerified,
  ];
}

/// A model's side image and its paint mask, as in the garage-v3 mockup:
/// the chosen colour is multiplied onto [base] through [paintMask].
final class VehicleImage extends Equatable {
  const VehicleImage({required this.base, required this.paintMask});

  /// Asset path of the car seen from the side, transparent background.
  final String base;

  /// Asset path of a same-size mask whose opaque pixels are the paintwork.
  final String paintMask;

  @override
  List<Object?> get props => [base, paintMask];
}

final class VehicleModel extends Equatable {
  const VehicleModel({required this.id, required this.name, required this.generations, this.image});

  final String id;
  final String name;

  /// The model's picture; `null` falls back to the generic illustration.
  final VehicleImage? image;

  /// Oldest first.
  final List<VehicleGeneration> generations;

  /// Every year any generation covers, newest first, without duplicates.
  List<int> years(int currentYear) {
    final all = {for (final generation in generations) ...generation.years(currentYear)}.toList()
      ..sort((a, b) => b.compareTo(a));
    return all;
  }

  /// The generation sold in [year]. When two overlap (a changeover year),
  /// the newer one wins.
  VehicleGeneration? generationFor(int year, int currentYear) {
    for (final generation in generations.reversed) {
      if (generation.covers(year, currentYear)) return generation;
    }
    return null;
  }

  VehicleGeneration? generation(String? id) => _find(generations, (g) => g.id == id);

  /// The newest generation, used for model thumbnails.
  VehicleGeneration? get latest => generations.isEmpty ? null : generations.last;

  String get yearsLabel {
    if (generations.isEmpty) return '';
    final from = generations.first.yearFrom;
    final to = generations.last.yearTo;
    return '$from–${to ?? ''}';
  }

  @override
  List<Object?> get props => [id, name, generations, image];
}

final class VehicleMake extends Equatable {
  const VehicleMake({required this.id, required this.name, required this.models});

  final String id;
  final String name;
  final List<VehicleModel> models;

  VehicleModel? model(String? id) => _find(models, (m) => m.id == id);

  @override
  List<Object?> get props => [id, name, models];
}

/// Every vehicle the Garage offers. Loaded from data (see
/// `VehicleCatalogueRepository`), never hard-coded in widgets.
final class VehicleCatalogue extends Equatable {
  const VehicleCatalogue({required this.makes, this.version = 1});

  static const empty = VehicleCatalogue(makes: []);

  final int version;
  final List<VehicleMake> makes;

  bool get isEmpty => makes.isEmpty;

  VehicleMake? make(String? id) => _find(makes, (m) => m.id == id);

  int get modelCount => makes.fold(0, (sum, make) => sum + make.models.length);

  @override
  List<Object?> get props => [version, makes];
}

T? _find<T>(List<T> items, bool Function(T) test) {
  for (final item in items) {
    if (test(item)) return item;
  }
  return null;
}
