import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/theme/app_colors.dart';
import 'package:veltrix/app/theme/app_semantic_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
import 'package:veltrix/features/settings/domain/services/vehicle_accent.dart';
import 'package:veltrix/shared/models/theme_options.dart';

void main() {
  group('AppTheme.build', () {
    test('defaults to automotive dark with cyan accent', () {
      final theme = AppTheme.build();
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AppColors.automotive.surface);
      expect(theme.colorScheme.primary, Color(AccentColorOption.cyan.argb));
    });

    test('dark and automotive differ only in surfaces', () {
      final dark = AppTheme.build(mode: AppThemeMode.dark);
      final automotive = AppTheme.build();
      expect(dark.brightness, Brightness.dark);
      expect(dark.colorScheme.surface, isNot(automotive.colorScheme.surface));
      expect(dark.colorScheme.primary, automotive.colorScheme.primary);
    });

    test('light theme is light and keeps a contrast-safe primary', () {
      final light = AppTheme.build(mode: AppThemeMode.light);
      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, AppColors.light.surface);
      // Vivid cyan on white fails contrast, so a darker tone is used.
      expect(light.colorScheme.primary, isNot(Color(AccentColorOption.cyan.argb)));
    });

    test('onPrimary reads at least 4.5:1 on primary for every accent and mode', () {
      for (final mode in AppThemeMode.values) {
        for (final accent in AccentColorOption.values) {
          final scheme = AppTheme.build(mode: mode, accent: accent).colorScheme;
          expect(
            _contrast(scheme.onPrimary, scheme.primary),
            greaterThanOrEqualTo(4.5),
            reason: '${mode.name}/${accent.name}',
          );
        }
      }
    });

    test('day Ion takes the dark ink label (mockup `.seg .on`)', () {
      final scheme = AppTheme.build(mode: AppThemeMode.light).colorScheme;
      expect(scheme.onPrimary, AppColors.onAccentInk);
    });

    test('registers semantic colors extension', () {
      final ext = AppTheme.build().extension<AppSemanticColors>();
      expect(ext, isNotNull);
      expect(ext!.danger, AppColors.danger);
    });

    test('buttons meet the automotive minimum touch target', () {
      final theme = AppTheme.build();
      final size = theme.filledButtonTheme.style!.minimumSize!.resolve({});
      expect(size!.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
    });

    test('defines card and input component themes', () {
      final theme = AppTheme.build();
      expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
      expect(theme.inputDecorationTheme.filled, isTrue);
    });
  });

  group('spec §3.1 palettes', () {
    test('Midnight (night) maps the spec tokens onto the surface roles', () {
      const p = AppColors.automotive;
      expect(p.surface, const Color(0xFF060A12)); // bg
      expect(p.containerLow, const Color(0xFF0B111C)); // s1
      expect(p.container, const Color(0xFF111A28)); // s2
      expect(p.containerHigh, const Color(0xFF182335)); // s3
      expect(p.outlineVariant, const Color(0xFF22304A)); // line
      expect(p.onSurface, const Color(0xFFE8EEF7)); // tx
      expect(p.onSurfaceVariant, const Color(0xFF8A9AB3)); // tx2
    });

    test('Daylight (day) maps the spec tokens onto the surface roles', () {
      const p = AppColors.light;
      expect(p.surface, const Color(0xFFEEF2F7)); // bg
      expect(p.containerLow, const Color(0xFFF7F9FC)); // s1
      expect(p.container, const Color(0xFFFFFFFF)); // s2
      expect(p.containerHigh, const Color(0xFFE6EBF2)); // s3
      expect(p.outlineVariant, const Color(0xFFD3DBE6)); // line
      expect(p.onSurface, const Color(0xFF0E1620)); // tx
      expect(p.onSurfaceVariant, const Color(0xFF5A6778)); // tx2
    });

    test('Ion is #00D1FF at night and #0096C7 by day', () {
      expect(AppTheme.build().colorScheme.primary, const Color(0xFF00D1FF));
      expect(AppTheme.build(mode: AppThemeMode.light).colorScheme.primary, const Color(0xFF0096C7));
      // Ion picked as "Match my car"'s fallback is the same Ion.
      expect(
        AppTheme.build(
          mode: AppThemeMode.light,
          accentArgb: AccentColorOption.cyan.argb,
        ).colorScheme.primary,
        const Color(0xFF0096C7),
      );
    });

    group('Match my car at night', () {
      // Every paint in the catalogue that is coloured enough to be an
      // accent (greys, whites and blacks fall back to Ion).
      final paints = RegExp(r'"argb": "#([0-9A-Fa-f]{6})"')
          .allMatches(File('assets/vehicles/catalogue.json').readAsStringSync())
          .map((m) => 0xFF000000 | int.parse(m.group(1)!, radix: 16))
          .toSet()
          .where((argb) => vehicleAccentArgb(argb) != null)
          .toList();

      test('the catalogue has coloured paints to check', () {
        expect(paints, isNotEmpty);
        expect(paints, contains(0xFF1F4FB8), reason: 'Blue Metallic, 2.6:1 before the fix');
      });

      for (final (name, mode, palette) in [
        ('Midnight', AppThemeMode.automotive, AppColors.automotive),
        ('Graphite', AppThemeMode.dark, AppColors.dark),
      ]) {
        test('$name: every catalogue paint reads at least 4.5:1 on the surface', () {
          for (final paint in paints) {
            final primary = AppTheme.build(mode: mode, accentArgb: paint).colorScheme.primary;
            expect(
              _contrast(primary, palette.surface),
              greaterThanOrEqualTo(AppTheme.minNightAccentContrast),
              reason: '#${paint.toRadixString(16)} on $name',
            );
            // Same hue: still the car's colour, only lighter.
            expect(
              HSLColor.fromColor(primary).hue,
              closeTo(HSLColor.fromColor(Color(paint)).hue, 1),
              reason: '#${paint.toRadixString(16)} on $name',
            );
          }
        });
      }

      test('an accent that already reads is left exactly as it is', () {
        expect(
          AppTheme.build(accentArgb: AccentColorOption.cyan.argb).colorScheme.primary,
          const Color(0xFF00D1FF),
        );
      });
    });

    test('other accents keep their contrast-safe day tone', () {
      final amber = AppTheme.build(mode: AppThemeMode.light, accent: AccentColorOption.amber);
      expect(amber.colorScheme.primary, isNot(Color(AccentColorOption.amber.argb)));
      expect(amber.colorScheme.primary, isNot(const Color(0xFF0096C7)));
    });

    for (final (name, mode, palette) in [
      ('Midnight', AppThemeMode.automotive, AppColors.automotive),
      ('Daylight', AppThemeMode.light, AppColors.light),
    ]) {
      test('$name text is at least 4.5:1 on bg, s1 and s2', () {
        for (final ground in [palette.surface, palette.containerLow, palette.container]) {
          expect(_contrast(palette.onSurface, ground), greaterThanOrEqualTo(4.5));
          expect(_contrast(palette.onSurfaceVariant, ground), greaterThanOrEqualTo(4.5));
        }
        expect(AppTheme.build(mode: mode).scaffoldBackgroundColor, palette.surface);
      });
    }

    test('status colours: spec values at night, darker by day and 4.5:1 on s2', () {
      final night = AppTheme.build().extension<AppSemanticColors>()!;
      expect(night.success, const Color(0xFF3DDC84));
      expect(night.warning, const Color(0xFFFFB300));
      expect(night.danger, const Color(0xFFFF4D57));
      final day = AppTheme.build(mode: AppThemeMode.light).extension<AppSemanticColors>()!;
      for (final (n, d) in [
        (night.success, day.success),
        (night.warning, day.warning),
        (night.danger, day.danger),
      ]) {
        expect(d.computeLuminance(), lessThan(n.computeLuminance()));
        // Used as pill and label text ("CONNECTED", "Reset…").
        expect(_contrast(d, AppColors.light.container), greaterThanOrEqualTo(4.5));
      }
    });

    test('panels: soft shadow by day, none at night; the mark is bright Ion', () {
      final day = AppTheme.build(mode: AppThemeMode.light).extension<AppSemanticColors>()!;
      final night = AppTheme.build().extension<AppSemanticColors>()!;
      expect(day.panelShadow, AppColors.panelShadowDay);
      expect(night.panelShadow.a, 0);
      expect(day.brandMark, const Color(0xFF00D1FF));
      expect(night.brandMark, const Color(0xFF00D1FF));
    });
  });

  test('AppSemanticColors lerps between instances', () {
    const a = AppSemanticColors(
      success: Colors.black,
      warning: Colors.black,
      danger: Colors.black,
      info: Colors.black,
      accentGlow: Colors.black,
    );
    final b = a.copyWith(success: Colors.white);
    expect(a.lerp(b, 1).success, Colors.white);
    expect(a.lerp(null, 0.5), a);
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}
