import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../shared/models/theme_options.dart';
import '../../../../dashboard/presentation/bloc/dashboard_cubit.dart';
import '../../../../dashboard/presentation/layout/home_layout.dart';
import '../../../../dashboard/presentation/widgets/dashboard_actions.dart';
import '../../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../../../domain/services/vehicle_accent.dart';
import '../../bloc/day_night_cubit.dart';
import '../../bloc/theme_cubit.dart';
import '../../bloc/ui_preferences_cubit.dart';
import '../layout_style_card.dart';
import '../settings_rows.dart';

/// Settings › Appearance (spec §5.4, mockup 17): day/night, Home layout,
/// accent ("Match my car" first), speed-coloured gauge and full screen. The
/// night style (Midnight / Graphite) is not in mockup 17, so it stays at its
/// stored value here.
class AppearancePane extends StatelessWidget {
  const AppearancePane({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<DashboardCubit>()..load(),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DayNightSegment(),
        SizedBox(height: AppSpacing.lg),
        _HomeLayoutPicker(),
        SizedBox(height: AppSpacing.lg),
        _AccentChips(),
        SizedBox(height: AppSpacing.lg),
        // Mockup 17's row grid: the gauge switch is the left-hand cell of the
        // first row, Full screen the right-hand cell.
        SettingsColumns(children: [_SpeedColouredGaugeRow(), _FullScreenRow()]),
      ],
    ),
  );
}

/// The three Home layouts as drawn cards (mockup 17). Phones always show
/// Hero, so they are told so.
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
                // As on Home: the pick applies now, and a failed save says so.
                onTap: () => saveDashboardChange(
                  context,
                  () => cubit.setHomeStyle(style),
                  failure: 'Could not save the Home layout',
                ),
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
          DayNightMode.alwaysDay || DayNightMode.alwaysNight => null,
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

/// "Match my car", then the 7 accents (mockup 17 `.chip`s), with a line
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
        // The chips' own 56 dp hit areas add the gap under the label.
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            _AccentChip(
              label: 'Match my car',
              semanticLabel: 'Match my car',
              // The paint as drawn on the car, or a neutral dot with none.
              swatch: paint == null ? context.colors.onSurfaceVariant : Color(paint),
              selected: prefs.matchVehicle,
              onTap: () => cubit.setMatchVehicle(true),
            ),
            for (final option in AccentColorOption.values)
              _AccentChip(
                label: option.label,
                semanticLabel: '${option.label} accent',
                swatch: Color(option.argb),
                selected: !prefs.matchVehicle && prefs.accent == option,
                onTap: () => cubit.setAccent(option),
              ),
          ],
        ),
        if (note != null) ...[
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
    required this.semanticLabel,
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;

  /// The colour the chip offers. Data (a palette entry or the car's paint),
  /// not styling.
  final Color swatch;
  final bool selected;
  final VoidCallback onTap;

  /// Mockup 17 `.chip`: a pill about 36 dp tall (7 dp padding around 13 dp
  /// text). The tappable area around it stays 56 dp tall.
  static const double _pillHeight = 36;
  static const double _dotSize = AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
            minWidth: AppSpacing.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: _pillHeight),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: ShapeDecoration(
                color: selected ? colors.primary : colors.surfaceContainerHigh,
                shape: StadiumBorder(
                  side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: _dotSize,
                    height: _dotSize,
                    decoration: BoxDecoration(
                      // Mockup: the selected chip's dot is solid white.
                      color: selected ? colors.onPrimary : swatch,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodySmall?.copyWith(
                        color: foreground,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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
          ? 'Hide Android status and navigation bars'
          : 'Not available here — this window has no system bars',
      value: available && fullScreen,
      onChanged: available ? cubit.setFullScreen : null,
    );
  }
}
