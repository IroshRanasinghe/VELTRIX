import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/injection.dart';
import '../../../../navigation/domain/maps_app.dart';
import '../../../../navigation/domain/maps_launcher.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../../../settings/presentation/bloc/general_settings_cubit.dart';

/// Hands a destination, search or position to the driver's default maps app
/// and tells them when no maps app could be opened.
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
  if (result == MapsHandoff.failed) {
    messenger?.showSnackBar(const SnackBar(content: Text("Couldn't open a maps app")));
    return false;
  }
  return true;
}
