import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// A widget's position on the grid, in cells.
final class GridSlot extends Equatable {
  const GridSlot({
    required this.column,
    required this.row,
    required this.columnSpan,
    required this.rowSpan,
  });

  final int column;
  final int row;
  final int columnSpan;
  final int rowSpan;

  @override
  List<Object?> get props => [column, row, columnSpan, rowSpan];

  @override
  String toString() => 'GridSlot(c$column r$row ${columnSpan}x$rowSpan)';
}

/// Result of [packGrid]: one slot per input item, in input order.
final class GridPacking extends Equatable {
  const GridPacking({required this.slots, required this.rowCount});

  final List<GridSlot> slots;
  final int rowCount;

  @override
  List<Object?> get props => [slots, rowCount];
}

/// Dense first-fit packing: each item, in order, takes the top-most then
/// left-most free area that fits it, so small widgets fill holes left by
/// larger ones. Spans wider than the grid are clamped to [columns].
GridPacking packGrid(List<({int columnSpan, int rowSpan})> items, {required int columns}) {
  assert(columns > 0, 'columns must be positive');
  final occupied = <List<bool>>[];

  bool isFree(int row, int column, int columnSpan, int rowSpan) {
    for (var r = row; r < row + rowSpan; r++) {
      if (r >= occupied.length) return true; // rows below are still empty
      for (var c = column; c < column + columnSpan; c++) {
        if (occupied[r][c]) return false;
      }
    }
    return true;
  }

  void occupy(GridSlot slot) {
    while (occupied.length < slot.row + slot.rowSpan) {
      occupied.add(List.filled(columns, false));
    }
    for (var r = slot.row; r < slot.row + slot.rowSpan; r++) {
      for (var c = slot.column; c < slot.column + slot.columnSpan; c++) {
        occupied[r][c] = true;
      }
    }
  }

  final slots = <GridSlot>[];
  for (final item in items) {
    final columnSpan = math.min(math.max(item.columnSpan, 1), columns);
    final rowSpan = math.max(item.rowSpan, 1);
    GridSlot? slot;
    for (var row = 0; slot == null; row++) {
      for (var column = 0; column + columnSpan <= columns; column++) {
        if (isFree(row, column, columnSpan, rowSpan)) {
          slot = GridSlot(column: column, row: row, columnSpan: columnSpan, rowSpan: rowSpan);
          break;
        }
      }
    }
    occupy(slot);
    slots.add(slot);
  }
  return GridPacking(slots: slots, rowCount: occupied.length);
}
