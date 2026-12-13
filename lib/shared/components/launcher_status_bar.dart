import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/context_extensions.dart';
import '../../features/connectivity/domain/entities/source_status.dart';
import '../../features/connectivity/domain/repositories/network_repository.dart';
import '../../features/connectivity/presentation/bloc/device_status_cubit.dart';
import '../../features/dashboard/presentation/formatting/dashboard_format.dart';
import '../../features/dashboard/presentation/widgets/home_common.dart';
import '../../features/settings/presentation/bloc/day_night_cubit.dart';
import '../../features/settings/presentation/bloc/theme_cubit.dart';
import '../../features/settings/presentation/settings_routes.dart';
import '../../features/vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../models/theme_options.dart';
import 'veltrix_mark.dart';

/// The status bar's pills, in their order from left to right.
enum StatusBarPill { bluetooth, network, gps, volume, dayNight }

/// The launcher's top bar (mockups 02 and 05, `.sbar`): the VELTRIX mark
/// with the car's name and the date on the left, the clock between, and
/// status pills on the right. Each pill opens the screen that explains or
/// fixes what it shows.
///
/// Reads only app-wide cubits itself (`DeviceStatusCubit`,
/// `DayNightCubit`, `ThemeCubit`, `MyVehicleCubit`); the screen that shows
/// it passes the clock setting and the media volume, so any screen can use
/// it.
class LauncherStatusBar extends StatelessWidget {
  const LauncherStatusBar({
    required this.compact,
    required this.use24HourClock,
    required this.onToggleClock,
    this.volumePercent,
    this.volumeSilent = false,
    this.centre,
    super.key,
  });

  /// Short head units (mockup 25): a 56 dp bar with one line of text.
  final bool compact;

  final bool use24HourClock;

  /// The clock was tapped: switch between 12 and 24 hour.
  final VoidCallback onToggleClock;

  /// Media volume 0–100, or `null` where it can't be read (the pill hides).
  final int? volumePercent;

  /// Muted or at the bottom of its range.
  final bool volumeSilent;

  /// Shown in the clock's place, centred between the title and the pills
  /// (Atlas on short screens puts the GPS speed there). `null`: the clock.
  /// It gets at most the clock's share of the bar and the bar's height.
  final Widget? centre;

  /// Mockup `.sbar` height; the short-screen bar is one touch target tall.
  static const double height = 64;
  static const double compactHeight = AppSpacing.minTouchTarget;

  static const Key clockKey = ValueKey('status-bar-clock');
  static Key keyOf(StatusBarPill pill) => ValueKey('status-pill-${pill.name}');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      label: 'Status bar',
      explicitChildNodes: true,
      child: Container(
        height: compact ? compactHeight : height,
        // Drawn over the content so the full height stays tappable.
        foregroundDecoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outlineVariant)),
        ),
        child: CustomMultiChildLayout(
          delegate: _BarLayout(compact: compact),
          children: [
            LayoutId(
              id: _Slot.mark,
              child: VeltrixMark(size: compact ? _Metrics.compactMark : _Metrics.mark),
            ),
            LayoutId(
              id: _Slot.title,
              child: _Title(compact: compact),
            ),
            LayoutId(
              id: _Slot.clock,
              child:
                  centre ??
                  _Clock(compact: compact, use24Hour: use24HourClock, onTap: onToggleClock),
            ),
            LayoutId(
              id: _Slot.pills,
              child: _Pills(
                compact: compact,
                volumePercent: volumePercent,
                volumeSilent: volumeSilent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mockup `.sbar` / `.pill` measurements.
abstract final class _Metrics {
  /// `.sbar` side padding.
  static const double sidePadding = 22;

  /// `.mark` (34 px; 28 px on short screens, mockup 25's logo).
  static const double mark = 34;
  static const double compactMark = 28;

  /// `.sbar` gap between its parts.
  static const double gap = AppSpacing.lg;

  /// `.pill` height (36 dp on the short bar).
  static const double pill = 40;
  static const double compactPill = 36;

  /// `.pill` content: 13 px text, 6 px gap after the glyph.
  static const double pillIcon = 16;
  static const double pillGap = 6;
  static const double pillText = 13;

  /// Car name 17 px w600 over a 12 px date; one 15 px / 13 px line when
  /// compact.
  static const double name = 17;
  static const double date = 12;
  static const double compactName = 15;
  static const double compactDate = 13;

  /// `.sbar .clock` (34 px; "PM" 16 px).
  static const double clock = 34;
  static const double compactClock = 26;
}

enum _Slot { mark, title, clock, pills }

/// Places the parts as the mockup's flex row does: mark and title at the
/// left, pills at the right, the clock centred in the space between. The
/// title gives way first, then the pills' labels (both ellipsise); tap
/// targets never shrink.
class _BarLayout extends MultiChildLayoutDelegate {
  _BarLayout({required this.compact});

  final bool compact;

  @override
  void performLayout(Size size) {
    const gap = _Metrics.gap;
    const left = _Metrics.sidePadding;
    // Each pill carries half the gap on both sides inside its tap target.
    const right = _Metrics.sidePadding - gap / 2;
    final inner = math.max(0.0, size.width - left - right);
    final limits = BoxConstraints(maxHeight: size.height);

    final mark = layoutChild(_Slot.mark, limits.loosen());
    final pills = layoutChild(_Slot.pills, limits.copyWith(maxWidth: inner * 0.62));
    final clock = layoutChild(_Slot.clock, limits.copyWith(maxWidth: inner * 0.22));
    final titleMax = math.max(
      0.0,
      inner - mark.width - pills.width - clock.width - gap * 3 + gap / 2,
    );
    final title = layoutChild(_Slot.title, limits.copyWith(maxWidth: titleMax));

    double middle(Size child) => (size.height - child.height) / 2;
    positionChild(_Slot.mark, Offset(left, middle(mark)));
    final titleX = left + mark.width + gap;
    positionChild(_Slot.title, Offset(titleX, middle(title)));
    final pillsX = size.width - right - pills.width;
    positionChild(_Slot.pills, Offset(pillsX, middle(pills)));
    final leftEnd = titleX + title.width;
    final clockX = leftEnd + (pillsX - leftEnd - clock.width) / 2;
    positionChild(_Slot.clock, Offset(clockX, middle(clock)));
  }

  @override
  bool shouldRelayout(_BarLayout oldDelegate) => oldDelegate.compact != compact;
}

/// The car's name ("VELTRIX" until one is saved) over the date; one line
/// on short screens.
class _Title extends StatelessWidget {
  const _Title({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final name = context.select(
      (MyVehicleCubit c) => c.state.vehicle?.title ?? AppConstants.appName,
    );
    final colors = context.colors;
    final text = context.textStyles;
    final nameStyle = text.titleMedium?.copyWith(
      fontSize: compact ? _Metrics.compactName : _Metrics.name,
      fontWeight: FontWeight.w600,
      color: colors.onSurface,
    );
    final dateStyle = text.bodySmall?.copyWith(
      fontSize: compact ? _Metrics.compactDate : _Metrics.date,
      color: colors.onSurfaceVariant,
    );
    return NowBuilder(
      builder: (context, now) {
        if (compact) {
          return Text.rich(
            TextSpan(
              children: [
                TextSpan(text: name, style: nameStyle),
                TextSpan(text: '  ·  ${DashboardFormat.date(now, short: true)}', style: dateStyle),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: nameStyle),
            Text(
              DashboardFormat.date(now),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dateStyle,
            ),
          ],
        );
      },
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock({required this.compact, required this.use24Hour, required this.onTap});

  final bool compact;
  final bool use24Hour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = compact ? _Metrics.compactClock : _Metrics.clock;
    return NowBuilder(
      builder: (context, now) {
        final time = DashboardFormat.time(now, use24Hour: use24Hour);
        final period = use24Hour ? null : DashboardFormat.dayPeriod(now);
        return Semantics(
          key: LauncherStatusBar.clockKey,
          button: true,
          label:
              'Clock $time${period == null ? '' : ' $period'}. '
              'Tap to switch between 12 and 24 hour',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.mdAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Center(
                  widthFactor: 1,
                  // Only the digits scale down; the target keeps its size.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          time,
                          maxLines: 1,
                          style: AppTypography.numeral(fontSize: size, color: colors.onSurface),
                        ),
                        if (period != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            period,
                            maxLines: 1,
                            style: AppTypography.numeral(
                              fontSize: size * 16 / 34,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Pills extends StatelessWidget {
  const _Pills({required this.compact, required this.volumePercent, required this.volumeSilent});

  final bool compact;
  final int? volumePercent;
  final bool volumeSilent;

  @override
  Widget build(BuildContext context) {
    final bluetooth = context.select((DeviceStatusCubit c) => c.state.of(StatusSource.bluetooth));
    final network = context.select((DeviceStatusCubit c) => c.state.of(StatusSource.network));
    final networkKind = context.select((DeviceStatusCubit c) => c.state.network);
    final satellites = context.select((DeviceStatusCubit c) => c.state.satellitesUsed);
    final isDay = context.select((DayNightCubit c) => c.state.isDay);
    final pending = context.select((DayNightCubit c) => c.state.basis == DayNightBasis.pending);
    final mode = context.select((ThemeCubit c) => c.state.dayNight);

    final hasFix = satellites != null && satellites > 0;
    final period = isDay ? 'Day' : 'Night';
    final dayNightLabel = switch (mode) {
      DayNightMode.alwaysDay || DayNightMode.alwaysNight => period,
      _ when pending => 'Auto',
      _ => 'Auto · $period',
    };

    void open(String route) => context.push(route);
    // Pills with a label are Flexible: when space runs out their labels
    // ellipsise (day/night first gets twice the share); targets stay 56 dp.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Bluetooth and internet are muted even when live (mockups 02, 05).
        _Pill(
          pill: StatusBarPill.bluetooth,
          compact: compact,
          icon: bluetooth.isLive ? Icons.bluetooth_rounded : Icons.bluetooth_disabled_rounded,
          semantics: 'Bluetooth: ${bluetooth.headline}. Open status',
          onTap: () => open(FeatureDestination.connectivity.path),
        ),
        _Pill(
          pill: StatusBarPill.network,
          compact: compact,
          icon: switch (networkKind) {
            NetworkKind.wifi => Icons.wifi_rounded,
            NetworkKind.mobile => Icons.signal_cellular_alt_rounded,
            NetworkKind.none => Icons.wifi_off_rounded,
            null => Icons.wifi_find_rounded,
          },
          semantics: 'Internet: ${network.headline}. Open status',
          onTap: () => open(FeatureDestination.connectivity.path),
        ),
        Flexible(
          child: _Pill(
            pill: StatusBarPill.gps,
            compact: compact,
            icon: hasFix ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded,
            text: hasFix ? '$satellites' : '—',
            on: hasFix,
            semantics: hasFix
                ? 'GPS: $satellites satellites. Open GPS status'
                : 'GPS: no fix. Open GPS status',
            onTap: () => open(AppRoutes.gpsStatus),
          ),
        ),
        if (volumePercent case final percent?)
          Flexible(
            child: _Pill(
              pill: StatusBarPill.volume,
              compact: compact,
              icon: volumeSilent ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              text: '$percent',
              semantics: volumeSilent ? 'Volume muted' : 'Volume $percent percent',
            ),
          ),
        Flexible(
          flex: 2,
          child: _Pill(
            pill: StatusBarPill.dayNight,
            compact: compact,
            icon: isDay ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            text: dayNightLabel,
            on: true,
            semantics: 'Day and night: $dayNightLabel. Open appearance settings',
            onTap: () => open(SettingsGroup.appearance.path),
          ),
        ),
      ],
    );
  }
}

/// Mockup `.pill`: a 40 dp rounded chip (s3 fill, line border, 13 px
/// muted text; Ion when [on]) inside a tap target of at least 56 × 56 dp.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.pill,
    required this.compact,
    required this.icon,
    required this.semantics,
    this.text,
    this.on = false,
    this.onTap,
  });

  final StatusBarPill pill;
  final bool compact;
  final IconData icon;
  final String? text;
  final bool on;
  final String semantics;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = on ? colors.primary : colors.onSurfaceVariant;
    final chip = Container(
      height: compact ? _Metrics.compactPill : _Metrics.pill,
      constraints: BoxConstraints(minWidth: compact ? _Metrics.compactPill : _Metrics.pill),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: _Metrics.pillIcon, color: foreground),
          if (text case final text?) ...[
            const SizedBox(width: _Metrics.pillGap),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.bodySmall?.copyWith(
                  fontSize: _Metrics.pillText,
                  fontWeight: FontWeight.w400,
                  color: foreground,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    final target = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTouchTarget,
        minHeight: AppSpacing.minTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _Metrics.gap / 2),
        child: Center(widthFactor: 1, child: chip),
      ),
    );
    return Semantics(
      key: LauncherStatusBar.keyOf(pill),
      button: onTap != null,
      label: semantics,
      excludeSemantics: true,
      child: onTap == null
          ? target
          : InkWell(onTap: onTap, borderRadius: AppRadius.mdAll, child: target),
    );
  }
}
