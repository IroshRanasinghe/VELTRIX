import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../shared/models/theme_options.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/theme_cubit.dart';
import '../widgets/accent_color_picker.dart';

/// Settings placeholder. Only appearance is wired so theme persistence can
/// be exercised end to end; other sections arrive with their modules.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<ThemeCubit, ThemePreferences>(
        builder: (context, prefs) {
          final cubit = context.read<ThemeCubit>();
          return ListView(
            children: [
              ResponsiveContent(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Appearance', style: text.titleLarge),
                      const SizedBox(height: AppSpacing.md),
                      Text('Day and night', style: text.labelLarge),
                      const SizedBox(height: AppSpacing.sm),
                      SegmentedButton<DayNightMode>(
                        segments: [
                          for (final mode in DayNightMode.values)
                            ButtonSegment(value: mode, label: Text(mode.label)),
                        ],
                        selected: {prefs.dayNight},
                        onSelectionChanged: (selection) => cubit.setDayNight(selection.first),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text('Night style', style: text.labelLarge),
                      const SizedBox(height: AppSpacing.sm),
                      SegmentedButton<AppThemeMode>(
                        segments: [
                          for (final mode in AppThemeMode.values)
                            if (mode != AppThemeMode.light)
                              ButtonSegment(value: mode, label: Text(mode.label)),
                        ],
                        selected: {prefs.mode},
                        onSelectionChanged: (selection) => cubit.setMode(selection.first),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text('Accent color', style: text.labelLarge),
                      const SizedBox(height: AppSpacing.sm),
                      AccentColorPicker(selected: prefs.accent, onSelected: cubit.setAccent),
                      const SizedBox(height: AppSpacing.xxl),
                      Text(
                        'Dashboard, display, apps and general settings will appear here '
                        'as their modules are built.',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
