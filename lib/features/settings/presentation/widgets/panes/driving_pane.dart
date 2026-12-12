import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../shared/components/moving_lock.dart';
import '../../../../../shared/models/theme_options.dart';
import '../../../domain/entities/app_settings.dart';
import '../../bloc/general_settings_cubit.dart';
import '../../bloc/ui_preferences_cubit.dart';
import '../settings_rows.dart';

/// Settings › Driving (spec §5.4, mockup 18), phase 1: units, speedometer
/// source, density and motion, in two columns on wide panes. Every control
/// row is configuration, so each is locked while moving (spec §8).
class DrivingPane extends StatelessWidget {
  const DrivingPane({super.key});

  static const _lockReason = 'Driving settings need the car parked.';

  @override
  Widget build(BuildContext context) => const SettingsColumns(
    children: [
      MovingLock(reason: _lockReason, child: _UnitsSegment()),
      MovingLock(reason: _lockReason, child: _SpeedSourceSegment()),
      MovingLock(reason: _lockReason, child: _DensitySegment()),
      MovingLock(reason: _lockReason, child: _MotionSegment()),
    ],
  );
}

class _UnitsSegment extends StatelessWidget {
  const _UnitsSegment();

  @override
  Widget build(BuildContext context) {
    final units = context.select((GeneralSettingsCubit c) => c.state.units);
    return SettingsSegment<UnitSystem>(
      label: 'Units',
      values: UnitSystem.values,
      selected: units,
      labelOf: (units) => switch (units) {
        UnitSystem.metric => 'km/h · km',
        UnitSystem.imperial => 'mph · mi',
      },
      onChanged: context.read<GeneralSettingsCubit>().setUnits,
    );
  }
}

/// Car computer needs an OBD-II adapter, which phase 1 can't connect yet,
/// so it is shown disabled with that reason rather than hidden (spec §7).
class _SpeedSourceSegment extends StatelessWidget {
  const _SpeedSourceSegment();

  @override
  Widget build(BuildContext context) {
    final source = context.select((GeneralSettingsCubit c) => c.state.speedSource);
    return SettingsSegment<SpeedSource>(
      label: 'Speedometer source',
      values: const [SpeedSource.auto, SpeedSource.carComputer, SpeedSource.gps],
      selected: source,
      labelOf: (source) => source.label,
      sublabelOf: (source) => switch (source) {
        SpeedSource.auto => 'Car, else GPS',
        SpeedSource.carComputer => 'Needs an OBD-II adapter',
        SpeedSource.gps => null,
      },
      disabled: const {SpeedSource.carComputer},
      onChanged: context.read<GeneralSettingsCubit>().setSpeedSource,
    );
  }
}

class _DensitySegment extends StatelessWidget {
  const _DensitySegment();

  @override
  Widget build(BuildContext context) {
    final density = context.select((UiPreferencesCubit c) => c.state.density);
    return SettingsSegment<DisplayDensity>(
      label: 'Density',
      values: DisplayDensity.values,
      selected: density,
      labelOf: (density) => density.label,
      onChanged: context.read<UiPreferencesCubit>().setDensity,
    );
  }
}

class _MotionSegment extends StatelessWidget {
  const _MotionSegment();

  @override
  Widget build(BuildContext context) {
    final motion = context.select((UiPreferencesCubit c) => c.state.motion);
    return SettingsSegment<MotionLevel>(
      label: 'Motion',
      values: MotionLevel.values,
      selected: motion,
      labelOf: (motion) => motion.label,
      onChanged: context.read<UiPreferencesCubit>().setMotion,
    );
  }
}
