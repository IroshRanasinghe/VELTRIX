import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/responsive/breakpoints.dart';
import 'package:veltrix/core/responsive/responsive_layout.dart';
import 'package:veltrix/core/responsive/responsive_value.dart';
import 'package:veltrix/core/responsive/screen_info.dart';

void main() {
  group('Breakpoints.widthClassOf', () {
    test('classifies each boundary', () {
      expect(Breakpoints.widthClassOf(390), WindowSizeClass.compact);
      expect(Breakpoints.widthClassOf(599.9), WindowSizeClass.compact);
      expect(Breakpoints.widthClassOf(600), WindowSizeClass.medium);
      expect(Breakpoints.widthClassOf(840), WindowSizeClass.expanded);
      expect(Breakpoints.widthClassOf(1200), WindowSizeClass.large);
      expect(Breakpoints.widthClassOf(1600), WindowSizeClass.extraLarge);
      expect(Breakpoints.widthClassOf(2560), WindowSizeClass.extraLarge);
    });

    test('classifies height independently', () {
      expect(Breakpoints.heightClassOf(400), WindowHeightClass.compact);
      expect(Breakpoints.heightClassOf(720), WindowHeightClass.medium);
      expect(Breakpoints.heightClassOf(1080), WindowHeightClass.expanded);
    });
  });

  group('ScreenInfo', () {
    test('phone portrait', () {
      final screen = ScreenInfo(size: const Size(390, 844), devicePixelRatio: 3);
      expect(screen.widthClass, WindowSizeClass.compact);
      expect(screen.isPortrait, isTrue);
      expect(screen.isUltraWide, isFalse);
      expect(screen.maxContentWidth, isNull);
    });

    test('1280x480 head unit is ultra-wide and short landscape', () {
      final screen = ScreenInfo(size: const Size(1280, 480));
      expect(screen.widthClass, WindowSizeClass.large);
      expect(screen.heightClass, WindowHeightClass.medium);
      expect(screen.isUltraWide, isTrue);
      expect(screen.isLandscape, isTrue);
    });

    test('1024x400 head unit is short landscape', () {
      final screen = ScreenInfo(size: const Size(1024, 400));
      expect(screen.isShortLandscape, isTrue);
    });

    test('32" monitor caps content width instead of stretching', () {
      final screen = ScreenInfo(size: const Size(2560, 1440));
      expect(screen.widthClass, WindowSizeClass.extraLarge);
      expect(screen.maxContentWidth, isNotNull);
      expect(screen.maxContentWidth, lessThan(screen.width));
    });

    test('gutter grows with width', () {
      expect(
        ScreenInfo(size: const Size(390, 800)).pageGutter,
        lessThan(ScreenInfo(size: const Size(1920, 1080)).pageGutter),
      );
    });

    test('gridColumns respects min tile width and bounds', () {
      final screen = ScreenInfo(size: const Size(1000, 600));
      expect(screen.gridColumns(minTileWidth: 200), 5);
      expect(screen.gridColumns(minTileWidth: 200, max: 3), 3);
      expect(ScreenInfo(size: const Size(100, 600)).gridColumns(minTileWidth: 200), 1);
    });

    test('zero height does not divide by zero', () {
      expect(ScreenInfo(size: const Size(800, 0)).aspectRatio, 0);
    });
  });

  group('ResponsiveValue', () {
    const value = ResponsiveValue<int>(compact: 1, expanded: 3);

    test('returns exact match', () {
      expect(value.resolve(WindowSizeClass.compact), 1);
      expect(value.resolve(WindowSizeClass.expanded), 3);
    });

    test('falls back to nearest smaller class', () {
      expect(value.resolve(WindowSizeClass.medium), 1);
      expect(value.resolve(WindowSizeClass.extraLarge), 3);
    });
  });

  group('ResponsiveLayout', () {
    Future<void> pumpAt(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ResponsiveLayout(
            compact: (_, _) => const Text('compact'),
            expanded: (_, _) => const Text('expanded'),
          ),
        ),
      );
    }

    testWidgets('uses compact layout on phones', (tester) async {
      await pumpAt(tester, const Size(400, 800));
      expect(find.text('compact'), findsOneWidget);
    });

    testWidgets('uses expanded layout on tablets and falls back upward', (tester) async {
      await pumpAt(tester, const Size(1920, 1080));
      expect(find.text('expanded'), findsOneWidget);
    });

    testWidgets('ResponsiveBuilder measures parent constraints, not window', (tester) async {
      ScreenInfo? measured;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 300,
              height: 200,
              child: ResponsiveBuilder(
                builder: (_, screen) {
                  measured = screen;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(measured!.size, const Size(300, 200));
      expect(measured!.widthClass, WindowSizeClass.compact);
    });
  });
}
