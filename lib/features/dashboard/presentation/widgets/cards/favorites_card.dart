import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../dashboard_panel.dart';
import '../dashboard_widget_info.dart';

/// Large launch buttons for the user's favorite shortcuts. Shows as many as
/// fit at touch-friendly size.
class FavoritesCard extends StatelessWidget {
  const FavoritesCard({required this.shortcuts, required this.onLaunch, super.key});

  final List<DashboardShortcut> shortcuts;
  final ValueChanged<DashboardShortcut> onLaunch;

  static const double _minButtonWidth = 84;
  static const double _minButtonHeight = 88;

  @override
  Widget build(BuildContext context) => DashboardPanel(
    padding: const EdgeInsets.all(AppSpacing.sm),
    child: LayoutBuilder(
      builder: (context, constraints) {
        if (shortcuts.isEmpty) {
          return const Center(child: TileCaption('Edit the dashboard to pick favorites'));
        }
        final columns = math.max(1, (constraints.maxWidth / _minButtonWidth).floor());
        final rows = math.max(1, (constraints.maxHeight / _minButtonHeight).floor());
        final visible = shortcuts.take(columns * rows).toList();
        final usedRows = (visible.length / columns).ceil();
        return Column(
          children: [
            for (var r = 0; r < usedRows; r++)
              Expanded(
                child: Row(
                  children: [
                    for (var c = 0; c < columns; c++)
                      Expanded(
                        child: r * columns + c < visible.length
                            ? _ShortcutButton(
                                shortcut: visible[r * columns + c],
                                onTap: () => onLaunch(visible[r * columns + c]),
                              )
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _ShortcutButton extends StatelessWidget {
  const _ShortcutButton({required this.shortcut, required this.onTap});

  final DashboardShortcut shortcut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: shortcut.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon tile takes whatever height the label leaves, up to 64.
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 64, maxHeight: 64),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.14),
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: FractionallySizedBox(
                        widthFactor: 0.5,
                        heightFactor: 0.5,
                        child: FittedBox(child: Icon(shortcut.icon, color: colors.primary)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                shortcut.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
