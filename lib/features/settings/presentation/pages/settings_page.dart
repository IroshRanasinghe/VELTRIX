import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/components/moving_lock.dart';
import '../../../../shared/models/theme_options.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/theme_cubit.dart';
import '../settings_routes.dart';
import '../widgets/accent_color_picker.dart';
import '../widgets/settings_rows.dart';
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
        SettingsGroup.appearance => const _AppearancePane(),
        SettingsGroup.driving => const _ComingPane(
          'Units, speedometer source, density, motion and Driving mode arrive here.',
        ),
        SettingsGroup.myVehicle => const _ComingPane(
          'Your car, connected adapters and reminders arrive here.',
        ),
        SettingsGroup.about => const _ComingPane(
          'Version, updates, licences and reset arrive here.',
        ),
      },
    ),
  );
}

/// The day/night, night style and accent controls kept from the interim
/// page until the full Appearance pane (mockup 17) lands. Configuration,
/// so locked while moving (spec §8).
class _AppearancePane extends StatelessWidget {
  const _AppearancePane();

  @override
  Widget build(BuildContext context) => BlocBuilder<ThemeCubit, ThemePreferences>(
    builder: (context, prefs) {
      final cubit = context.read<ThemeCubit>();
      return MovingLock(
        reason: 'Appearance changes need the car parked.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingsSegment<DayNightMode>(
              label: 'Day and night',
              values: DayNightMode.values,
              selected: prefs.dayNight,
              labelOf: (mode) => mode.label,
              onChanged: cubit.setDayNight,
            ),
            const SizedBox(height: AppSpacing.xl),
            SettingsSegment<AppThemeMode>(
              label: 'Night style',
              values: [
                for (final mode in AppThemeMode.values)
                  if (mode != AppThemeMode.light) mode,
              ],
              selected: prefs.mode,
              labelOf: (mode) => mode.label,
              onChanged: cubit.setMode,
            ),
            const SizedBox(height: AppSpacing.xl),
            const SettingsSectionLabel('Accent'),
            const SizedBox(height: AppSpacing.sm),
            AccentColorPicker(selected: prefs.accent, onSelected: cubit.setAccent),
          ],
        ),
      );
    },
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
