import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/theme/app_colors.dart';
import 'package:veltrix/app/theme/app_semantic_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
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
      // Vivid cyan on white fails contrast, so the seeded tone is used.
      expect(light.colorScheme.primary, isNot(Color(AccentColorOption.cyan.argb)));
    });

    test('every accent produces a valid theme with readable onPrimary', () {
      for (final mode in AppThemeMode.values) {
        for (final accent in AccentColorOption.values) {
          final scheme = AppTheme.build(mode: mode, accent: accent).colorScheme;
          final contrastOk = ThemeData.estimateBrightnessForColor(scheme.primary) == Brightness.dark
              ? scheme.onPrimary == Colors.white
              : scheme.onPrimary == Colors.black;
          expect(contrastOk, isTrue, reason: '${mode.name}/${accent.name}');
        }
      }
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
