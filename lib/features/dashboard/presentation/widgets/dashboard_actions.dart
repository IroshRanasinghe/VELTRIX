import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/result.dart';
import '../../domain/entities/dashboard_catalog.dart';
import '../bloc/dashboard_cubit.dart';
import 'dashboard_sheets.dart';

// Customization flows shared by every Home layout. Each reads the
// DashboardCubit from [context], applies the change immediately and tells
// the user if it could not be saved (the change still applies this session).

Future<void> saveDashboardChange(
  BuildContext context,
  Future<Result<void>> Function() change, {
  String failure = 'Could not save the dashboard layout',
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await change();
  if (result.isSuccess) return;
  messenger.showSnackBar(SnackBar(content: Text(failure)));
}

Future<void> addDashboardWidget(BuildContext context) async {
  final cubit = context.read<DashboardCubit>();
  final kind = await showAddWidgetSheet(context, cubit.state.hiddenKinds);
  if (kind != null && context.mounted) await saveDashboardChange(context, () => cubit.add(kind));
}

Future<void> confirmDashboardReset(BuildContext context) async {
  final cubit = context.read<DashboardCubit>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Reset dashboard?'),
      content: const Text('Widgets return to their default positions and sizes.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
      ],
    ),
  );
  if ((confirmed ?? false) && context.mounted) {
    await saveDashboardChange(context, cubit.resetLayout);
  }
}

Future<void> editFavorites(BuildContext context) async {
  final cubit = context.read<DashboardCubit>();
  final ids = await showFavoritesSheet(context, cubit.state.favoriteIds);
  if (ids != null && context.mounted) {
    await saveDashboardChange(context, () => cubit.setFavorites(ids));
  }
}

Future<void> editDock(BuildContext context) async {
  final cubit = context.read<DashboardCubit>();
  final dock = await showDockSheet(context, cubit.state.dock);
  if (dock != null && context.mounted) {
    await saveDashboardChange(
      context,
      () => cubit.setDock(dock),
      failure: 'Could not save the navigation',
    );
  }
}

/// The compact layouts' "Customize home" sheet: shows or hides tiles (as
/// chips), then opens the picker the user chose, if any.
Future<void> customizeHome(BuildContext context, {required int columns}) async {
  final cubit = context.read<DashboardCubit>();
  final displayed = cubit.state.placementsFor(columns);
  final visible = {for (final p in displayed) p.kind!};
  final result = await showHomeOptionsSheet(context, visible: visible);
  if (result == null || !context.mounted) return;

  var current = displayed;
  for (final kind in DashboardCatalog.tileKinds) {
    final show = result.visible.contains(kind);
    if (show == visible.contains(kind)) continue;
    await saveDashboardChange(
      context,
      () => show ? cubit.add(kind) : cubit.remove(kind, from: current),
    );
    if (!context.mounted) return;
    current = cubit.state.placements;
  }

  switch (result.open) {
    case HomeOption.shortcuts:
      await editFavorites(context);
    case HomeOption.navigation:
      await editDock(context);
    case null:
      break;
  }
}
