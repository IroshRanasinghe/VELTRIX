import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/constants/app_constants.dart';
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
                Expanded(child: SettingsGroupList(onSelect: (g) => context.push(g.path))),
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

/// A group's detail area. Settings are a secondary list, so the pane
/// scrolls. Settings stay usable while the car is moving (owner's call).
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
        child: child,
      ),
    ),
  );
}

/// Back, "Settings", the group name and the app version.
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
          // One flexible group, so the version below stays at the far right.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    'Settings',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (group != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  Flexible(
                    child: Text(
                      group.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Mockups 17–24: "VELTRIX 1.0" on the right.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              '${AppConstants.appName} ${AppConstants.shortVersion}',
              maxLines: 1,
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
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
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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
