import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../domain/entities/dashboard_catalog.dart';

/// Stored dock names → modules, skipping names this build does not know
/// and duplicates.
List<FeatureDestination> resolveDock(List<String> names) {
  final byName = FeatureDestination.values.asNameMap();
  final seen = <FeatureDestination>{};
  return [
    for (final name in names) ?byName[name],
  ].where(seen.add).take(DashboardCatalog.maxDockItems).toList();
}

/// Left navigation rail for landscape layouts: brand mark, Home, the
/// user's pinned modules, and Settings at the bottom. Long-press any
/// module to change the pins.
class LauncherRail extends StatelessWidget {
  const LauncherRail({
    required this.dock,
    required this.labelled,
    required this.width,
    required this.onOpen,
    required this.onOpenSettings,
    required this.onCustomize,
    this.current,
    this.onOpenHome,
    this.flat = false,
    super.key,
  });

  final List<FeatureDestination> dock;

  /// Full-height strip with only a right border (garage-v3), instead of
  /// the rounded card used on Home.
  final bool flat;

  /// The module on screen, highlighted instead of Home. Shown after the
  /// pinned modules when it isn't pinned. `null` means Home is on screen.
  final FeatureDestination? current;

  /// Home was tapped while another module is on screen.
  final VoidCallback? onOpenHome;

  /// Labels under icons (tall screens); tooltips only otherwise.
  final bool labelled;
  final double width;
  final ValueChanged<FeatureDestination> onOpen;
  final VoidCallback onOpenSettings;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      label: 'Navigation',
      explicitChildNodes: true,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: flat ? null : AppRadius.xlAll,
          border: flat
              ? Border(right: BorderSide(color: colors.outlineVariant))
              : Border.all(color: colors.outlineVariant),
        ),
        padding: EdgeInsets.symmetric(vertical: flat ? AppSpacing.lg : AppSpacing.sm),
        child: Column(
          children: [
            _BrandMark(labelled: labelled),
            SizedBox(height: labelled ? AppSpacing.md : AppSpacing.xs),
            _RailItem(
              icon: Icons.space_dashboard_rounded,
              label: 'Home',
              labelled: labelled,
              selected: current == null,
              onTap: current == null ? () {} : (onOpenHome ?? () {}),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final destination in [
                      ...dock,
                      if (current != null && !dock.contains(current)) current!,
                    ])
                      _RailItem(
                        icon: destination.icon,
                        label: destination.label,
                        labelled: labelled,
                        selected: destination == current,
                        onTap: () => onOpen(destination),
                        onLongPress: onCustomize,
                      ),
                  ],
                ),
              ),
            ),
            _RailItem(
              icon: Icons.settings_rounded,
              label: 'Settings',
              labelled: labelled,
              onTap: onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.labelled});

  final bool labelled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mark = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        shape: const BeveledRectangleBorder(
          borderRadius: BorderRadius.only(topRight: Radius.circular(12)),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.primary, Color.lerp(colors.primary, colors.surface, 0.55)!],
        ),
        shadows: [BoxShadow(color: colors.primary.withValues(alpha: 0.35), blurRadius: 16)],
      ),
      child: Text(
        'V',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: colors.onPrimary,
          height: 1,
        ),
      ),
    );
    return Semantics(
      label: AppConstants.appName,
      excludeSemantics: true,
      child: Column(
        children: [
          mark,
          if (labelled) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppConstants.appName,
              style: context.textStyles.labelSmall?.copyWith(
                fontSize: 10,
                letterSpacing: 2.4,
                color: colors.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.labelled,
    required this.onTap,
    this.selected = false,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final bool labelled;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.primary : colors.onSurfaceVariant;
    final item = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      child: Material(
        color: selected ? colors.primary.withValues(alpha: 0.14) : Colors.transparent,
        borderRadius: AppRadius.lgAll,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppRadius.lgAll,
          child: SizedBox(
            height: labelled ? 62 : 52,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 26),
                if (labelled) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.labelSmall?.copyWith(
                      color: selected ? colors.primary : colors.onSurfaceVariant,
                      fontSize: 11,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: labelled ? item : Tooltip(message: label, child: item),
    );
  }
}

/// Bottom navigation for portrait layouts: Home, the first three pinned
/// modules, and Settings.
class LauncherBottomBar extends StatelessWidget {
  const LauncherBottomBar({
    required this.dock,
    required this.onOpen,
    required this.onOpenSettings,
    super.key,
  });

  /// Pinned modules that fit between Home and Settings.
  static const int maxModules = 3;

  final List<FeatureDestination> dock;
  final ValueChanged<FeatureDestination> onOpen;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final modules = dock.take(maxModules).toList();
    return NavigationBar(
      selectedIndex: 0,
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (index) {
        if (index == 0) return;
        if (index <= modules.length) {
          onOpen(modules[index - 1]);
        } else {
          onOpenSettings();
        }
      },
      destinations: [
        const NavigationDestination(icon: Icon(Icons.space_dashboard_rounded), label: 'Home'),
        for (final destination in modules)
          NavigationDestination(icon: Icon(destination.icon), label: destination.label),
        const NavigationDestination(icon: Icon(Icons.settings_rounded), label: 'Settings'),
      ],
    );
  }
}
