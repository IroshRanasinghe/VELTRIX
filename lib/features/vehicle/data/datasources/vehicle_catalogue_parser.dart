import '../../domain/entities/vehicle_catalogue.dart';

/// Turns catalogue JSON (see `assets/vehicles/catalogue.json`) into
/// entities.
///
/// Lenient by design so one bad entry cannot empty the Garage: entries with
/// a missing id or name, generations with no usable year, and malformed
/// paints are skipped and reported through [onSkipped]. A make or model
/// left with nothing usable is skipped too.
class VehicleCatalogueParser {
  const VehicleCatalogueParser({this.onSkipped});

  final void Function(String reason)? onSkipped;

  /// Throws [FormatException] only when the document itself is not a
  /// catalogue (no `makes` list).
  VehicleCatalogue parse(Map<String, Object?> json) {
    final makes = json['makes'];
    if (makes is! List) throw const FormatException('Vehicle catalogue has no "makes" list');
    final palettes = _palettes(json['palettes']);
    return VehicleCatalogue(
      version: _int(json['version']) ?? 1,
      makes: [for (final raw in makes) ?_make(raw, palettes)],
    );
  }

  Map<String, List<VehiclePaint>> _palettes(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final MapEntry(:key, :value) in raw.entries)
        if (key is String) key: _paints(value, 'palette $key'),
    };
  }

  VehicleMake? _make(Object? raw, Map<String, List<VehiclePaint>> palettes) {
    if (raw is! Map) return _skip('make that is not an object');
    final id = _string(raw['id']);
    final name = _string(raw['name']);
    if (id == null || name == null) return _skip('make without id or name');
    final models = [for (final model in _list(raw['models'])) ?_model(model, palettes, id)];
    if (models.isEmpty) return _skip('make $id with no usable models');
    return VehicleMake(id: id, name: name, models: models);
  }

  VehicleModel? _model(Object? raw, Map<String, List<VehiclePaint>> palettes, String makeId) {
    if (raw is! Map) return _skip('model of $makeId that is not an object');
    final id = _string(raw['id']);
    final name = _string(raw['name']);
    if (id == null || name == null) return _skip('model of $makeId without id or name');
    final generations = [
      for (final generation in _list(raw['generations']))
        ?_generation(generation, palettes, '$makeId/$id'),
    ]..sort((a, b) => a.yearFrom.compareTo(b.yearFrom));
    if (generations.isEmpty) return _skip('model $makeId/$id with no usable generations');
    return VehicleModel(id: id, name: name, generations: generations, image: _image(raw['image']));
  }

  VehicleImage? _image(Object? raw) {
    if (raw is! Map) return null;
    final base = _string(raw['base']);
    final paint = _string(raw['paint']);
    return base == null || paint == null ? null : VehicleImage(base: base, paintMask: paint);
  }

  VehicleGeneration? _generation(
    Object? raw,
    Map<String, List<VehiclePaint>> palettes,
    String modelPath,
  ) {
    if (raw is! Map) return _skip('generation of $modelPath that is not an object');
    final id = _string(raw['id']);
    final yearFrom = _int(raw['yearFrom']);
    final yearTo = _int(raw['yearTo']);
    if (id == null || yearFrom == null) return _skip('generation of $modelPath without id/year');
    if (yearTo != null && yearTo < yearFrom) return _skip('generation $id ends before it starts');
    final palette = _string(raw['palette']);
    final paints = raw.containsKey('paints')
        ? _paints(raw['paints'], 'generation $id')
        : palettes[palette] ?? const <VehiclePaint>[];
    if (palette != null && !palettes.containsKey(palette) && !raw.containsKey('paints')) {
      onSkipped?.call('generation $id refers to unknown palette $palette');
    }
    return VehicleGeneration(
      id: id,
      label: _string(raw['label']) ?? '$yearFrom–${yearTo ?? 'present'}',
      yearFrom: yearFrom,
      yearTo: yearTo,
      bodyStyle: VehicleBodyStyle.parse(_string(raw['bodyStyle'])),
      paintsVerified: raw['paintsVerified'] == true,
      variants: [for (final variant in _list(raw['variants'])) ?_variant(variant)],
      paints: paints,
    );
  }

  VehicleVariant? _variant(Object? raw) {
    if (raw is! Map) return _skip('variant that is not an object');
    final id = _string(raw['id']);
    final name = _string(raw['name']);
    if (id == null || name == null) return _skip('variant without id or name');
    return VehicleVariant(id: id, name: name, description: _string(raw['description']));
  }

  List<VehiclePaint> _paints(Object? raw, String owner) => [
    for (final paint in _list(raw)) ?_paint(paint, owner),
  ];

  VehiclePaint? _paint(Object? raw, String owner) {
    if (raw is! Map) return _skip('paint of $owner that is not an object');
    final id = _string(raw['id']);
    final name = _string(raw['name']);
    final argb = _argb(raw['argb']);
    if (id == null || name == null || argb == null) return _skip('malformed paint in $owner');
    return VehiclePaint(id: id, name: name, argb: argb);
  }

  /// "FFRRGGBB" or "RRGGBB" (opaque), with or without a leading '#'.
  static int? _argb(Object? raw) {
    if (raw is int) return raw;
    if (raw is! String) return null;
    var hex = raw.trim();
    if (hex.startsWith('#')) hex = hex.substring(1);
    if (hex.length == 6) hex = 'FF$hex';
    if (hex.length != 8) return null;
    return int.tryParse(hex, radix: 16);
  }

  static String? _string(Object? raw) => raw is String && raw.trim().isNotEmpty ? raw.trim() : null;

  static int? _int(Object? raw) => raw is int ? raw : null;

  static List<Object?> _list(Object? raw) => raw is List ? raw : const [];

  T? _skip<T>(String reason) {
    onSkipped?.call(reason);
    return null;
  }
}
