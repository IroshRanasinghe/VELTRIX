import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../core/responsive/screen_info.dart';

/// Shows the active responsive classification. Useful while building
/// layouts for head units, tablets and desktop monitors.
class ScreenInfoPanel extends StatelessWidget {
  const ScreenInfoPanel({required this.screen, super.key});

  final ScreenInfo screen;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Viewport', '${screen.width.round()} × ${screen.height.round()} dp'),
      ('Width class', screen.widthClass.name),
      ('Height class', screen.heightClass.name),
      ('Orientation', screen.orientation.name),
      ('Aspect ratio', screen.aspectRatio.toStringAsFixed(2)),
      ('Pixel ratio', '${screen.devicePixelRatio.toStringAsFixed(2)}×'),
      if (screen.isUltraWide) ('Profile', 'Ultra-wide head unit'),
    ];
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Display', style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label, style: text.bodySmall, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      flex: 2,
                      child: Text(
                        value,
                        style: text.labelLarge,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
