import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../navigation/domain/maps_app.dart';
import '../../../../navigation/domain/maps_launcher.dart';
import '../../../../places/domain/entities/saved_place.dart';
import '../../../../places/presentation/bloc/places_cubit.dart';
import '../../../../settings/presentation/settings_routes.dart';
import 'atlas_handoff.dart';

/// Home, Work, Fuel and Parking as rounded tiles (mockup 03, "Atlas").
///
/// Home and Work open the saved address in the maps app; when one is not
/// set the tile says "Tap to set" and opens Settings › Places. Fuel and
/// Parking open a nearby search. Nothing is typed here: the address lives in
/// Places, and nothing is sent to a maps app until the driver taps a tile.
class QuickPlaces extends StatelessWidget {
  const QuickPlaces({required this.columns, this.launcher, this.fill = false, super.key})
    : assert(columns > 0, 'columns must be positive');

  /// Tiles per row: 2 in the Atlas side panel (a 2×2 grid).
  final int columns;

  /// Stretch the rows into a bounded height (Atlas on short screens, where
  /// the column has nothing else), once the tiles fit at their natural
  /// height: up to 1.5 × that height, with the grid centred in any space
  /// left. A column too short for the natural height scrolls instead.
  /// Otherwise the grid keeps its natural height.
  final bool fill;

  /// Maps hand-off, injectable for tests; defaults to the DI-registered one.
  final MapsLauncher? launcher;

  static const double _tileHeight = 64;

  /// How far [fill] stretches a tile: 1.5 × its natural height.
  static const double _maxStretch = 1.5;

  @override
  Widget build(BuildContext context) {
    final places = context.select<PlacesCubit, Map<PlaceSlot, SavedPlace>>((c) => c.state);
    final tiles = <_PlaceTile>[
      _placeTile(context, places, PlaceSlot.home, 'Home', Icons.home_rounded),
      _placeTile(context, places, PlaceSlot.work, 'Work', Icons.work_rounded),
      _PlaceTile(
        icon: Icons.local_gas_station_rounded,
        title: 'Fuel',
        subtitle: 'Nearby',
        semanticLabel: 'Fuel stations nearby. Open in maps',
        onTap: () => handOffToMaps(
          context,
          (l, app) => l.searchNearby(NearbyKind.fuel, preferred: app),
          launcher: launcher,
        ),
      ),
      _PlaceTile(
        icon: Icons.local_parking_rounded,
        title: 'Parking',
        subtitle: 'Nearby',
        semanticLabel: 'Parking nearby. Open in maps',
        onTap: () => handOffToMaps(
          context,
          (l, app) => l.searchNearby(NearbyKind.parking, preferred: app),
          launcher: launcher,
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final flex = _columnFlex(context, tiles, constraints.maxWidth);
        final rows = (tiles.length / columns).ceil();
        final gaps = (rows - 1) * _gap;
        final bounded = constraints.maxHeight.isFinite;
        final stretch = fill && bounded && constraints.maxHeight >= rows * _tileHeight + gaps;
        Widget row(int start) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var c = 0; c < columns; c++) ...[
              if (c > 0) const SizedBox(width: _gap),
              Expanded(
                flex: flex[c],
                // A short last row keeps the same tile widths.
                child: start + c < tiles.length ? tiles[start + c] : const SizedBox.shrink(),
              ),
            ],
          ],
        );
        if (stretch) {
          // Taller tiles up to [_maxStretch], then the grid sits centred
          // (mockup 25's density without over-tall tiles).
          final rowHeight = math.min(
            (constraints.maxHeight - gaps) / rows,
            _tileHeight * _maxStretch,
          );
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var start = 0; start < tiles.length; start += columns) ...[
                  if (start > 0) const SizedBox(height: _gap),
                  SizedBox(height: rowHeight, child: row(start)),
                ],
              ],
            ),
          );
        }
        final grid = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var start = 0; start < tiles.length; start += columns) ...[
              if (start > 0) const SizedBox(height: _gap),
              IntrinsicHeight(child: row(start)),
            ],
          ],
        );
        // Asked to fill a column shorter than the tiles: they keep their
        // natural height and the column scrolls, rather than overflowing.
        return fill && bounded ? SingleChildScrollView(child: grid) : grid;
      },
    );
  }

  /// Column widths sized to their content (mockup 03: Home ≈ 170, Work
  /// ≈ 128 dp), so a one-word address such as "Dehiattakandiya" is never
  /// broken mid-word: each column gets what its widest tile needs, and spare
  /// width is shared in the same proportion.
  List<int> _columnFlex(BuildContext context, List<_PlaceTile> tiles, double width) {
    if (columns == 1 || !width.isFinite) return List.filled(columns, 1);
    final needs = List<double>.filled(columns, 0);
    for (final (i, tile) in tiles.indexed) {
      final c = i % columns;
      needs[c] = math.max(needs[c], _PlaceTile.neededWidth(context, tile));
    }
    final total = needs.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return List.filled(columns, 1);
    // Proportional to need: exact when there is room, a fair squeeze when not.
    return [for (final need in needs) math.max(1, (need / total * 1000).round())];
  }

  /// The mockup's 10 px gap, on the 4-pt scale.
  static const double _gap = AppSpacing.sm + AppSpacing.xxs;

  _PlaceTile _placeTile(
    BuildContext context,
    Map<PlaceSlot, SavedPlace> places,
    PlaceSlot slot,
    String title,
    IconData icon,
  ) {
    final place = places[slot];
    if (place == null) {
      return _PlaceTile(
        icon: icon,
        title: title,
        subtitle: 'Tap to set',
        semanticLabel: '$title not set. Set the address in Places',
        onTap: () => context.push(SettingsGroup.places.path),
      );
    }
    final address = place.address.split(RegExp(r'\s*[\r\n]+\s*')).join(', ');
    return _PlaceTile(
      icon: icon,
      title: title,
      subtitle: address,
      semanticLabel: '$title, $address. Open in maps',
      onTap: () => handOffToMaps(
        context,
        (l, app) => l.navigateTo(place.address, preferred: app),
        launcher: launcher,
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String semanticLabel;
  final VoidCallback onTap;

  static const double _padding = AppSpacing.sm + AppSpacing.xxs;
  static const double _iconBox = 38;

  static TextStyle? _titleStyle(BuildContext context) => context.textStyles.titleMedium?.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: context.colors.onSurface,
  );

  static TextStyle? _subtitleStyle(BuildContext context) =>
      context.textStyles.bodySmall?.copyWith(fontSize: 11, color: context.colors.onSurfaceVariant);

  /// Width that shows [tile]'s title and its longest subtitle word whole.
  static double neededWidth(BuildContext context, _PlaceTile tile) {
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    final words = tile.subtitle.split(RegExp(r'\s+'));
    final text = [
      measure(tile.title, _titleStyle(context)),
      for (final word in words) measure(word, _subtitleStyle(context)),
    ].reduce(math.max);
    return _padding * 2 + _iconBox + AppSpacing.sm + text + 1;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: QuickPlaces._tileHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _padding),
              child: Row(
                children: [
                  Container(
                    width: _iconBox,
                    height: _iconBox,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.15),
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(icon, size: 20, color: colors.primary),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _titleStyle(context),
                        ),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _subtitleStyle(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
