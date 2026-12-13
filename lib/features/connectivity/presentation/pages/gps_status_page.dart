import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/responsive/screen_info.dart';
import '../../../dashboard/domain/entities/location_fix.dart';
import '../../../dashboard/presentation/formatting/dashboard_format.dart';
import '../../../settings/presentation/bloc/general_settings_cubit.dart';
import '../../../settings/presentation/widgets/settings_rows.dart';
import '../bloc/gps_status_cubit.dart';
import '../formatting/status_format.dart';
import '../widgets/satellite_chart.dart';
import '../widgets/status_common.dart';

/// GPS status (mockup 12): what the receiver hears, in plain words.
///
/// Honest-data departures from the mockup: no "Restart GPS" (an app can't
/// restart the receiver), and no time-to-first-fix or restart counts
/// (Android doesn't report them to apps).
class GpsStatusPage extends StatelessWidget {
  const GpsStatusPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => getIt<GpsStatusCubit>()..start(), child: const GpsStatusView());
}

class GpsStatusView extends StatefulWidget {
  const GpsStatusView({super.key});

  /// A fix older than this isn't "working" any more.
  static const Duration staleAfter = Duration(seconds: 10);

  @override
  State<GpsStatusView> createState() => _GpsStatusViewState();
}

class _GpsStatusViewState extends State<GpsStatusView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A permission granted in system settings applies on return.
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(context.read<GpsStatusCubit>().start()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GpsStatusCubit>().state;
    return Scaffold(
      body: SafeArea(
        child: SecondTicker(
          builder: (context, now) {
            final health = _Health.of(state, now);
            return Column(
              children: [
                StatusHeader(
                  title: 'GPS status',
                  subtitle: "What your head unit's GPS can hear right now",
                  onBack: () => context.canPop()
                      ? context.pop()
                      : context.go(FeatureDestination.connectivity.path),
                  trailing: DotChip(text: health.chip, dotColor: health.color(context)),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        _body(context, constraints, state, health, now),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Mockup: a 380 dp details column next to the chart, 16 dp apart.
  static const double _detailsWidth = 380;
  static const double _padding = AppSpacing.lg;

  Widget _body(
    BuildContext context,
    BoxConstraints constraints,
    GpsStatusState state,
    _Health health,
    DateTime now,
  ) {
    final screen = ScreenInfo(size: constraints.biggest);
    final wide = screen.isLandscape && screen.isAtLeast(WindowSizeClass.medium);
    final details = _DetailsPanel(state: state, health: health, now: now, fill: wide);
    final chart = _ChartPanel(state: state);
    if (wide) {
      return Padding(
        padding: const EdgeInsets.all(_padding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: _detailsWidth, child: details),
            const SizedBox(width: _padding),
            Expanded(child: chart),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(_padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          details,
          const SizedBox(height: _padding),
          SizedBox(height: _ChartPanel.stackedHeight, child: chart),
        ],
      ),
    );
  }
}

/// What the header chip and the note say.
enum _HealthKind { working, searching, denied, off, unsupported }

final class _Health {
  const _Health(this.kind, this.chip, this.note);

  final _HealthKind kind;
  final String chip;
  final String note;

  factory _Health.of(GpsStatusState state, DateTime now) {
    final used = state.usedCount;
    switch (state.availability) {
      case LocationAvailability.denied || LocationAvailability.deniedForever:
        return const _Health(
          _HealthKind.denied,
          'Location denied',
          'Location is denied. Allow it in Location settings to hear satellites.',
        );
      case LocationAvailability.serviceDisabled:
        return const _Health(
          _HealthKind.off,
          'Location off',
          'Location is off. Turn it on in Location settings.',
        );
      case LocationAvailability.unsupported:
        return const _Health(
          _HealthKind.unsupported,
          'No location',
          'This device has no location provider.',
        );
      case LocationAvailability.available || null:
        break;
    }
    final lastFix = state.lastFix;
    final fresh = lastFix != null && now.difference(lastFix) <= GpsStatusView.staleAfter;
    final satellites = state.supported && !state.gnssBlocked;
    if (fresh) {
      if (satellites && used > 0) {
        return _Health(
          _HealthKind.working,
          'Working · $used satellites used',
          'GPS is healthy. 4 satellites give a position; more make it steadier.',
        );
      }
      // A fresh position with no satellites in it (approximate location, a
      // network fix, a platform without GNSS): its accuracy, never "0
      // satellites" (as the Status screen says).
      final accuracy = state.accuracyM;
      return _Health(
        _HealthKind.working,
        accuracy == null ? 'Working' : 'Working · ± ${accuracy.round()} m',
        switch (state) {
          GpsStatusState(supported: false) =>
            'Location is working. This platform doesn’t show satellites.',
          GpsStatusState(gnssBlocked: true) =>
            'Location is working. Satellite detail needs precise location.',
          _ => 'Location is working. No satellites are in this position yet.',
        },
      );
    }
    return _Health(
      _HealthKind.searching,
      satellites ? 'Searching · ${state.satellites.length} heard' : 'Searching',
      'No position yet. 4 satellites give a position; a clear view of the sky helps.',
    );
  }

  Color color(BuildContext context) {
    final semantic = context.semanticColors;
    return switch (kind) {
      _HealthKind.working => semantic.success,
      _HealthKind.searching || _HealthKind.off => semantic.warning,
      _HealthKind.denied => semantic.danger,
      _HealthKind.unsupported => context.colors.onSurfaceVariant,
    };
  }
}

/// Mockup 12's left panel: four stat tiles, the speed line, the health
/// note and Location settings.
class _DetailsPanel extends StatelessWidget {
  const _DetailsPanel({
    required this.state,
    required this.health,
    required this.now,
    required this.fill,
  });

  final GpsStatusState state;
  final _Health health;
  final DateTime now;

  /// Fills the given height, with Location settings at the bottom; scrolls
  /// inside when the height is too short.
  final bool fill;

  static const double _padding = AppSpacing.lg + AppSpacing.xxs;
  static const double _gap = AppSpacing.sm + AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final units = context.select((GeneralSettingsCubit c) => c.state.units);
    final lastFix = state.lastFix;
    final fresh = lastFix != null && now.difference(lastFix) <= GpsStatusView.staleAfter;
    final accuracy = state.accuracyM;
    final speed = state.speedMps;
    final best = state.bestSignal;
    final heard = state.satellites.length;

    final tiles = Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Accuracy',
                  value: fresh && accuracy != null ? '± ${accuracy.round()} m' : '—',
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: _StatTile(
                  label: 'Last fix',
                  value: lastFix == null ? '—' : StatusFormat.lastFix(now.difference(lastFix)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: _gap),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Satellites',
                  value: state.supported && heard > 0 ? '${state.usedCount}' : '—',
                  unit: state.supported && heard > 0 ? '/ $heard' : null,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: _StatTile(
                  label: 'Best signal',
                  value: best == null ? '—' : '${best.round()}',
                  unit: best == null ? null : 'dB-Hz',
                  unitSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final speedText = fresh && speed != null
        ? '${DashboardFormat.speed(speed, units).round()} ${DashboardFormat.speedUnit(units)}'
        : '—';
    final children = <Widget>[
      tiles,
      Text(
        'Speed $speedText',
        style: context.textStyles.bodySmall?.copyWith(fontSize: 13, color: colors.onSurfaceVariant),
      ),
      _HealthNote(health: health),
    ];
    final settings = state.availability == LocationAvailability.unsupported
        ? null
        : Align(
            alignment: AlignmentDirectional.centerStart,
            child: SettingsPillButton(
              label: 'Location settings',
              prominent: true,
              onPressed: () => unawaited(_openLocationSettings(context)),
            ),
          );

    Widget column({required bool spaced}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: spaced ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: _gap),
          child,
        ],
        if (settings != null) ...[
          if (spaced) const Spacer() else const SizedBox(height: _gap),
          settings,
        ],
      ],
    );

    final decoration = BoxDecoration(
      color: colors.surfaceContainer,
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      border: Border.all(color: colors.outlineVariant),
      boxShadow: [
        BoxShadow(
          color: context.semanticColors.panelShadow,
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ],
    );
    if (!fill) {
      return DecoratedBox(
        decoration: decoration,
        child: Padding(padding: const EdgeInsets.all(_padding), child: column(spaced: false)),
      );
    }
    return DecoratedBox(
      decoration: decoration,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(_padding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 2 * _padding).clamp(0.0, double.infinity),
            ),
            child: IntrinsicHeight(child: column(spaced: true)),
          ),
        ),
      ),
    );
  }
}

/// Opens the system location settings, or says the device didn't.
Future<void> _openLocationSettings(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final opened = await context.read<GpsStatusCubit>().openLocationSettings();
  if (!opened) {
    messenger.showSnackBar(
      const SnackBar(content: Text("This device didn't open its location settings.")),
    );
  }
}

/// A stat tile (mockup: s1 panel, 12 px padding, an 11 px label over a
/// 34 px numeral with a muted suffix).
class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.unit, this.unitSize = 18});

  final String label;
  final String value;
  final String? unit;
  final double unitSize;

  static const double _valueSize = 34;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusLabel(label),
          const SizedBox(height: AppSpacing.xs),
          Text.rich(
            TextSpan(
              text: value,
              children: [
                if (unit case final unit?)
                  TextSpan(
                    text: ' $unit',
                    style: AppTypography.numeral(
                      fontSize: unitSize,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.numeral(
              fontSize: _valueSize,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// The tinted note under the tiles (mockup: green, `#3DDC8414` fill and
/// `#3DDC8444` border, 13 px).
class _HealthNote extends StatelessWidget {
  const _HealthNote({required this.health});

  final _Health health;

  static const ValueKey<String> noteKey = ValueKey('gps-health-note');

  @override
  Widget build(BuildContext context) {
    final tone = health.color(context);
    return Container(
      key: noteKey,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + AppSpacing.xxs,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: tone.withValues(alpha: 0.27)),
      ),
      child: Text(
        health.note,
        style: context.textStyles.bodySmall?.copyWith(
          fontSize: 13,
          color: context.colors.onSurface,
        ),
      ),
    );
  }
}

/// Mockup 12's right panel: the per-satellite chart and its legend, or why
/// there is none.
class _ChartPanel extends StatelessWidget {
  const _ChartPanel({required this.state});

  final GpsStatusState state;

  /// The chart's height when the panels stack (portrait).
  static const double stackedHeight = 320;

  static const double _padding = AppSpacing.lg + AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Widget body;
    if (!state.supported) {
      body = const _ChartMessage(
        icon: Icons.satellite_alt_rounded,
        title: 'Not available on this device',
        message: 'Satellite signals need Android. This platform doesn’t share them with apps.',
      );
    } else if (state.gnssBlocked) {
      body = _ChartMessage(
        icon: Icons.location_searching_rounded,
        title: 'Satellite detail needs precise location',
        message:
            'VELTRIX has approximate location only. Allow precise location to see each satellite.',
        action: state.availability == LocationAvailability.unsupported
            ? null
            : SettingsPillButton(
                label: 'Location settings',
                prominent: true,
                onPressed: () => unawaited(_openLocationSettings(context)),
              ),
      );
    } else if (state.satellites.isEmpty) {
      body = const _ChartMessage(
        icon: Icons.satellite_alt_rounded,
        title: 'No satellites heard yet',
        message: 'Satellites appear while location is in use and the unit can see the sky.',
      );
    } else {
      body = Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xl - AppSpacing.xs),
        child: SatelliteChart(satellites: state.satellites),
      );
    }
    return Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: context.semanticColors.panelShadow,
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Label left, legend right; the legend drops below when narrow.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              const StatusLabel('Signal per satellite (dB-Hz)'),
              if (state.supported) const SatelliteLegend(),
            ],
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _ChartMessage extends StatelessWidget {
  const _ChartMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppSpacing.xxxl, color: colors.onSurfaceVariant),
            const SizedBox(height: AppSpacing.md),
            Text(title, textAlign: TextAlign.center, style: context.textStyles.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (action case final action?) ...[const SizedBox(height: AppSpacing.md), action],
          ],
        ),
      ),
    );
  }
}
