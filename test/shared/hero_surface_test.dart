import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/theme/app_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/shared/components/hero_surface.dart';
import 'package:veltrix/shared/models/theme_options.dart';

Future<ShapeDecoration> _decorationIn(
  WidgetTester tester,
  AppThemeMode mode, {
  bool accentWash = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(mode: mode),
      home: Scaffold(
        body: HeroSurface(accentWash: accentWash, child: const SizedBox(width: 200, height: 80)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: find.byType(HeroSurface), matching: find.byType(DecoratedBox)).first,
  );
  return box.decoration as ShapeDecoration;
}

void main() {
  testWidgets('Daylight panels carry the mockup soft shadow (0 6px 20px)', (tester) async {
    final day = await _decorationIn(tester, AppThemeMode.light);
    expect(day.shadows, hasLength(1));
    expect(day.shadows!.single.color, AppColors.panelShadowDay);
    expect(day.shadows!.single.offset, const Offset(0, 6));
    expect(day.shadows!.single.blurRadius, 20);
  });

  testWidgets('night panels are flat', (tester) async {
    final night = await _decorationIn(tester, AppThemeMode.automotive);
    expect(night.shadows, isEmpty);
  });

  testWidgets('accent wash ends pale Ion by day and keeps the navy gradient at night', (
    tester,
  ) async {
    final day = await _decorationIn(tester, AppThemeMode.light, accentWash: true);
    final dayColors = (day.gradient! as LinearGradient).colors;
    expect(dayColors.first, AppColors.light.container);
    expect(dayColors.last, isNot(AppColors.light.container));
    expect(dayColors.last.b, greaterThan(dayColors.last.r));

    final night = await _decorationIn(tester, AppThemeMode.automotive, accentWash: true);
    expect((night.gradient! as LinearGradient).colors, [
      AppColors.automotive.container,
      AppColors.automotive.containerLow,
    ]);
  });
}
