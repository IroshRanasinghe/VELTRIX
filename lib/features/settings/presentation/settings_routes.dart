import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import 'pages/settings_page.dart';

/// Settings groups (spec §4.2, §5.4). Each has its own deep-linkable path
/// under [AppRoutes.settings].
///
/// Phase 1 ships four of the mockups' seven groups; Media & start-up,
/// Places and Status & permissions come with their features.
enum SettingsGroup {
  appearance('Appearance', Icons.contrast_rounded, 'appearance'),
  driving('Driving', Icons.speed_rounded, 'driving'),
  myVehicle('My vehicle', Icons.directions_car_filled_rounded, 'my-vehicle'),
  places('Places', Icons.my_location_rounded, 'places'),
  about('About', Icons.info_outline_rounded, 'about');

  const SettingsGroup(this.label, this.icon, this._segment);

  final String label;
  final IconData icon;
  final String _segment;

  String get path => '${AppRoutes.settings}/$_segment';
}

/// `/settings` (the list, or Appearance on wide layouts) and one sibling
/// route per group, so the wide layout can swap groups with
/// `context.replace` (one history entry) and portrait can push them.
final List<RouteBase> settingsRoutes = [
  GoRoute(path: AppRoutes.settings, name: 'settings', builder: (_, _) => const SettingsPage()),
  for (final group in SettingsGroup.values)
    GoRoute(
      path: group.path,
      name: 'settings-${group.name}',
      builder: (_, _) => SettingsPage(group: group),
    ),
];
