import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../bloc/telemetry_cubit.dart';

/// The map card at the bottom of the wide Home's right column (mockup
/// `.map`: s1 fill, hairline border, 20 px corners). Tapping opens Maps.
///
/// VELTRIX has no map renderer yet, so with a GPS fix this is a plain card
/// with "Your area · tap for Maps"; it never draws streets it doesn't
/// have. Without a fix it says why there is no map (mockup 05).
class HomeMapCard extends StatelessWidget {
  const HomeMapCard({required this.onOpenMaps, super.key});

  final VoidCallback onOpenMaps;

  @override
  Widget build(BuildContext context) {
    final hasFix = context.select((TelemetryCubit c) => c.state.isAvailable && c.state.fix != null);
    final colors = context.colors;
    final text = context.textStyles;
    final muted = colors.onSurfaceVariant;
    return Semantics(
      button: true,
      label: hasFix
          ? 'Your area. Open Maps'
          : 'No location yet. The map appears once GPS has a fix. Open Maps',
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.panelAll,
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpenMaps,
          child: hasFix
              ? Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xxs),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: colors.surfaceContainerHigh,
                        shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs + AppSpacing.xxs,
                        ),
                        child: Text(
                          'Your area · tap for Maps',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelMedium?.copyWith(color: colors.onSurface),
                        ),
                      ),
                    ),
                  ),
                )
              : Center(
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'No location yet',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(color: muted),
                        ),
                        Text(
                          'The map appears once GPS has a fix',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
