import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../places/domain/entities/saved_place.dart';
import '../../../../places/presentation/bloc/places_cubit.dart';
import '../atlas/atlas_handoff.dart';

/// "Where to?" search and saved destinations (Home, Work), styled as
/// mockup 02's `.search` field and `.chip` place buttons.
///
/// The dashboard never takes typing: the search opens the Navigation
/// module, which hands the route to a maps app, and the mic (when
/// [onVoice] is set) opens the voice assistant. Home and Work come from
/// Places (the app-wide `PlacesCubit`): a saved one hands its address to
/// the default maps app on tap (only then, as with the quick places); one
/// not set says "Not set" and opens Settings › Places. No ETA: that needs a
/// routing source and will appear only when one is connected.
class DestinationBar extends StatelessWidget {
  const DestinationBar({required this.onOpenNavigation, this.onVoice, this.height = 56, super.key});

  final VoidCallback onOpenNavigation;
  final VoidCallback? onVoice;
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
            Expanded(
              child: _SearchButton(onTap: onOpenNavigation, onVoice: onVoice),
            ),
            if (showPlaces) ...[
              const SizedBox(width: AppSpacing.sm + AppSpacing.xxs),
              _PlaceButton(
                slot: PlaceSlot.home,
                icon: Icons.home_rounded,
                label: 'Home',
                labelled: labelled,
              ),
              const SizedBox(width: AppSpacing.sm + AppSpacing.xxs),
              _PlaceButton(
                slot: PlaceSlot.work,
                icon: Icons.work_rounded,
                label: 'Work',
                labelled: labelled,
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Mockup `.search .mic`: a 42 px Ion square inside the 56 dp bar.
const double _micSize = 42;

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap, required this.onVoice});

  final VoidCallback onTap;
  final VoidCallback? onVoice;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Where to? Open navigation',
              excludeSemantics: true,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: colors.primary, size: 22),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Where to?',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.titleMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (onVoice case final onVoice?)
            Tooltip(
              message: 'Voice search',
              child: Semantics(
                button: true,
                label: 'Voice search',
                excludeSemantics: true,
                child: InkWell(
                  onTap: onVoice,
                  child: SizedBox(
                    width: AppSpacing.minTouchTarget,
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: SizedBox.square(
                          dimension: _micSize,
                          child: Icon(Icons.mic_rounded, color: colors.onPrimary, size: 22),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlaceButton extends StatelessWidget {
  const _PlaceButton({
    required this.slot,
    required this.icon,
    required this.label,
    required this.labelled,
  });

  final PlaceSlot slot;
  final IconData icon;
  final String label;
  final bool labelled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final place = context.select<PlacesCubit, SavedPlace?>((c) => c.state[slot]);
    void onTap() => openPlace(context, place);
    return Tooltip(
      message: place == null ? '$label · not set' : '$label · ${displayAddress(place)}',
      child: Semantics(
        button: true,
        label: placeSemanticLabel(label, place),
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
                padding: EdgeInsets.symmetric(horizontal: labelled ? AppSpacing.lg : AppSpacing.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: colors.primary, size: 20),
                    if (labelled) ...[
                      const SizedBox(width: AppSpacing.sm),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(label, style: context.textStyles.bodyLarge),
                            // Mockup 02: the label alone once the place is set.
                            if (place == null)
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

/// Mockup 26's "Where to?" card on phones: the search field grown into a
/// card that fills the space between the hero and the media card. Opens
/// Navigation (the dashboard never takes typing).
class WhereToCard extends StatelessWidget {
  const WhereToCard({required this.onOpenNavigation, super.key});

  final VoidCallback onOpenNavigation;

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
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpenNavigation,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg + AppSpacing.xxs),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: colors.primary, size: 20),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Where to?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                    ),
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
