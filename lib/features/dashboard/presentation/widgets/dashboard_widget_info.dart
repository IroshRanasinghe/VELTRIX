import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/models/dashboard_layout.dart';

/// Display name and icon of each dashboard widget.
extension DashboardWidgetKindInfo on DashboardWidgetKind {
  String get label => switch (this) {
    DashboardWidgetKind.clock => 'Clock',
    DashboardWidgetKind.weather => 'Weather',
    DashboardWidgetKind.speedometer => 'Speedometer',
    DashboardWidgetKind.compass => 'Compass',
    DashboardWidgetKind.vehicle => 'Trip',
    DashboardWidgetKind.favorites => 'Favorites',
    DashboardWidgetKind.media => 'Music',
    DashboardWidgetKind.navigation => 'Navigation',
    DashboardWidgetKind.battery => 'Battery',
  };

  String get description => switch (this) {
    DashboardWidgetKind.clock => 'Time and date',
    DashboardWidgetKind.weather => 'Conditions where you are',
    DashboardWidgetKind.speedometer => 'GPS speed',
    DashboardWidgetKind.compass => 'Direction of travel',
    DashboardWidgetKind.vehicle => 'Distance, drive time and speeds',
    DashboardWidgetKind.favorites => 'Your app shortcuts',
    DashboardWidgetKind.media => 'Now playing',
    DashboardWidgetKind.navigation => 'Start navigation',
    DashboardWidgetKind.battery => 'Battery voltage and charge',
  };

  IconData get icon => switch (this) {
    DashboardWidgetKind.clock => Icons.schedule_rounded,
    DashboardWidgetKind.weather => Icons.wb_sunny_rounded,
    DashboardWidgetKind.speedometer => Icons.speed_rounded,
    DashboardWidgetKind.compass => Icons.explore_rounded,
    DashboardWidgetKind.vehicle => Icons.route_rounded,
    DashboardWidgetKind.favorites => Icons.apps_rounded,
    DashboardWidgetKind.media => Icons.music_note_rounded,
    DashboardWidgetKind.navigation => Icons.navigation_rounded,
    DashboardWidgetKind.battery => Icons.battery_charging_full_rounded,
  };
}

extension DashboardWidgetSizeInfo on DashboardWidgetSize {
  String get label => switch (this) {
    DashboardWidgetSize.small => 'Small',
    DashboardWidgetSize.wide => 'Wide',
    DashboardWidgetSize.tall => 'Tall',
    DashboardWidgetSize.large => 'Large',
  };
}

/// A launchable favorite: a built-in module or (later) an installed app.
@immutable
class DashboardShortcut {
  const DashboardShortcut({
    required this.id,
    required this.label,
    required this.icon,
    required this.route,
  });

  final String id;
  final String label;
  final IconData icon;
  final String route;

  static const _modulePrefix = 'module:';
  static const settingsId = 'settings';

  /// Every shortcut that can be added to favorites.
  static final List<DashboardShortcut> available = [
    for (final destination in FeatureDestination.values)
      DashboardShortcut(
        id: '$_modulePrefix${destination.name}',
        label: destination.label,
        icon: destination.icon,
        route: destination.path,
      ),
    const DashboardShortcut(
      id: settingsId,
      label: 'Settings',
      icon: Icons.settings_rounded,
      route: AppRoutes.settings,
    ),
  ];

  /// Resolves stored ids, skipping ids this build cannot launch (e.g.
  /// installed-app ids before the apps module exists).
  static List<DashboardShortcut> resolve(List<String> ids) {
    final byId = {for (final shortcut in available) shortcut.id: shortcut};
    return [for (final id in ids) ?byId[id]];
  }
}
