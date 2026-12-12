import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/models/dashboard_layout.dart';
import '../layout/dashboard_grid_metrics.dart';

/// Builds the tile for [placement] at [index] of [displayed], the layout
/// currently on screen.
typedef DashboardTileBuilder =
    Widget Function(
      BuildContext context,
      DashboardWidgetPlacement placement,
      int index,
      List<DashboardWidgetPlacement> displayed,
    );

/// Lays widgets out on the packed grid. Each tile is absolutely positioned
/// and animates to its new rect when the layout, a size, or the window
/// changes, so customizing and rotating feel continuous.
class DashboardGridView extends StatelessWidget {
  const DashboardGridView({
    required this.placementsFor,
    required this.tileBuilder,
    required this.onAddWidget,
    super.key,
  });

  /// The layout to show on a grid with the given column count.
  final List<DashboardWidgetPlacement> Function(int columns) placementsFor;
  final DashboardTileBuilder tileBuilder;
  final VoidCallback onAddWidget;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final placements = placementsFor(DashboardGridMetrics.columnsFor(constraints.biggest));
        if (placements.isEmpty) return _EmptyDashboard(onAddWidget: onAddWidget);
        final metrics = DashboardGridMetrics.compute(
          space: constraints.biggest,
          placements: placements,
        );
        final grid = SizedBox(
          width: constraints.maxWidth,
          height: metrics.contentHeight,
          child: Stack(
            children: [
              for (var i = 0; i < placements.length; i++)
                _positioned(
                  key: ValueKey(placements[i].kind),
                  rect: metrics.rectOf(i),
                  animate: !reduceMotion,
                  child: tileBuilder(context, placements[i], i, placements),
                ),
            ],
          ),
        );
        return metrics.scrolls
            ? SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: grid,
              )
            : Align(alignment: Alignment.topCenter, child: grid);
      },
    );
  }

  Widget _positioned({
    required Key key,
    required Rect rect,
    required bool animate,
    required Widget child,
  }) => animate
      ? AnimatedPositioned.fromRect(
          key: key,
          rect: rect,
          duration: AppDurations.medium + const Duration(milliseconds: 80),
          curve: Curves.easeOutCubic,
          child: child,
        )
      : Positioned.fromRect(key: key, rect: rect, child: child);
}

class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard({required this.onAddWidget});

  final VoidCallback onAddWidget;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.dashboard_customize_rounded, size: 56, color: context.colors.onSurfaceVariant),
        const SizedBox(height: AppSpacing.md),
        Text('Your dashboard is empty', style: context.textStyles.titleLarge),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(180, AppSpacing.minTouchTarget)),
          onPressed: onAddWidget,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add widget'),
        ),
      ],
    ),
  );
}
