import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';

/// "Where to?" search and saved destinations (Home, Work).
///
/// The dashboard never takes typing: the search opens the Navigation
/// module, which hands the route to a maps app. Saved places are not
/// stored yet, so they say "Not set" and show no ETA; ETAs need a routing
/// source and will appear only when one is connected.
class DestinationBar extends StatelessWidget {
  const DestinationBar({required this.onOpenNavigation, this.height = 56, super.key});

  final VoidCallback onOpenNavigation;
  final double height;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Labelled place buttons when there is room, icons otherwise.
      final labelled = constraints.maxWidth >= 560;
      final showPlaces = constraints.maxWidth >= 300;
      return SizedBox(
        height: height,
        child: Row(
          // Buttons fill the bar's height: full-size touch targets.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _SearchButton(onTap: onOpenNavigation)),
            if (showPlaces) ...[
              const SizedBox(width: AppSpacing.sm),
              _PlaceButton(
                icon: Icons.home_rounded,
                label: 'Home',
                labelled: labelled,
                onTap: onOpenNavigation,
              ),
              const SizedBox(width: AppSpacing.sm),
              _PlaceButton(
                icon: Icons.work_rounded,
                label: 'Work',
                labelled: labelled,
                onTap: onOpenNavigation,
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: 'Where to? Open navigation',
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: colors.primary, size: 26),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Where to?',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.titleMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.navigation_rounded, color: colors.onSurfaceVariant, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaceButton extends StatelessWidget {
  const _PlaceButton({
    required this.icon,
    required this.label,
    required this.labelled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool labelled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: '$label · not set',
      child: Semantics(
        button: true,
        label: '$label destination not set. Open navigation',
        excludeSemantics: true,
        child: Material(
          color: colors.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.lgAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppSpacing.minTouchTarget),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: labelled ? AppSpacing.md : AppSpacing.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: colors.onSurfaceVariant),
                    if (labelled) ...[
                      const SizedBox(width: AppSpacing.sm),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(label, style: context.textStyles.labelLarge),
                            Text('Not set', style: context.textStyles.labelSmall),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
