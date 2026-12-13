import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/demo/demo_data.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/models/dashboard_layout.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/power_cubit.dart';
import '../bloc/telemetry_cubit.dart';
import '../bloc/weather_cubit.dart';
import '../formatting/dashboard_format.dart';
import '../layout/dashboard_grid_metrics.dart';
import 'cards/battery_card.dart';
import 'cards/favorites_card.dart';
import 'cards/weather_card.dart';
import 'dashboard_actions.dart';
import 'dashboard_grid_view.dart';
import 'dashboard_panel.dart';
import 'dashboard_tile.dart';
import 'dashboard_widget_info.dart';
import 'home_common.dart';
import 'weather_presentation.dart';

/// The user's own tiles (weather, battery, shortcuts) on the packed grid,
/// under a toolbar that enters and leaves edit mode.
///
/// With [shrinkWrap] (scrolling phone layout) the area takes the grid's
/// natural height instead of filling its parent.
class TileArea extends StatelessWidget {
  const TileArea({required this.onOpenRoute, this.shrinkWrap = false, super.key});

  final ValueChanged<String> onOpenRoute;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardCubit>().state;
    final grid = !state.loaded
        ? const SizedBox.shrink()
        : DashboardGridView(
            placementsFor: state.placementsFor,
            onAddWidget: () => addDashboardWidget(context),
            tileBuilder: (context, placement, index, displayed) =>
                _tile(context, state, placement, index, displayed),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      children: [
        const _Toolbar(),
        const SizedBox(height: AppSpacing.xs),
        if (shrinkWrap)
          LayoutBuilder(
            builder: (context, constraints) {
              final placements = state.placementsFor(
                DashboardGridMetrics.columnsFor(Size(constraints.maxWidth, double.infinity)),
              );
              final height = placements.isEmpty
                  ? 200.0
                  : DashboardGridMetrics.compute(
                      space: Size(constraints.maxWidth, constraints.maxWidth * 10),
                      placements: placements,
                    ).contentHeight;
              return SizedBox(height: height, child: grid);
            },
          )
        else
          Expanded(child: grid),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    DashboardState state,
    DashboardWidgetPlacement placement,
    int index,
    List<DashboardWidgetPlacement> displayed,
  ) {
    final cubit = context.read<DashboardCubit>();
    final kind = placement.kind!;
    return DashboardTile(
      placement: placement,
      index: index,
      editing: state.editing,
      onEnterEditMode: () => cubit.setEditing(editing: true),
      onDropped: (dragged) =>
          saveDashboardChange(context, () => cubit.move(dragged, index, from: displayed)),
      onResize: () => saveDashboardChange(context, () => cubit.cycleSize(kind, from: displayed)),
      onRemove: () => saveDashboardChange(context, () => cubit.remove(kind, from: displayed)),
      onEditFavorites: kind == DashboardWidgetKind.favorites ? () => editFavorites(context) : null,
      child: switch (kind) {
        DashboardWidgetKind.weather => WeatherCard(units: state.units),
        DashboardWidgetKind.battery => BatteryCard(
          onOpenVehicle: () => onOpenRoute(FeatureDestination.vehicle.path),
        ),
        DashboardWidgetKind.favorites => FavoritesCard(
          shortcuts: DashboardShortcut.resolve(state.favoriteIds),
          onLaunch: (shortcut) => onOpenRoute(shortcut.route),
        ),
        // Hero-owned kinds never reach the tile area (see DashboardCatalog).
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();
    final editing = context.select((DashboardCubit c) => c.state.editing);
    final hasHidden = context.select((DashboardCubit c) => c.state.hiddenKinds.isNotEmpty);
    final compactButton = TextButton.styleFrom(
      minimumSize: const Size(52, 44),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    );
    return SizedBox(
      height: 44,
      child: AnimatedSwitcher(
        duration: AppDurations.medium,
        child: editing
            ? Align(
                key: const ValueKey('editing'),
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasHidden)
                        TextButton.icon(
                          style: compactButton,
                          onPressed: () => addDashboardWidget(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add'),
                        ),
                      TextButton(
                        style: compactButton,
                        onPressed: () => confirmDashboardReset(context),
                        child: const Text('Reset'),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(72, 44),
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                        ),
                        onPressed: () => cubit.setEditing(editing: false),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
              )
            : Row(
                key: const ValueKey('idle'),
                children: [
                  Icon(Icons.widgets_rounded, size: 18, color: context.colors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  const Expanded(child: Eyebrow('Widgets & shortcuts')),
                  IconButton(
                    tooltip: 'Customize dashboard',
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => cubit.setEditing(editing: true),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Short head units (mockup 25): one row of chips under the hero —
/// battery, weather, heading, Favourites — ending in a dashed Edit chip.
/// Battery, weather and Favourites follow the user's tiles (Edit shows or
/// hides them); heading is always there. Every value is real or says why
/// it is missing.
class TileChipStrip extends StatelessWidget {
  const TileChipStrip({required this.onOpenRoute, required this.columns, super.key});

  final ValueChanged<String> onOpenRoute;

  /// Grid width whose default layout decides the chips before the user
  /// customizes.
  final int columns;

  /// One touch target tall.
  static const double height = AppSpacing.minTouchTarget;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardCubit>().state;
    if (!state.loaded) return const SizedBox.shrink();
    final shown = {for (final p in state.placementsFor(columns)) p.kind};
    final chips = <Widget>[
      if (shown.contains(DashboardWidgetKind.battery)) const _BatteryChip(),
      if (shown.contains(DashboardWidgetKind.weather)) const _WeatherChip(),
      // With no status pills on short screens, the heading chip is the way
      // to Vehicle & device status (its compass card explains a "—").
      _HeadingChip(onTap: () => onOpenRoute(FeatureDestination.connectivity.path)),
      if (shown.contains(DashboardWidgetKind.favorites))
        _StripChip(
          icon: Icons.star_rounded,
          label: 'Favourites',
          semantics: 'Favourites. Open your shortcuts',
          onTap: () => _showFavorites(context, state),
        ),
    ];
    // Edit stays pinned at the end, reachable without scrolling.
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, index) => chips[index],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _StripChip(
            icon: Icons.add_rounded,
            label: 'Edit',
            semantics: 'Edit. Customize home',
            dashed: true,
            onTap: () => customizeHome(context, columns: columns),
          ),
        ],
      ),
    );
  }

  /// The user's shortcuts, to launch one.
  void _showFavorites(BuildContext context, DashboardState state) {
    final shortcuts = DashboardShortcut.resolve(state.favoriteIds);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          child: SizedBox(
            height: 120,
            child: FavoritesCard(
              shortcuts: shortcuts,
              onLaunch: (shortcut) {
                Navigator.pop(sheet);
                onOpenRoute(shortcut.route);
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Mockup 25's `.chip`: a pill (s3 fill, line border, 13 px text, Ion
/// glyph) centred in a 56 dp tall target. [dashed] draws the muted Edit
/// chip. Without [onTap] it is a plain status readout.
class _StripChip extends StatelessWidget {
  const _StripChip({
    required this.icon,
    required this.label,
    required this.semantics,
    this.iconColor,
    this.dashed = false,
    this.demo = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String semantics;
  final Color? iconColor;
  final bool dashed;

  /// Shows a reading from a device source (DEMO DATA in demo builds).
  final bool demo;
  final VoidCallback? onTap;

  /// Mockup 25 at 1280×480: 13 px text (×1.2), 6 × 12 px padding.
  static const double _text = 15;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = dashed ? colors.onSurfaceVariant : colors.onSurface;
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + AppSpacing.xxs,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: dashed ? foreground : iconColor ?? colors.primary),
          const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
          Text(
            label,
            maxLines: 1,
            style: context.textStyles.bodyMedium?.copyWith(fontSize: _text, color: foreground),
          ),
          // Values from demo repositories say so.
          if (demo && DemoDataScope.of(context)) ...[
            const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
            const DemoBadge(),
          ],
        ],
      ),
    );
    const shape = StadiumBorder();
    final pill = dashed
        ? CustomPaint(
            foregroundPainter: DashedOutlinePainter(
              color: colors.outlineVariant,
              radius: AppRadius.pillAll,
            ),
            child: content,
          )
        : DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.surfaceContainerHigh,
              shape: shape.copyWith(side: BorderSide(color: colors.outlineVariant)),
            ),
            child: content,
          );
    final target = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSpacing.minTouchTarget,
        minHeight: TileChipStrip.height,
      ),
      child: Center(widthFactor: 1, child: pill),
    );
    return Semantics(
      button: onTap != null,
      label: semantics,
      excludeSemantics: true,
      child: onTap == null ? target : InkWell(onTap: onTap, customBorder: shape, child: target),
    );
  }
}

class _BatteryChip extends StatelessWidget {
  const _BatteryChip();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PowerCubit>().state;
    final String label;
    final String semantics;
    if (state.vehicleVoltage case final volts?) {
      label = '${volts.toStringAsFixed(1)} V';
      semantics = 'Car battery $label';
    } else if (state.device case final device?) {
      label = '${device.levelPercent}%';
      semantics = 'Battery $label${device.charging ? ', charging' : ''}';
    } else {
      return const SizedBox.shrink(); // nothing readable: no chip
    }
    return _StripChip(icon: Icons.bolt_rounded, label: label, semantics: semantics, demo: true);
  }
}

/// "24° Clear", or why there is no weather (tap fixes what can be fixed).
class _WeatherChip extends StatelessWidget {
  const _WeatherChip();

  @override
  Widget build(BuildContext context) {
    final units = context.select((DashboardCubit c) => c.state.units);
    final state = context.watch<WeatherCubit>().state;
    final report = state.report;
    if (report == null) {
      return switch (state.status) {
        WeatherStatus.locationUnavailable => _StripChip(
          icon: Icons.location_off_rounded,
          label: 'Weather needs location',
          semantics: 'Weather needs location. Allow location',
          onTap: context.read<TelemetryCubit>().resolve,
        ),
        WeatherStatus.failed => _StripChip(
          icon: Icons.cloud_off_rounded,
          label: 'Weather offline · retry',
          semantics: 'Weather offline. Retry',
          onTap: context.read<WeatherCubit>().refresh,
        ),
        _ => _StripChip(
          icon: Icons.cloud_queue_rounded,
          label: 'Weather…',
          semantics: 'Weather loading',
          iconColor: context.colors.onSurfaceVariant,
        ),
      };
    }
    final label =
        '${DashboardFormat.temperature(report.temperatureC, units)} '
        '${weatherConditionLabel(report.condition)}';
    return _StripChip(
      icon: weatherIcon(report, context).$1,
      label: label,
      semantics: 'Weather $label',
      demo: true,
    );
  }
}

/// "NE 42°" from the GPS course; "—" without a fix or while parked. Opens
/// Vehicle & device status.
class _HeadingChip extends StatelessWidget {
  const _HeadingChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final heading = context.select(
      (TelemetryCubit c) =>
          c.state.isAvailable && c.state.fix != null ? c.state.headingDegrees : null,
    );
    final label = heading == null
        ? '—'
        : '${DashboardFormat.cardinal(heading)} ${(heading % 360).round()}°';
    return _StripChip(
      icon: Icons.explore_outlined,
      label: label,
      semantics: '${heading == null ? 'Heading unavailable' : 'Heading $label'}. Open status',
      demo: heading != null,
      onTap: onTap,
    );
  }
}
