import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/features/dashboard/domain/entities/dashboard_catalog.dart';
import 'package:veltrix/features/dashboard/domain/layout/dashboard_grid.dart';
import 'package:veltrix/features/dashboard/presentation/layout/dashboard_grid_metrics.dart';
import 'package:veltrix/shared/models/dashboard_layout.dart';

({int columnSpan, int rowSpan}) span(int c, int r) => (columnSpan: c, rowSpan: r);

void main() {
  group('packGrid', () {
    test('places items left to right, top to bottom', () {
      final packing = packGrid([span(1, 1), span(1, 1), span(1, 1)], columns: 2);
      expect(packing.slots, const [
        GridSlot(column: 0, row: 0, columnSpan: 1, rowSpan: 1),
        GridSlot(column: 1, row: 0, columnSpan: 1, rowSpan: 1),
        GridSlot(column: 0, row: 1, columnSpan: 1, rowSpan: 1),
      ]);
      expect(packing.rowCount, 2);
    });

    test('small items fill holes beside a large item (dense packing)', () {
      // 4 columns: large 2x2 at left, then wide, then two smalls under it.
      final packing = packGrid([span(2, 2), span(2, 1), span(1, 1), span(1, 1)], columns: 4);
      expect(packing.slots[1], const GridSlot(column: 2, row: 0, columnSpan: 2, rowSpan: 1));
      expect(packing.slots[2], const GridSlot(column: 2, row: 1, columnSpan: 1, rowSpan: 1));
      expect(packing.slots[3], const GridSlot(column: 3, row: 1, columnSpan: 1, rowSpan: 1));
      expect(packing.rowCount, 2);
    });

    test('clamps spans wider than the grid', () {
      final packing = packGrid([span(4, 1)], columns: 2);
      expect(packing.slots.single.columnSpan, 2);
    });

    test('never overlaps items', () {
      final items = [
        for (final p in DashboardCatalog.defaultLayout) span(p.size.columnSpan, p.size.rowSpan),
      ];
      for (final columns in [2, 4, 6]) {
        final cells = <(int, int)>{};
        for (final slot in packGrid(items, columns: columns).slots) {
          for (var r = slot.row; r < slot.row + slot.rowSpan; r++) {
            for (var c = slot.column; c < slot.column + slot.columnSpan; c++) {
              expect(cells.add((r, c)), isTrue, reason: 'overlap at $r,$c with $columns columns');
              expect(c, lessThan(columns));
            }
          }
        }
      }
    });

    test('empty input has no rows', () {
      expect(packGrid([], columns: 4).rowCount, 0);
    });
  });

  group('DashboardCatalog', () {
    test('default layout uses only allowed sizes and every tile kind once', () {
      final kinds = DashboardCatalog.defaultLayout.map((p) => p.kind).toList();
      expect(kinds.toSet().length, kinds.length);
      expect(kinds.toSet(), DashboardCatalog.tileKinds.toSet());
      for (final p in DashboardCatalog.defaultLayout) {
        expect(DashboardCatalog.sizesOf(p.kind!), contains(p.size), reason: '${p.kind}');
      }
    });

    test('default layouts fill their grids without gaps', () {
      int cells(List<DashboardWidgetPlacement> layout) =>
          layout.fold(0, (sum, p) => sum + p.size.columnSpan * p.size.rowSpan);
      // The tile area is 2 columns wide, or 4 on very wide side columns.
      for (final columns in [2, 4]) {
        final layout = DashboardCatalog.defaultLayoutFor(columns);
        final packing = packGrid([
          for (final p in layout) span(p.size.columnSpan, p.size.rowSpan),
        ], columns: columns);
        expect(cells(layout), packing.rowCount * columns, reason: '$columns columns');
        expect(layout.map((p) => p.kind).toSet(), DashboardCatalog.tileKinds.toSet());
      }
    });

    test('normalize: null means default layout', () {
      expect(DashboardCatalog.normalize(null), DashboardCatalog.defaultLayout);
    });

    test('normalize: empty stays empty (user removed everything)', () {
      expect(DashboardCatalog.normalize(const []), isEmpty);
    });

    test('normalize drops unknown kinds and duplicates, fixes unsupported sizes', () {
      final result = DashboardCatalog.normalize(const [
        DashboardWidgetPlacement(kind: null),
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.weather,
          size: DashboardWidgetSize.large,
        ),
        DashboardWidgetPlacement(kind: DashboardWidgetKind.weather),
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.battery,
          size: DashboardWidgetSize.large, // not supported by battery
        ),
      ]);
      expect(result, const [
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.weather,
          size: DashboardWidgetSize.large,
        ),
        DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
      ]);
    });

    test('normalize migrates layouts saved before the hero: hero-owned kinds drop out', () {
      final result = DashboardCatalog.normalize(const [
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.speedometer,
          size: DashboardWidgetSize.large,
        ),
        DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
        DashboardWidgetPlacement(kind: DashboardWidgetKind.clock, size: DashboardWidgetSize.wide),
        DashboardWidgetPlacement(kind: DashboardWidgetKind.media, size: DashboardWidgetSize.wide),
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.favorites,
          size: DashboardWidgetSize.large,
        ),
        DashboardWidgetPlacement(kind: DashboardWidgetKind.compass),
      ]);
      expect(result, const [
        DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.favorites,
          size: DashboardWidgetSize.large,
        ),
      ]);
    });

    test('unknown stored values deserialize safely', () {
      final placement = DashboardWidgetPlacement.fromJson({'kind': 'hologram', 'size': 'huge'});
      expect(placement.kind, isNull);
      expect(placement.size, DashboardWidgetSize.small);
    });

    test('nextSize cycles through allowed sizes', () {
      const kind = DashboardWidgetKind.weather;
      var size = DashboardWidgetSize.small;
      final seen = <DashboardWidgetSize>[];
      for (var i = 0; i < DashboardCatalog.sizesOf(kind).length; i++) {
        size = DashboardCatalog.nextSize(kind, size);
        seen.add(size);
      }
      expect(seen.toSet(), DashboardCatalog.sizesOf(kind).toSet());
      expect(seen.last, DashboardWidgetSize.small);
    });
  });

  group('DashboardGridMetrics', () {
    DashboardGridMetrics metricsFor(Size size) =>
        DashboardGridMetrics.compute(space: size, placements: DashboardCatalog.defaultLayout);

    test('column count follows the space', () {
      expect(metricsFor(const Size(358, 700)).columns, 2); // phone portrait
      expect(metricsFor(const Size(700, 900)).columns, 4); // tablet portrait
      expect(metricsFor(const Size(960, 500)).columns, 6); // 1024x600 head unit (≈2:1)
      expect(metricsFor(const Size(944, 680)).columns, 4); // 1024x768 POS
      expect(metricsFor(const Size(1200, 600)).columns, 6); // laptop / wide unit
      expect(metricsFor(const Size(760, 300)).columns, 6); // phone landscape
    });

    test('landscape head units fit on one screen without scrolling', () {
      for (final size in const [Size(960, 500), Size(1200, 380), Size(1840, 620)]) {
        final metrics = metricsFor(size);
        expect(metrics.scrolls, isFalse, reason: '$size');
        expect(metrics.contentHeight, lessThanOrEqualTo(size.height + 0.01), reason: '$size');
        expect(metrics.rowHeight, greaterThanOrEqualTo(DashboardGridMetrics.minFitRowHeight));
      }
    });

    test('phone portrait scrolls with comfortable rows', () {
      final metrics = DashboardGridMetrics.compute(
        space: const Size(358, 480),
        placements: const [
          DashboardWidgetPlacement(
            kind: DashboardWidgetKind.favorites,
            size: DashboardWidgetSize.large,
          ),
          DashboardWidgetPlacement(
            kind: DashboardWidgetKind.weather,
            size: DashboardWidgetSize.tall,
          ),
          DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
          DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
        ],
      );
      expect(metrics.scrolls, isTrue);
      expect(metrics.rowHeight, greaterThanOrEqualTo(DashboardGridMetrics.minScrollRowHeight));
    });

    test('tiles stay inside the width and do not overlap', () {
      for (final size in const [Size(358, 700), Size(960, 500), Size(1680, 900)]) {
        final metrics = metricsFor(size);
        final rects = [
          for (var i = 0; i < DashboardCatalog.defaultLayout.length; i++) metrics.rectOf(i),
        ];
        for (final rect in rects) {
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(size.width + 0.01));
        }
        for (var a = 0; a < rects.length; a++) {
          for (var b = a + 1; b < rects.length; b++) {
            final overlap = rects[a].intersect(rects[b]);
            expect(overlap.width > 0.01 && overlap.height > 0.01, isFalse, reason: '$size $a/$b');
          }
        }
      }
    });
  });
}
