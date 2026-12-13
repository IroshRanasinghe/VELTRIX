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
  const QuickPlaces({required this.columns, this.launcher, super.key})
    : assert(columns > 0, 'columns must be positive');

  /// Tiles per row: 2 in the Atlas side panel (a 2×2 grid).
  final int columns;

  /// Maps hand-off, injectable for tests; defaults to the DI-registered one.
  final MapsLauncher? launcher;

  static const double _tileHeight = 64;

  @override
  Widget build(BuildContext context) {
    final places = context.select<PlacesCubit, Map<PlaceSlot, SavedPlace>>((c) => c.state);
    final tiles = <Widget>[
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var start = 0; start < tiles.length; start += columns)
          Padding(
            padding: EdgeInsets.only(top: start == 0 ? 0 : _gap),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = start; i < math.min(start + columns, tiles.length); i++) ...[
                    if (i > start) const SizedBox(width: _gap),
                    Expanded(child: tiles[i]),
                  ],
                  // A short last row keeps the same tile width.
                  for (var i = tiles.length; i < start + columns; i++) ...[
                    const SizedBox(width: _gap),
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// The mockup's 10 px gap, on the 4-pt scale.
  static const double _gap = AppSpacing.sm + AppSpacing.xxs;

  Widget _placeTile(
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
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + AppSpacing.xxs),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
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
                          style: context.textStyles.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.bodySmall?.copyWith(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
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
