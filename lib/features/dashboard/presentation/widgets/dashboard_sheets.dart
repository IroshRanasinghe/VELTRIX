import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/models/dashboard_layout.dart';
import '../../domain/entities/dashboard_catalog.dart';
import 'dashboard_widget_info.dart';

/// Lets the user pick a hidden widget to add back. Returns the choice.
Future<DashboardWidgetKind?> showAddWidgetSheet(
  BuildContext context,
  List<DashboardWidgetKind> hidden,
) => showModalBottomSheet<DashboardWidgetKind>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.sm),
          child: Text('Add widget', style: context.textStyles.titleLarge),
        ),
        for (final kind in hidden)
          ListTile(
            minTileHeight: AppSpacing.minTouchTarget + AppSpacing.sm,
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            leading: Icon(kind.icon, color: context.colors.primary, size: 28),
            title: Text(kind.label),
            subtitle: Text(kind.description),
            trailing: const Icon(Icons.add_rounded),
            onTap: () => Navigator.of(context).pop(kind),
          ),
      ],
    ),
  ),
);

/// Lets the user choose and order favorite shortcuts. Returns the new id
/// list, or `null` when dismissed.
Future<List<String>?> showFavoritesSheet(BuildContext context, List<String> current) =>
    showModalBottomSheet<List<String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => _FavoritesSheet(initial: current),
    );

class _FavoritesSheet extends StatefulWidget {
  const _FavoritesSheet({required this.initial});

  final List<String> initial;

  @override
  State<_FavoritesSheet> createState() => _FavoritesSheetState();
}

class _FavoritesSheetState extends State<_FavoritesSheet> {
  late final List<String> _selected = [...widget.initial];

  void _toggle(String id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.8;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Row(
                children: [
                  Expanded(child: Text('Favorites', style: context.textStyles.titleLarge)),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(96, AppSpacing.minTouchTarget),
                    ),
                    onPressed: () => Navigator.of(context).pop(_selected),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, 0),
              child: Text(
                'Shortcuts appear in the order you select them.',
                style: context.textStyles.bodySmall,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                children: [
                  for (final shortcut in DashboardShortcut.available)
                    CheckboxListTile(
                      minTileHeight: AppSpacing.minTouchTarget + AppSpacing.sm,
                      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      secondary: Icon(shortcut.icon, color: context.colors.primary),
                      title: Text(shortcut.label),
                      subtitle: _selected.contains(shortcut.id)
                          ? Text('#${_selected.indexOf(shortcut.id) + 1}')
                          : null,
                      value: _selected.contains(shortcut.id),
                      onChanged: (_) => _toggle(shortcut.id),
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

/// What the "Customize home" sheet asks the page to open next.
enum HomeOption { shortcuts }

/// Compact layouts' customization: which tiles show (as chips), and an
/// entry point to the shortcut picker. Returns `null` when
/// dismissed, so unsaved switch changes are discarded.
Future<({HomeOption? open, Set<DashboardWidgetKind> visible})?> showHomeOptionsSheet(
  BuildContext context, {
  required Set<DashboardWidgetKind> visible,
}) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (context) => _HomeOptionsSheet(initial: visible),
);

class _HomeOptionsSheet extends StatefulWidget {
  const _HomeOptionsSheet({required this.initial});

  final Set<DashboardWidgetKind> initial;

  @override
  State<_HomeOptionsSheet> createState() => _HomeOptionsSheetState();
}

class _HomeOptionsSheetState extends State<_HomeOptionsSheet> {
  late final Set<DashboardWidgetKind> _visible = {...widget.initial};

  void _close([HomeOption? open]) => Navigator.of(context).pop((open: open, visible: _visible));

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Row(
              children: [
                Expanded(child: Text('Customize home', style: context.textStyles.titleLarge)),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(96, AppSpacing.minTouchTarget),
                  ),
                  onPressed: _close,
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              children: [
                for (final kind in DashboardCatalog.tileKinds)
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                    secondary: Icon(kind.icon, color: context.colors.primary),
                    title: Text('Show ${kind.label.toLowerCase()}'),
                    subtitle: Text(kind.description),
                    value: _visible.contains(kind),
                    onChanged: (show) => setState(() {
                      if (show) {
                        _visible.add(kind);
                      } else {
                        _visible.remove(kind);
                      }
                    }),
                  ),
                const Divider(),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  leading: const Icon(Icons.apps_rounded),
                  title: const Text('Choose shortcuts'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _close(HomeOption.shortcuts),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
