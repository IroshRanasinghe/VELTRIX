// Renders the main screens to PNGs so they can be compared with the mockup
// screenshots by eye. Not part of the normal `flutter test` run (it lives
// outside test/); run it on its own:
//
//   flutter test tool/render_screens/render_screens_test.dart
//
// It loads the real fonts (BarlowCondensed from assets/fonts, Roboto and the
// Material icons from the Flutter SDK) so text and icons are real glyphs, and
// decodes the car photos in assets/cars/ for real. Without those local images
// the car falls back to the code-drawn illustration.
//
// Known gap: text whose style has no font family (the theme's button and app
// bar styles: AppTypography.fontFamily is null, the platform default on a
// device) renders as test-font boxes here; it is real text on a device.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';
import 'package:veltrix/features/dashboard/domain/entities/power_status.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/pages/home_dashboard_page.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/features/vehicle/presentation/widgets/vehicle_artwork.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../test/helpers/connectivity_fakes.dart';
import '../../test/helpers/dashboard_fakes.dart';
import '../../test/helpers/media_fakes.dart';
import '../../test/helpers/pump_app.dart';
import '../../test/helpers/vehicle_fakes.dart';

/// Where the PNGs go (next to the mockup screenshots of the phase 1 plan).
const _outDir = '.superpowers/sdd/2026-12-12-veltrix-phase-1/renders';

/// Toyota Aqua in Gray Metallic, gloss: the car of mockups 02 and 06.
const _aqua = VehicleProfile(
  makeId: 'toyota',
  modelId: 'aqua',
  year: 2013,
  variantId: 'hybrid',
  paintId: 'gray-metallic',
);

const _hd = Size(1280, 720);

void main() {
  setUpAll(_loadFonts);
  tearDown(getIt.reset);

  _render('02-home-hero', _hd, AppRoutes.home);
  // Mockup 05: no GPS fix, no internet (weather paused after an earlier
  // reading), nothing playing.
  _render('05-home-nothing', _hd, AppRoutes.home, nothing: true, offline: true);
  _render('25-home-short', const Size(1280, 480), AppRoutes.home);
  _render('26-home-phone', const Size(390, 844), AppRoutes.home);
  _render('06-garage', _hd, FeatureDestination.vehicle.path);
  _render('17-settings-appearance', _hd, SettingsGroup.appearance.path);
  // Mockup 17 is drawn in daylight; the night render stays for comparison.
  _render('17-settings-appearance-day', _hd, SettingsGroup.appearance.path, stored: _daylight);
  _render('18-settings-driving', _hd, SettingsGroup.driving.path);
  // Mockups 20 and 23 are drawn in daylight.
  _render('20-settings-my-vehicle', _hd, SettingsGroup.myVehicle.path, stored: _daylight);
  _render('23-settings-about', _hd, SettingsGroup.about.path, stored: _daylight);
  // Mockup 11's mix: a live fix moving at 43 km/h heading NE (15 of 27
  // satellites), network offline, OBD-II not set up.
  _render(
    '11-status',
    _hd,
    FeatureDestination.connectivity.path,
    offline: true,
    speedMps: 12,
    heading: 42,
  );
  _render('12-gps-status', _hd, AppRoutes.gpsStatus, offline: true);

  // The short 800×480 head unit (spec responsive rules; no mockup at this
  // size, so these are compared with the closest mockup by eye).
  const short = Size(800, 480);
  _render('800x480-02-home-hero', short, AppRoutes.home);
  _render('800x480-05-home-nothing', short, AppRoutes.home, nothing: true, offline: true);
  _render('800x480-06-garage', short, FeatureDestination.vehicle.path);
  _render('800x480-17-settings-appearance', short, SettingsGroup.appearance.path);
  _render('800x480-18-settings-driving', short, SettingsGroup.driving.path);
  _render('800x480-20-settings-my-vehicle', short, SettingsGroup.myVehicle.path, stored: _daylight);
  _render('800x480-23-settings-about', short, SettingsGroup.about.path, stored: _daylight);
  _render(
    '800x480-11-status',
    short,
    FeatureDestination.connectivity.path,
    offline: true,
    speedMps: 12,
    heading: 42,
  );
  _render('800x480-12-gps-status', short, AppRoutes.gpsStatus, offline: true);
}

const _daylight = AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysDay));

void _render(
  String name,
  Size size,
  String location, {
  AppSettings stored = const AppSettings(),
  bool offline = false,
  bool nothing = false,
  double speedMps = 0,
  double heading = 45,
}) {
  testWidgets('render $name', (tester) async {
    debugDisableShadows = false;
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _precacheCarPhotos(tester);
    final app = TestApp(
      stored: stored,
      weather: FakeWeatherRepository(result: Success(sampleWeather)),
      power: FakePowerRepository(device: const DeviceBattery(levelPercent: 82, charging: false)),
      media: nothing
          ? FakeMediaSessionRepository(const MediaSessionsSnapshot(access: MediaAccess.granted))
          : FakeMediaSessionRepository(samplePlaying),
      vehicleProfiles: FakeVehicleProfileRepository(_aqua),
      network: FakeNetworkRepository(offline ? NetworkKind.none : NetworkKind.wifi),
      gnss: FakeGnssRepository(initial: sampleSatellites()),
    );
    await app.pump(tester, initialLocation: location);
    if (nothing) {
      // An earlier reading, then the connection drops; GPS never fixes.
      final weather = tester.element(find.byType(HomeDashboardView)).read<WeatherCubit>();
      await weather.updateLocation(6.9271, 79.8612);
      app.weatherRepository.result = const Failed(
        NetworkFailure(NetworkFailureReason.noConnection),
      );
      await weather.refresh();
    } else {
      // A live, stationary GPS fix (mockup 02 shows 0 km/h).
      app.locationRepository.emit(
        fixAt(DateTime.now(), speedMps: speedMps, heading: heading, accuracy: 3),
      );
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final view = tester.binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    final bytes = await tester.runAsync(() async {
      final image = await layer.toImage(Offset.zero & size);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    // Sync IO: real async IO never completes under the test's fake clock.
    final file = File('$_outDir/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!);
    debugDisableShadows = true;
  });
}

/// Decodes every catalogue model photo outside the fake clock, so the car
/// surfaces find them ready (assets missing → the illustration, as in release).
Future<void> _precacheCarPhotos(WidgetTester tester) async {
  for (final make in bundledCatalogue().makes) {
    for (final model in make.models) {
      final image = model.image;
      if (image == null) continue;
      await tester.runAsync(() => CarImageData.load(image).then((_) {}, onError: (Object _) {}));
    }
  }
}

Future<void> _loadFonts() async {
  final sdkFonts = '${_flutterRoot()}/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, Iterable<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('BarlowCondensed', [
    for (final w in ['Light', 'Medium', 'SemiBold']) 'assets/fonts/BarlowCondensed-$w.ttf',
  ]);
  await load('Roboto', [
    for (final w in ['Light', 'Regular', 'Medium', 'Bold', 'Black']) '$sdkFonts/Roboto-$w.ttf',
  ]);
  await load('MaterialIcons', ['$sdkFonts/MaterialIcons-Regular.otf']);
}

/// The Flutter SDK root: from FLUTTER_ROOT, else from the flutter_tester
/// binary (`…/bin/cache/artifacts/engine/<platform>/flutter_tester`).
String _flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null && env.isNotEmpty) return env;
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.path != dir.parent.path) {
    if (File('${dir.path}/bin/flutter').existsSync()) return dir.path;
    dir = dir.parent;
  }
  throw StateError('Flutter SDK not found; set FLUTTER_ROOT');
}
