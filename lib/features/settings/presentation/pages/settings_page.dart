import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../settings_routes.dart';
import '../widgets/panes/appearance_pane.dart';
import '../widgets/panes/driving_pane.dart';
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
        SettingsGroup.myVehicle => const _ComingPane(
          'Your car, connected adapters and reminders arrive here.',
        ),
        SettingsGroup.places => const PlacesPane(),
        SettingsGroup.about => const _ComingPane(
          'Version, updates, licences and reset arrive here.',
        ),
      },
    ),
  );
}

/// Honest empty pane for a group whose settings are not built yet.
class _ComingPane extends StatelessWidget {
  const _ComingPane(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    maxLines: 4,
    overflow: TextOverflow.ellipsis,
    style: context.textStyles.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
  );
}
