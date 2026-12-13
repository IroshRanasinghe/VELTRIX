import 'package:flutter/material.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/components/veltrix_mark.dart';

/// The fixed navigation (spec §4, mockups 02 and 05): the same entries in
/// the same order everywhere, so the driver learns where things are.
enum RailEntry {
  home('Home', Icons.home_outlined),
  maps('Maps', Icons.near_me_rounded),
  music('Music', Icons.music_note_rounded),
  phone('Phone', Icons.phone_rounded),
  radio('Radio', Icons.radio_rounded),
  apps('Apps', Icons.apps_rounded),
  settings('Settings', Icons.settings_rounded);

  const RailEntry(this.label, this.icon);

  final String label;
  final IconData icon;

  /// Where the entry leads.
  String get route => switch (this) {
    home => AppRoutes.home,
    maps => FeatureDestination.navigation.path,
    music => FeatureDestination.media.path,
    phone => FeatureDestination.phone.path,
    radio => FeatureDestination.radio.path,
    apps => FeatureDestination.apps.path,
    settings => AppRoutes.settings,
  };
}

/// Mockup `.rail` / `.ri` measurements.
abstract final class _RailMetrics {
  /// `.rail` width with labels; icons only on short screens.
  static const double width = 84;
  static const double compactWidth = 72;

  /// `.ri` tile: 60 × 56, 16 px corners, a 3 px Ion edge when selected.
  static const double itemWidth = 60;
  static const double selectedEdge = 3;
  static const double icon = 22;
  static const double label = 10;

  /// `.rail` padding and gap (8). Short screens close the gaps so seven
  /// 56 dp items fit a 480 dp unit under the 56 dp status bar without
  /// scrolling (6 + 7 × 56 + 6 × 2 + 6 = 416 of 424 dp).
  static const double padding = 14;
  static const double compactPadding = 6;
  static const double gap = AppSpacing.sm;
  static const double compactGap = AppSpacing.xxs;

  /// The VELTRIX mark at the top, where there is no status bar (Garage).
  static const double mark = 34;
}

/// Left navigation rail for landscape layouts (mockup `.rail`): a flat
/// strip with a right border holding Home, Maps, Music, Phone, Radio and
/// Apps, with Settings at the bottom.
class LauncherRail extends StatelessWidget {
  const LauncherRail({
    required this.labelled,
    required this.onOpen,
    this.selected = RailEntry.home,
    this.showMark = false,
    super.key,
  });

  /// Labels under icons (tall screens); tooltips only otherwise.
  final bool labelled;

  /// The entry on screen; `null` when the screen isn't one of them (Garage).
  final RailEntry? selected;

  /// The VELTRIX mark above the entries, for screens without the status
  /// bar that carries it.
  final bool showMark;

  final ValueChanged<RailEntry> onOpen;

  static double widthFor({required bool labelled}) =>
      labelled ? _RailMetrics.width : _RailMetrics.compactWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gap = labelled ? _RailMetrics.gap : _RailMetrics.compactGap;
    final padding = labelled ? _RailMetrics.padding : _RailMetrics.compactPadding;
    Widget item(RailEntry entry) => _RailItem(
      entry: entry,
      labelled: labelled,
      selected: entry == selected,
      onTap: () => onOpen(entry),
    );
    final entries = RailEntry.values.where((e) => e != RailEntry.settings).toList();
    return Semantics(
      container: true,
      label: 'Navigation',
      explicitChildNodes: true,
      child: Container(
        width: widthFor(labelled: labelled),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border(right: BorderSide(color: colors.outlineVariant)),
        ),
        padding: EdgeInsets.symmetric(vertical: padding),
        child: Column(
          children: [
            if (showMark) ...[
              const VeltrixMark(size: _RailMetrics.mark),
              SizedBox(height: gap + AppSpacing.sm),
            ],
            // Fits every landscape head unit; scrolls only on a phone
            // turned on its side.
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final (i, entry) in entries.indexed) ...[
                      if (i > 0) SizedBox(height: gap),
                      item(entry),
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(height: gap),
            item(RailEntry.settings),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.entry,
    required this.labelled,
    required this.selected,
    required this.onTap,
  });

  final RailEntry entry;
  final bool labelled;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.primary : colors.onSurfaceVariant;
    final item = SizedBox(
      key: const ValueKey('rail-item'),
      width: _RailMetrics.itemWidth,
      height: AppSpacing.minTouchTarget,
      child: Material(
        color: selected ? colors.primary.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              if (selected)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: _RailMetrics.selectedEdge,
                  child: ColoredBox(color: colors.primary),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(entry.icon, color: color, size: _RailMetrics.icon),
                    if (labelled) ...[
                      const SizedBox(height: 1),
                      Text(
                        entry.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textStyles.labelSmall?.copyWith(
                          color: color,
                          fontSize: _RailMetrics.label,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      label: entry.label,
      excludeSemantics: true,
      child: Tooltip(message: entry.label, child: item),
    );
  }
}

/// Bottom navigation for portrait layouts (mockup 26): five icon tiles,
/// the selected one tinted with an Ion bottom edge.
class LauncherBottomBar extends StatelessWidget {
  const LauncherBottomBar({required this.onOpen, this.selected = RailEntry.home, super.key});

  /// The phone's subset of the rail, in rail order.
  static const List<RailEntry> entries = [
    RailEntry.home,
    RailEntry.maps,
    RailEntry.music,
    RailEntry.apps,
    RailEntry.settings,
  ];

  /// Mockup bar height and its 48 × 44 tiles.
  static const double height = 64;
  static const Size _tile = Size(48, 44);

  final RailEntry selected;
  final ValueChanged<RailEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      label: 'Navigation',
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                for (final entry in entries)
                  Expanded(
                    child: _BarItem(
                      entry: entry,
                      selected: entry == selected,
                      onTap: () => onOpen(entry),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({required this.entry, required this.selected, required this.onTap});

  final RailEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tile = Container(
      width: LauncherBottomBar._tile.width,
      height: LauncherBottomBar._tile.height,
      decoration: BoxDecoration(
        color: selected ? colors.primary.withValues(alpha: 0.15) : null,
        borderRadius: AppRadius.mdAll,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (selected)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _RailMetrics.selectedEdge,
              child: ColoredBox(color: colors.primary),
            ),
          Center(
            child: Icon(
              entry.icon,
              size: _RailMetrics.icon,
              color: selected ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      label: entry.label,
      excludeSemantics: true,
      child: Tooltip(
        message: entry.label,
        child: InkWell(
          key: const ValueKey('bar-item'),
          onTap: onTap,
          child: Center(child: tile),
        ),
      ),
    );
  }
}
