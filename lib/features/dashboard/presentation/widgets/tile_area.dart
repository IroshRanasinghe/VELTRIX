import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/models/dashboard_layout.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/power_cubit.dart';
import '../layout/dashboard_grid_metrics.dart';
import 'cards/battery_card.dart';
import 'cards/favorites_card.dart';
import 'cards/weather_card.dart';
import 'dashboard_actions.dart';
import 'dashboard_grid_view.dart';
import 'dashboard_tile.dart';
import 'dashboard_widget_info.dart';
import 'hero/hero_header.dart';
import 'home_common.dart';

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
                      IconButton(
                        tooltip: 'Customize navigation',
                        icon: const Icon(Icons.view_sidebar_rounded),
                        onPressed: () => editDock(context),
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

/// Short head units: the tiles as one row of chips (weather, battery and
/// each shortcut), ending in an Edit chip.
class TileChipStrip extends StatelessWidget {
  const TileChipStrip({required this.onOpenRoute, required this.columns, super.key});

  final ValueChanged<String> onOpenRoute;

  /// Grid width whose default layout decides the chips before the user
  /// customizes.
  final int columns;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardCubit>().state;
    if (!state.loaded) return const SizedBox.shrink();
    // Status chips (weather, battery) lead; shortcuts follow.
    final placements = [...state.placementsFor(columns)]
      ..sort(
        (a, b) =>
            (a.kind == DashboardWidgetKind.favorites ? 1 : 0) -
            (b.kind == DashboardWidgetKind.favorites ? 1 : 0),
      );
    final chips = <Widget>[
      for (final placement in placements)
        ...switch (placement.kind!) {
          DashboardWidgetKind.weather => [
            _ChipFrame(child: WeatherSummary(units: state.units, dense: true)),
          ],
          DashboardWidgetKind.battery => [const _BatteryChip()],
          DashboardWidgetKind.favorites => [
            for (final shortcut in DashboardShortcut.resolve(state.favoriteIds))
              _ShortcutChip(
                icon: shortcut.icon,
                label: shortcut.label,
                onTap: () => onOpenRoute(shortcut.route),
              ),
          ],
          _ => const <Widget>[],
        },
    ];
    // Edit stays pinned at the end, reachable without scrolling.
    return Row(
      children: [
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: chips.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (_, index) => Center(child: chips[index]),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _ShortcutChip(
          icon: Icons.tune_rounded,
          label: 'Edit',
          tooltip: 'Customize home',
          onTap: () => customizeHome(context, columns: columns),
        ),
      ],
    );
  }
}

class _ChipFrame extends StatelessWidget {
  const _ChipFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 48, maxWidth: 320),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: AppRadius.pillAll,
      border: Border.all(color: context.colors.outlineVariant),
    ),
    child: Center(widthFactor: 1, child: child),
  );
}

class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({required this.icon, required this.label, required this.onTap, this.tooltip});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final chip = Material(
      color: context.colors.surfaceContainer,
      shape: StadiumBorder(side: BorderSide(color: context.colors.outlineVariant)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: context.colors.primary),
                const SizedBox(width: AppSpacing.sm),
                Text(label, style: context.textStyles.labelLarge),
              ],
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip, child: chip);
  }
}

class _BatteryChip extends StatelessWidget {
  const _BatteryChip();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PowerCubit>().state;
    final String label;
    final IconData icon;
    if (state.vehicleVoltage case final volts?) {
      label = '${volts.toStringAsFixed(1)} V';
      icon = Icons.car_repair_rounded;
    } else if (state.device case final device?) {
      label = '${device.levelPercent}%';
      icon = device.charging ? Icons.battery_charging_full_rounded : Icons.battery_std_rounded;
    } else {
      return const SizedBox.shrink(); // nothing readable: no chip
    }
    return _ChipFrame(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: context.semanticColors.success),
          const SizedBox(width: AppSpacing.sm),
          Text(label, style: context.textStyles.labelLarge),
          const SizedBox(width: AppSpacing.xs),
          const DemoBadge(),
        ],
      ),
    );
  }
}
