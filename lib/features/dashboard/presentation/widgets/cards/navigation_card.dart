import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../dashboard_panel.dart';

/// Primary call to action: start navigation.
class NavigationCard extends StatelessWidget {
  const NavigationCard({required this.onOpen, super.key});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DashboardPanel(
      highlight: true,
      onTap: onOpen,
      semanticLabel: 'Navigate',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth > constraints.maxHeight * 1.6 && constraints.maxWidth >= 220;
          final iconSize = (constraints.biggest.shortestSide * 0.42).clamp(28.0, 72.0);
          final badge = DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.primary,
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.45),
                  blurRadius: iconSize * 0.6,
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(iconSize * 0.22),
              child: Icon(Icons.navigation_rounded, size: iconSize * 0.7, color: colors.onPrimary),
            ),
          );
          final label = Text(
            'Navigate',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.titleLarge,
          );
          if (!wide) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: FittedBox(child: badge)),
                const SizedBox(height: AppSpacing.sm),
                label,
              ],
            );
          }
          return Row(
            children: [
              badge,
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    label,
                    if (constraints.maxHeight >= 64) ...[
                      const SizedBox(height: AppSpacing.xs),
                      const TileCaption('Where to?'),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          );
        },
      ),
    );
  }
}
