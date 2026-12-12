import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../shared/components/moving_lock.dart';
import '../../../../../shared/models/theme_options.dart';
import '../../../../dashboard/presentation/bloc/dashboard_cubit.dart';
import '../../../../dashboard/presentation/layout/home_layout.dart';
import '../../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../../../domain/services/vehicle_accent.dart';
import '../../bloc/day_night_cubit.dart';
import '../../bloc/theme_cubit.dart';
import '../../bloc/ui_preferences_cubit.dart';
import '../layout_style_card.dart';
import '../settings_rows.dart';

/// Settings › Appearance (spec §5.4, mockup 17): day/night, night style,
/// Home layout, accent ("Match my car" first), speed-coloured gauge and full
/// screen. The day/night, night style, accent and full screen rows are locked
/// while moving (spec §8); the Home layout picker and the gauge switch are not
/// (owner decision: Settings is never locked while driving, to be removed from
/// the other rows in phase 1 task 6b).
class AppearancePane extends StatelessWidget {
  const AppearancePane({super.key});

  static const _lockReason = 'Appearance changes need the car parked.';

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<DashboardCubit>()..load(),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MovingLock(reason: _lockReason, child: _DayNightSegment()),
        SizedBox(height: AppSpacing.lg),
        MovingLock(reason: _lockReason, child: _NightStyleSegment()),
        SizedBox(height: AppSpacing.lg),
        _HomeLayoutPicker(),
        SizedBox(height: AppSpacing.lg),
        MovingLock(reason: _lockReason, child: _AccentChips()),
        SizedBox(height: AppSpacing.xl),
        SettingsColumns(
          children: [
            _SpeedColouredGaugeRow(),
            MovingLock(reason: _lockReason, child: _FullScreenRow()),
          ],
        ),
      ],
    ),
  );
}

/// The three Home layouts as drawn cards (mockup 17). Not locked while
/// moving (owner decision). Phones always show Hero, so they are told so.
class _HomeLayoutPicker extends StatelessWidget {
  const _HomeLayoutPicker();

  @override
  Widget build(BuildContext context) {
    final selected = context.select((DashboardCubit c) => c.state.homeStyle);
    final cubit = context.read<DashboardCubit>();
    final phone = !HomeLayout.of(context.screen).usesRail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SettingsSectionLabel('Home layout'),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final style in HomeStyle.values)
              LayoutStyleCard(
                style: style,
                selected: style == selected,
                onTap: () => cubit.setHomeStyle(style),
              ),
          ],
        ),
        if (phone) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Phones always use Hero',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _SpeedColouredGaugeRow extends StatelessWidget {
  const _SpeedColouredGaugeRow();

  @override
  Widget build(BuildContext context) {
    final value = context.select((UiPreferencesCubit c) => c.state.speedColouredGauge);
    return SettingsSwitchRow(
      title: 'Speed-coloured gauge',
      subtitle: 'Ion when steady, amber when speeding up — from real GPS speed',
      value: value,
      onChanged: context.read<UiPreferencesCubit>().setSpeedColouredGauge,
    );
  }
}

class _DayNightSegment extends StatelessWidget {
  const _DayNightSegment();

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<ThemeCubit>().state;
    return BlocBuilder<DayNightCubit, DayNightState>(
      buildWhen: (previous, current) =>
          previous.basis != current.basis ||
          previous.carSignalUnavailable != current.carSignalUnavailable,
      builder: (context, dayNight) => SettingsSegment<DayNightMode>(
        label: 'Day / night',
        values: DayNightMode.values,
        selected: prefs.dayNight,
        labelOf: (mode) => mode.label,
        sublabelOf: (mode) => switch (mode) {
          DayNightMode.auto => 'Sunset & sunrise',
          DayNightMode.followCar => 'Headlight / unit night signal',
          DayNightMode.alwaysDay => AppThemeMode.light.label,
          DayNightMode.alwaysNight => prefs.mode.label,
        },
        note: _fallbackNote(prefs.dayNight, dayNight),
        onChanged: context.read<ThemeCubit>().setDayNight,
      ),
    );
  }

  /// Says what the choice really runs on when it can't do what it says
  /// (spec §7): Follow car without the car's signal, or no GPS fix yet.
  static String? _fallbackNote(DayNightMode mode, DayNightState state) {
    final clock = state.basis == DayNightBasis.clockFallback;
    return switch (mode) {
      DayNightMode.followCar when state.carSignalUnavailable =>
        clock
            ? 'Not available on this unit — using the clock until GPS has a fix'
            : 'Not available on this unit — using sunset and sunrise',
      DayNightMode.auto ||
      DayNightMode.followCar when clock => 'Using the clock until GPS has a fix',
      _ => null,
    };
  }
}

class _NightStyleSegment extends StatelessWidget {
  const _NightStyleSegment();

  @override
  Widget build(BuildContext context) {
    final mode = context.select((ThemeCubit c) => c.state.mode);
    return SettingsSegment<AppThemeMode>(
      label: 'Night style',
      values: const [AppThemeMode.automotive, AppThemeMode.dark],
      selected: mode,
      labelOf: (mode) => mode.label,
      onChanged: context.read<ThemeCubit>().setMode,
    );
  }
}

/// "Match my car", then the 8 accents (mockup 17 `.chip`s), with a line
/// under them saying what "Match my car" really uses.
class _AccentChips extends StatelessWidget {
  const _AccentChips();

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<ThemeCubit>().state;
    final vehicle = context.watch<MyVehicleCubit>().state;
    final cubit = context.read<ThemeCubit>();
    final paint = vehicle.vehicle?.bodyArgb;
    final note = prefs.matchVehicle ? _matchNote(vehicle, prefs.accent) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SettingsSectionLabel('Accent'),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _AccentChip(
              label: 'Match my car',
              // The paint as drawn on the car, or a neutral dot with none.
              swatch: paint == null ? context.colors.onSurfaceVariant : Color(paint),
              selected: prefs.matchVehicle,
              onTap: () => cubit.setMatchVehicle(true),
            ),
            for (final option in AccentColorOption.values)
              _AccentChip(
                label: option.label,
                swatch: Color(option.argb),
                selected: !prefs.matchVehicle && prefs.accent == option,
                onTap: () => cubit.setAccent(option),
              ),
          ],
        ),
        if (note != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ],
      ],
    );
  }

  /// Mirrors how `VeltrixApp` picks the accent for "Match my car".
  static String? _matchNote(MyVehicleState state, AccentColorOption chosen) {
    if (!state.loaded) return null;
    final vehicle = state.vehicle;
    if (vehicle == null) return 'No car is set up yet, so ${chosen.label} is used.';
    final paint = vehicle.bodyArgb;
    if (paint == null) return 'Your car has no paint colour yet, so ${chosen.label} is used.';
    final name = vehicle.paintName;
    if (vehicleAccentArgb(paint) == null) {
      return 'Your paint ($name) is too neutral to use as an accent, so '
          '${AccentColorOption.cyan.label} is used.';
    }
    return 'Using your paint ($name).';
  }
}

class _AccentChip extends StatelessWidget {
  const _AccentChip({
    required this.label,
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// The colour the chip offers. Data (a palette entry or the car's paint),
  /// not styling.
  final Color swatch;
  final bool selected;
  final VoidCallback onTap;

  /// Mockup 17 swatch dot.
  static const double _dotSize = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: label == 'Match my car' ? label : '$label accent',
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.primary : colors.surfaceContainerHighest,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
              minWidth: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: _dotSize,
                    height: _dotSize,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? colors.onPrimary : colors.outlineVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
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

class _FullScreenRow extends StatelessWidget {
  const _FullScreenRow();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<UiPreferencesCubit>();
    final fullScreen = context.select((UiPreferencesCubit c) => c.state.fullScreen);
    final available = cubit.canHideSystemBars;
    return SettingsSwitchRow(
      title: 'Full screen',
      subtitle: available
          ? 'Hide the status and navigation bars'
          : 'Not available here — this window has no system bars',
      value: available && fullScreen,
      onChanged: available ? cubit.setFullScreen : null,
    );
  }
}
