import 'package:flutter/material.dart';

import '../settings_routes.dart';
import '../widgets/panes/about_pane.dart';
import '../widgets/panes/appearance_pane.dart';
import '../widgets/panes/driving_pane.dart';
import '../widgets/panes/my_vehicle_pane.dart';
import '../widgets/panes/places_pane.dart';
import '../widgets/settings_shell.dart';

/// Settings (spec §5.4). [group] comes from the route: `null` on
/// `/settings`, which shows the list on portrait and Appearance on wide
/// layouts.
class SettingsPage extends StatelessWidget {
  const SettingsPage({this.group, super.key});

  final SettingsGroup? group;

  @override
  Widget build(BuildContext context) => SettingsShell(
    group: group,
    paneBuilder: (context, group) => KeyedSubtree(
      key: ValueKey('settings-pane-${group.name}'),
      child: switch (group) {
        SettingsGroup.appearance => const AppearancePane(),
        SettingsGroup.driving => const DrivingPane(),
        SettingsGroup.myVehicle => const MyVehiclePane(),
        SettingsGroup.places => const PlacesPane(),
        SettingsGroup.about => const AboutPane(),
      },
    ),
  );
}
