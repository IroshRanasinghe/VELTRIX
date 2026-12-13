import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../shared/models/maps_app.dart';
import '../../../../navigation/domain/maps_launcher.dart';
import '../../../../places/domain/entities/saved_place.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../../../settings/presentation/bloc/general_settings_cubit.dart';
import '../../../../settings/presentation/settings_routes.dart';

/// Hands a destination, search or position to the driver's default maps app
/// and tells them when no maps app could be opened, or when a fallback opened
/// instead of their default.
///
/// VELTRIX never draws a route itself, so this is the only way the Atlas
/// widgets navigate. [launcher] is injectable for tests; production code
/// leaves it `null` and gets the DI-registered one. Returns whether a maps
/// app (or the web fallback) opened.
Future<bool> handOffToMaps(
  BuildContext context,
  Future<MapsHandoff> Function(MapsLauncher launcher, MapsApp preferred) handOff, {
  MapsLauncher? launcher,
}) async {
  final GeneralSettings general = context.read<GeneralSettingsCubit>().state;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final result = await handOff(launcher ?? getIt<MapsLauncher>(), general.mapsApp);
  switch (result) {
    case MapsHandoff.failed:
      messenger?.showSnackBar(const SnackBar(content: Text("Couldn't open a maps app")));
      return false;
    case MapsHandoff.openedFallback:
      // The launcher doesn't say which fallback opened (the other app or
      // the web), so the line names only the app that couldn't.
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            "Couldn't open ${general.mapsApp.label} — opened another maps option",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
      return true;
    case MapsHandoff.opened:
      return true;
  }
}

/// A saved address on one line ("No. 24, Main Street, Dehiattakandiya").
String displayAddress(SavedPlace place) => place.address.split(RegExp(r'\s*[\r\n]+\s*')).join(', ');

/// What a screen reader says for a Home or Work button: what the tap does.
String placeSemanticLabel(String title, SavedPlace? place) => place == null
    ? '$title not set. Set the address in Places'
    : '$title, ${displayAddress(place)}. Open in maps';

/// The one rule for tapping Home or Work, wherever it is drawn (Hero's
/// chips, Atlas's quick places). A saved address goes to the maps app, and
/// only now, on the driver's tap. One not set opens Settings › Places to
/// set it; nothing is sent.
void openPlace(BuildContext context, SavedPlace? place, {MapsLauncher? launcher}) {
  if (place == null) {
    unawaited(context.push(SettingsGroup.places.path));
    return;
  }
  unawaited(
    handOffToMaps(
      context,
      (l, app) => l.navigateTo(place.address, preferred: app),
      launcher: launcher,
    ),
  );
}
