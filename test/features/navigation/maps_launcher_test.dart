import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/navigation/data/url_maps_launcher.dart';
import 'package:veltrix/features/navigation/domain/maps_launcher.dart';
import 'package:veltrix/features/navigation/domain/nearby_kind.dart';
import 'package:veltrix/shared/models/maps_app.dart';

const _android = PlatformCapabilities(platform: TargetPlatform.android);
const _macos = PlatformCapabilities(platform: TargetPlatform.macOS);

/// Records launches. A URI is "openable" when [openable] says so.
class _Device {
  _Device({this.openable = _any, this.throwOn = _none});

  static bool _any(Uri _) => true;
  static bool _none(Uri _) => false;

  final bool Function(Uri uri) openable;
  final bool Function(Uri uri) throwOn;
  final launched = <Uri>[];
  final probed = <Uri>[];

  Future<bool> launch(Uri uri) async {
    launched.add(uri);
    if (throwOn(uri)) throw StateError('no handler');
    return openable(uri);
  }

  Future<bool> canLaunch(Uri uri) async {
    probed.add(uri);
    return openable(uri);
  }

  UrlMapsLauncher launcher([PlatformCapabilities platform = _android]) =>
      UrlMapsLauncher(launch: launch, canLaunch: canLaunch, platform: platform);
}

bool _isWaze(Uri uri) => uri.host == 'waze.com' || uri.scheme == 'waze';
bool _isGoogleApp(Uri uri) => uri.scheme == 'google.navigation' || uri.scheme == 'geo';

void main() {
  test('navigates with Google Maps', () async {
    final device = _Device();

    final result = await device.launcher().navigateTo(
      'No. 24, Main Street',
      preferred: MapsApp.googleMaps,
    );

    expect(result, MapsHandoff.opened);
    expect(device.launched.single.toString(), 'google.navigation:q=No.%2024%2C%20Main%20Street');
  });

  test('navigates with Waze', () async {
    final device = _Device();

    final result = await device.launcher().navigateTo('Galle Road', preferred: MapsApp.waze);

    expect(result, MapsHandoff.opened);
    expect(device.launched.single.toString(), 'https://waze.com/ul?q=Galle%20Road&navigate=yes');
  });

  test('encodes addresses with reserved and non-Latin characters', () async {
    final device = _Device();
    const address = '12 & 14/B #3, කොළඹ\n07';

    await device.launcher().navigateTo(address, preferred: MapsApp.googleMaps);
    await device.launcher().navigateTo(address, preferred: MapsApp.waze);

    const expected = '12 & 14/B #3, කොළඹ, 07';
    final google = device.launched[0];
    expect(Uri.decodeComponent(google.path.substring('q='.length)), expected);
    final waze = device.launched[1];
    expect(waze.queryParameters['q'], expected);
    expect(waze.queryParameters['navigate'], 'yes');
  });

  test('blank addresses are never sent', () async {
    final device = _Device();

    final result = await device.launcher().navigateTo(' \n ', preferred: MapsApp.googleMaps);

    expect(result, MapsHandoff.failed);
    expect(device.launched, isEmpty);
  });

  test('searches nearby with each app', () async {
    final device = _Device();

    await device.launcher().searchNearby(NearbyKind.fuel, preferred: MapsApp.googleMaps);
    await device.launcher().searchNearby(NearbyKind.parking, preferred: MapsApp.waze);

    expect(device.launched[0].toString(), 'geo:0,0?q=fuel%20station');
    expect(device.launched[1].toString(), 'https://waze.com/ul?q=parking');
  });

  test('shows a location with each app', () async {
    final device = _Device();

    await device.launcher().showLocation(6.9271, 79.8612, preferred: MapsApp.googleMaps);
    await device.launcher().showLocation(6.9271, 79.8612, preferred: MapsApp.waze);

    expect(device.launched[0].toString(), 'geo:6.92710,79.86120?q=6.92710,79.86120');
    expect(device.launched[1].toString(), 'https://waze.com/ul?ll=6.92710,79.86120');
  });

  test('falls back when the chosen app is missing', () async {
    final device = _Device(openable: (uri) => !_isWaze(uri));

    final result = await device.launcher().navigateTo('Galle Road', preferred: MapsApp.waze);

    expect(result, MapsHandoff.openedFallback);
    expect(device.launched.first.host, 'waze.com');
    expect(device.launched.last.scheme, 'google.navigation');
  });

  test('a launch that throws counts as a missing app', () async {
    final device = _Device(throwOn: _isGoogleApp);

    final result = await device.launcher().navigateTo('Galle Road', preferred: MapsApp.googleMaps);

    expect(result, MapsHandoff.openedFallback);
    expect(device.launched.last.host, 'waze.com');
  });

  test('falls back to the web when neither app opens', () async {
    final device = _Device(openable: (uri) => uri.host == 'www.google.com');

    final result = await device.launcher().navigateTo('Galle Road', preferred: MapsApp.googleMaps);

    expect(result, MapsHandoff.openedFallback);
    expect(
      device.launched.last.toString(),
      'https://www.google.com/maps/search/?api=1&query=Galle%20Road',
    );
  });

  test('nothing can open shows failed', () async {
    final device = _Device(openable: (_) => false);

    expect(
      await device.launcher().navigateTo('Galle Road', preferred: MapsApp.googleMaps),
      MapsHandoff.failed,
    );
    expect(
      await device.launcher().searchNearby(NearbyKind.fuel, preferred: MapsApp.waze),
      MapsHandoff.failed,
    );
    expect(
      await device.launcher().showLocation(6.9, 79.8, preferred: MapsApp.googleMaps),
      MapsHandoff.failed,
    );
  });

  test('every launch throwing shows failed', () async {
    final device = _Device(throwOn: (_) => true);

    final result = await device.launcher().navigateTo('Galle Road', preferred: MapsApp.waze);

    expect(result, MapsHandoff.failed);
  });

  test('desktop opens web link', () async {
    final device = _Device();
    final launcher = device.launcher(_macos);

    expect(await launcher.installed(), isEmpty);
    final result = await launcher.navigateTo('Galle Road', preferred: MapsApp.waze);

    expect(result, MapsHandoff.openedFallback);
    expect(device.launched.single.host, 'www.google.com');
    expect(device.probed, isEmpty);
  });

  group('installed', () {
    test('lists the apps the device can open', () async {
      final device = _Device(openable: (uri) => uri.scheme == 'waze');
      expect(await device.launcher().installed(), {MapsApp.waze});

      final both = _Device();
      expect(await both.launcher().installed(), {MapsApp.googleMaps, MapsApp.waze});
    });

    test('a probe that throws counts as not installed', () async {
      final launcher = UrlMapsLauncher(
        launch: (_) async => true,
        canLaunch: (_) async => throw StateError('boom'),
        platform: _android,
      );
      expect(await launcher.installed(), isEmpty);
    });
  });
}
