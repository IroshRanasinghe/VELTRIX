import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../shared/models/dashboard_layout.dart';
import '../../domain/layout/dashboard_grid.dart';

/// Pixel geometry of the dashboard grid for a given space.
///
/// Rules:
/// - **Columns** follow the space: 2 on phones (portrait), 4 on tablets and
///   most head units, 6 on wide head units, laptops and desktops.
/// - **Landscape** (head units, desktops) fits every row on one screen when
///   rows can stay at least [minFitRowHeight] tall, so the driver never
///   scrolls. Rows are capped near square so tiles never look stretched.
/// - **Portrait** sizes rows from the cell width and scrolls if needed.
@immutable
class DashboardGridMetrics {
  const DashboardGridMetrics._({
    required this.columns,
    required this.gap,
    required this.cellWidth,
    required this.rowHeight,
    required this.packing,
    required this.scrolls,
  });

  factory DashboardGridMetrics.compute({
    required Size space,
    required List<DashboardWidgetPlacement> placements,
  }) {
    final width = space.width;
    final height = space.height;
    final landscape = width > height;
    final columns = columnsFor(space);
    final gap = width >= 840 ? 16.0 : 12.0;
    final cellWidth = math.max(0.0, (width - gap * (columns - 1)) / columns);

    final packing = packGrid([
      for (final p in placements) (columnSpan: p.size.columnSpan, rowSpan: p.size.rowSpan),
    ], columns: columns);
    final rows = math.max(packing.rowCount, 1);
    final fitRow = (height - gap * (rows - 1)) / rows;

    double rowHeight;
    bool scrolls;
    if (landscape) {
      if (fitRow >= minFitRowHeight) {
        rowHeight = math.min(fitRow, cellWidth * 1.15);
        scrolls = false;
      } else {
        rowHeight = math.max(minScrollRowHeight, cellWidth * 0.6);
        scrolls = true;
      }
    } else {
      // Near-square cells read best in portrait; small tiles stay roomy.
      final lower = math.max(minScrollRowHeight, cellWidth * 0.8);
      final upper = math.max(lower, cellWidth);
      rowHeight = fitRow.clamp(lower, upper);
      scrolls = rows * rowHeight + gap * (rows - 1) > height + 0.5;
    }

    return DashboardGridMetrics._(
      columns: columns,
      gap: gap,
      cellWidth: cellWidth,
      rowHeight: rowHeight,
      packing: packing,
      scrolls: scrolls,
    );
  }

  /// Grid columns for [space]: 2 on phones (portrait), 6 on wide landscape
  /// spaces (≈2:1 head units, laptops, desktops), 4 otherwise.
  static int columnsFor(Size space) {
    final width = space.width;
    final aspect = space.height <= 0 ? 0.0 : width / space.height;
    if (width < 600) return 2;
    if (width >= 1180 || (aspect >= 1.9 && width >= 700)) return 6;
    return 4;
  }

  /// Shortest row that still fits every card's compact layout.
  static const double minFitRowHeight = 84;

  /// Row height floor when the grid scrolls anyway.
  static const double minScrollRowHeight = 112;

  final int columns;
  final double gap;
  final double cellWidth;
  final double rowHeight;
  final GridPacking packing;

  /// `true` when the content is taller than the space.
  final bool scrolls;

  double get contentHeight {
    final rows = packing.rowCount;
    return rows == 0 ? 0 : rows * rowHeight + gap * (rows - 1);
  }

  Rect rectOf(int index) {
    final slot = packing.slots[index];
    return Rect.fromLTWH(
      slot.column * (cellWidth + gap),
      slot.row * (rowHeight + gap),
      slot.columnSpan * cellWidth + (slot.columnSpan - 1) * gap,
      slot.rowSpan * rowHeight + (slot.rowSpan - 1) * gap,
    );
  }
}
