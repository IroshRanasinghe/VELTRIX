import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/driving/driving_state_cubit.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/responsive/screen_info.dart';
import '../settings_routes.dart';

/// The Settings frame (spec §5.4, mockups 17–24): a 64 dp header, then
///
/// * **wide** (landscape, the rail layouts): the group list next to the
///   selected group's pane. Picking a group replaces the route, so the URL
///   follows the selection without growing the history;
/// * **portrait:** the list on `/settings`, and each group pushed on its
///   own path.
class SettingsShell extends StatelessWidget {
  const SettingsShell({required this.group, required this.paneBuilder, super.key});

  /// The group named by the route; `null` on `/settings`.
  final SettingsGroup? group;
  final Widget Function(BuildContext context, SettingsGroup group) paneBuilder;

  /// The group list's width on wide layouts (mockup: 270 dp).
  static const double groupListWidth = 270;

  /// Landscape and at least the medium width class (the rail layouts);
  /// anything else is the portrait flow. Shares the [ScreenInfo] rules with
  /// the rest of the app.
  static bool isWide(BoxConstraints constraints) {
    final screen = ScreenInfo(size: constraints.biggest);
    return screen.isLandscape && screen.isAtLeast(WindowSizeClass.medium);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final routeGroup = group;
          if (isWide(constraints)) {
            final selected = routeGroup ?? SettingsGroup.appearance;
            return Column(
              children: [
                SettingsHeader(group: selected, onBack: () => _leave(context)),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: groupListWidth,
                        child: SettingsGroupList(
                          selected: selected,
                          onSelect: (g) {
                            if (g != selected) context.replace(g.path);
                          },
                        ),
                      ),
                      VerticalDivider(width: 1, thickness: 1, color: context.colors.outlineVariant),
                      Expanded(child: _Pane(child: paneBuilder(context, selected))),
                    ],
                  ),
                ),
              ],
            );
          }
          if (routeGroup == null) {
            return Column(
              children: [
                SettingsHeader(onBack: () => _leave(context)),
                Expanded(
                  child: SettingsGroupList(
                    onSelect: (g) => context.push(g.path),
                    header: const MovingBanner(),
                  ),
                ),
              ],
            );
          }
          return Column(
            children: [
              SettingsHeader(
                group: routeGroup,
                onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.settings),
              ),
              Expanded(child: _Pane(child: paneBuilder(context, routeGroup))),
            ],
          );
        },
      ),
    ),
  );

  /// Settings can be the first route (deep link, launcher restart).
  static void _leave(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppRoutes.home);
}

/// A group's detail area: the moving banner, then the pane's content.
/// Settings are a secondary list, so the pane scrolls.
class _Pane extends StatelessWidget {
  const _Pane({required this.child});

  final Widget child;

  /// Keeps rows readable on large monitors.
  static const double _maxWidth = 1100;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
    child: Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MovingBanner(bottomGap: AppSpacing.md),
            child,
          ],
        ),
      ),
    ),
  );
}

/// Back, "Settings", the group name, and the Moving chip while moving.
class SettingsHeader extends StatelessWidget {
  const SettingsHeader({required this.onBack, this.group, super.key});

  final SettingsGroup? group;
  final VoidCallback onBack;

  /// Mockup status-bar height (spec §4.1).
  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final moving = context.select((DrivingStateCubit c) => c.state.moving);
    final group = this.group;
    return Container(
      constraints: const BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              'Settings',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: group == null
                ? const SizedBox.shrink()
                : Text(
                    group.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
          ),
          if (moving) ...[const _MovingChip(), const SizedBox(width: AppSpacing.md)],
        ],
      ),
    );
  }
}

class _MovingChip extends StatelessWidget {
  const _MovingChip();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_rounded, size: AppSpacing.lg, color: colors.primary),
            const SizedBox(width: AppSpacing.xs),
            Text('Moving', maxLines: 1, style: context.textStyles.labelMedium),
          ],
        ),
      ),
    );
  }
}

/// The groups as icon tiles. [selected] is highlighted (wide layouts);
/// without it each tile carries a chevron (portrait list).
class SettingsGroupList extends StatelessWidget {
  const SettingsGroupList({required this.onSelect, this.selected, this.header, super.key});

  final SettingsGroup? selected;
  final ValueChanged<SettingsGroup> onSelect;
  final Widget? header;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
    children: [
      ?header,
      for (final group in SettingsGroup.values)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: _GroupTile(
            key: ValueKey('settings-group-${group.name}'),
            group: group,
            selected: group == selected,
            showChevron: selected == null,
            onTap: () => onSelect(group),
          ),
        ),
    ],
  );
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.selected,
    required this.showChevron,
    required this.onTap,
    super.key,
  });

  final SettingsGroup group;
  final bool selected;
  final bool showChevron;
  final VoidCallback onTap;

  /// Mockup `.q` tile height and icon square.
  static const double _height = 64;
  static const double _iconBox = 40;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: selected ? MaterialType.canvas : MaterialType.transparency,
        color: selected ? colors.primary.withValues(alpha: 0.15) : null,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: _iconBox,
                    height: _iconBox,
                    decoration: BoxDecoration(
                      color: selected ? colors.primary : colors.surfaceContainerHighest,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(
                      group.icon,
                      size: AppSpacing.xl,
                      color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      group.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.titleMedium?.copyWith(
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                  if (showChevron)
                    Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mockup 24's banner: shown only while [DrivingStateCubit] says the car is
/// moving, with the live speed (spec §5.4 "While moving", §8).
class MovingBanner extends StatelessWidget {
  const MovingBanner({this.bottomGap = AppSpacing.sm, super.key});

  /// Space below the banner when it shows.
  final double bottomGap;

  /// Mockup 24's speed readout size.
  static const double _speedSize = 26;

  @override
  Widget build(BuildContext context) => BlocBuilder<DrivingStateCubit, DrivingState>(
    buildWhen: (previous, current) =>
        previous.moving != current.moving ||
        previous.speedKmh?.round() != current.speedKmh?.round(),
    builder: (context, state) {
      if (!state.moving) return const SizedBox.shrink();
      final colors = context.colors;
      final text = context.textStyles;
      final speed = state.speedKmh;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomGap),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.07),
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.primary.withValues(alpha: 0.33)),
            ),
            child: Row(
              children: [
                Icon(Icons.lock_rounded, color: colors.primary, size: AppSpacing.xl),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Some settings are locked while you drive',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'They unlock when the car stops. Viewing is still fine.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  speed == null ? '—' : '${speed.round()}',
                  maxLines: 1,
                  style: AppTypography.numeral(fontSize: _speedSize, color: colors.onSurface),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'km/h',
                  maxLines: 1,
                  style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
