import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_component_styles.dart';
import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../shared/components/hero_surface.dart';
import '../../../../../shared/components/veltrix_mark.dart';
import '../../../../places/presentation/bloc/places_cubit.dart';
import '../../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../../../domain/entities/app_settings.dart';
import '../../bloc/about_cubit.dart';
import '../../bloc/general_settings_cubit.dart';
import '../../bloc/theme_cubit.dart';
import '../../bloc/ui_preferences_cubit.dart';
import '../settings_rows.dart';

/// Settings › About (spec §5.4, mockup 23), phase 1: the mark and version,
/// open-source licences, privacy (mockup 22's "Stored on this unit") and
/// Reset all settings. Check for updates, What's new and Send feedback are
/// not in phase 1, so they are left out rather than faked.
class AboutPane extends StatelessWidget {
  const AboutPane({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<AboutCubit>(),
    child: BlocListener<AboutCubit, AboutState>(
      listenWhen: (previous, current) => previous.reset != current.reset,
      listener: _onReset,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _VersionCard(),
          // Mockup 23: 16 dp between the card, the rows and Reset.
          SizedBox(height: AppSpacing.lg),
          SettingsColumns(children: [_LicencesRow(), _PrivacyRow()]),
          SizedBox(height: AppSpacing.lg),
          _ResetCard(),
        ],
      ),
    ),
  );

  /// Says how a finished reset went ([_confirmReset] has already returned
  /// the live settings to their defaults).
  static void _onReset(BuildContext context, AboutState state) {
    final messenger = ScaffoldMessenger.of(context);
    switch (state.reset) {
      case ResetStatus.done:
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              state.carNotForgotten
                  ? "Settings reset. Your car couldn't be forgotten — use Reset in the Garage."
                  : 'Settings reset',
            ),
          ),
        );
      case ResetStatus.failed:
        messenger.showSnackBar(
          const SnackBar(content: Text("Couldn't reset settings. Try again.")),
        );
      case ResetStatus.idle || ResetStatus.resetting:
        return;
    }
    context.read<AboutCubit>().acknowledge();
  }
}

/// Mockup 23's chamfered card: the mark, "VELTRIX" and the version line.
class _VersionCard extends StatelessWidget {
  const _VersionCard();

  /// Mockup 23: a 64 dp mark.
  static const double _markSize = 64;

  @override
  Widget build(BuildContext context) {
    final platform = context.select((AboutCubit c) => c.state.platformName);
    final text = context.textStyles;
    return HeroSurface(
      padding: const EdgeInsets.all(AppSpacing.xl),
      showGlow: false,
      child: Row(
        children: [
          const VeltrixMark(size: _markSize),
          const SizedBox(width: AppSpacing.lg + AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppConstants.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineSmall,
                ),
                Text(
                  'Version ${AppConstants.appVersion} (build ${AppConstants.buildNumber})'
                  ' · $platform',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LicencesRow extends StatelessWidget {
  const _LicencesRow();

  @override
  Widget build(BuildContext context) => SettingsNavRow(
    title: 'Open-source licences',
    subtitle: 'Fonts and open-source packages',
    onTap: () => showLicensePage(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: '${AppConstants.appVersion} (build ${AppConstants.buildNumber})',
    ),
  );
}

class _PrivacyRow extends StatelessWidget {
  const _PrivacyRow();

  @override
  Widget build(BuildContext context) => SettingsNavRow(
    title: 'Privacy',
    subtitle: 'What stays on this unit',
    onTap: () => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _PrivacySheet(),
    ),
  );
}

/// Mockup 22's "Stored on this unit", limited to what phase 1 really
/// stores, plus the one thing that leaves the unit (the weather request).
class _PrivacySheet extends StatelessWidget {
  const _PrivacySheet();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final muted = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Privacy', maxLines: 1, style: text.titleLarge),
            const SizedBox(height: AppSpacing.md),
            const SettingsSectionLabel('Stored on this unit'),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Settings, your car, its paint and any photo you added, your preferred '
              'media player and recently played tracks. Nothing stored here is uploaded.',
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'To show the weather, your location, rounded to about a kilometre, is '
              'sent to Open-Meteo.',
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Mockup 23's red-edged Reset card.
class _ResetCard extends StatelessWidget {
  const _ResetCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final danger = context.semanticColors.danger;
    final resetting = context.select((AboutCubit c) => c.state.reset == ResetStatus.resetting);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: danger.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: context.semanticColors.panelShadow,
            offset: HeroSurface.panelShadowOffset,
            blurRadius: HeroSurface.panelShadowBlur,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Reset all settings',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Returns every setting to default. Your car is kept unless you choose '
                    'otherwise.',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            SettingsPillButton(
              label: 'Reset…',
              foreground: danger,
              onPressed: resetting ? null : () => _confirmReset(context),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _confirmReset(BuildContext context) async {
    final cubit = context.read<AboutCubit>();
    // The app-wide settings cubits outlive this pane: hold them so a reset
    // that finishes after the pane closed still reaches the live app.
    final theme = context.read<ThemeCubit>();
    final ui = context.read<UiPreferencesCubit>();
    final general = context.read<GeneralSettingsCubit>();
    final places = context.read<PlacesCubit>();
    final car = context.read<MyVehicleCubit>().state.vehicle;
    final forgetCar = await showDialog<bool>(
      context: context,
      builder: (_) => _ResetDialog(hasCar: car != null),
    );
    if (forgetCar == null) return;
    final outcome = await cubit.resetAll(
      forgetCar: forgetCar,
      carPhoto: forgetCar ? car?.photoPath : null,
    );
    if (outcome != ResetStatus.done) return;
    // Storage is already cleared: return the live app to its defaults.
    theme.apply(const ThemePreferences());
    ui.apply(const UiPreferences());
    general.apply(const GeneralSettings());
    places.reload();
  }
}

/// Confirms the reset. Pops `null` on Cancel, otherwise whether to also
/// forget the car (off by default).
class _ResetDialog extends StatefulWidget {
  const _ResetDialog({required this.hasCar});

  final bool hasCar;

  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState extends State<_ResetDialog> {
  bool _forgetCar = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AlertDialog(
      icon: const Icon(Icons.restart_alt_rounded),
      title: const Text('Reset all settings?', maxLines: 2, overflow: TextOverflow.ellipsis),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Appearance, driving, media and Home settings return to their defaults, '
            'and your saved places are deleted.',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          CheckboxListTile(
            value: _forgetCar,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: widget.hasCar
                ? (value) => setState(() => _forgetCar = value ?? false)
                : null,
            title: const Text('Also forget my car', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              widget.hasCar ? 'Removes its paint and any photo too' : 'No car is saved',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          style: AppButtonStyles.destructive(colors),
          onPressed: () => Navigator.of(context).pop(_forgetCar),
          child: const Text('Reset'),
        ),
      ],
    );
  }
}
