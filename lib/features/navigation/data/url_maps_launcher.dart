import 'package:injectable/injectable.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../../shared/models/maps_app.dart';
import '../domain/maps_launcher.dart';
import '../domain/nearby_kind.dart';

/// Hands off to Google Maps or Waze with URIs (spec: hand-off only).
///
/// Only Android has the apps' URI schemes wired up (manifest `<queries>`);
/// every other platform opens the Google Maps web link, so [installed] is
/// empty there and the result is [MapsHandoff.openedFallback].
///
/// The `launch` and `canLaunch` arguments are seams so tests use fakes; the
/// real ones are [systemLaunch] and [systemCanLaunch].
@LazySingleton(as: MapsLauncher)
class UrlMapsLauncher implements MapsLauncher {
  UrlMapsLauncher({
    required Future<bool> Function(Uri uri) launch,
    required Future<bool> Function(Uri uri) canLaunch,
    required PlatformCapabilities platform,
  }) : _launch = launch,
       _canLaunch = canLaunch,
       _platform = platform;

  @factoryMethod
  factory UrlMapsLauncher.system(PlatformCapabilities platform) =>
      UrlMapsLauncher(launch: systemLaunch, canLaunch: systemCanLaunch, platform: platform);

  static const _webHost = 'www.google.com';

  final Future<bool> Function(Uri uri) _launch;
  final Future<bool> Function(Uri uri) _canLaunch;
  final PlatformCapabilities _platform;

  /// App links must open a non-browser app, because `https://waze.com/...`
  /// would otherwise open in a browser when Waze is missing and the
  /// fallback would never run. The web fallback is the browser's job.
  static Future<bool> systemLaunch(Uri uri) => launchUrl(
    uri,
    mode: uri.host == _webHost
        ? LaunchMode.externalApplication
        : LaunchMode.externalNonBrowserApplication,
  );

  static Future<bool> systemCanLaunch(Uri uri) => canLaunchUrl(uri);

  @override
  Future<Set<MapsApp>> installed() async {
    if (!_platform.isAndroid) return const {};
    return {
      if (await _can(Uri.parse('google.navigation:q='))) MapsApp.googleMaps,
      if (await _can(Uri.parse('waze://'))) MapsApp.waze,
    };
  }

  @override
  Future<MapsHandoff> navigateTo(String address, {required MapsApp preferred}) {
    final cleaned = address
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .join(', ');
    if (cleaned.isEmpty) return Future.value(MapsHandoff.failed);
    final q = Uri.encodeComponent(cleaned);
    return _handOff(preferred, {
      MapsApp.googleMaps: 'google.navigation:q=$q',
      MapsApp.waze: 'https://waze.com/ul?q=$q&navigate=yes',
    }, webQuery: q);
  }

  @override
  Future<MapsHandoff> searchNearby(NearbyKind kind, {required MapsApp preferred}) {
    final q = Uri.encodeComponent(kind.search);
    return _handOff(preferred, {
      MapsApp.googleMaps: 'geo:0,0?q=$q',
      MapsApp.waze: 'https://waze.com/ul?q=$q',
    }, webQuery: q);
  }

  @override
  Future<MapsHandoff> showLocation(double lat, double lng, {required MapsApp preferred}) {
    // Five decimals is about a metre: enough for a map pin, no more.
    final latitude = Uri.encodeComponent(lat.toStringAsFixed(5));
    final longitude = Uri.encodeComponent(lng.toStringAsFixed(5));
    return _handOff(preferred, {
      MapsApp.googleMaps: 'geo:$latitude,$longitude?q=$latitude,$longitude',
      MapsApp.waze: 'https://waze.com/ul?ll=$latitude,$longitude',
    }, webQuery: Uri.encodeComponent('$latitude,$longitude'));
  }

  /// Preferred app, then the other app, then the web; [webQuery] is already
  /// encoded.
  Future<MapsHandoff> _handOff(
    MapsApp preferred,
    Map<MapsApp, String> appUris, {
    required String webQuery,
  }) async {
    final web = Uri.parse('https://$_webHost/maps/search/?api=1&query=$webQuery');
    if (!_platform.isAndroid) {
      return await _try(web) ? MapsHandoff.openedFallback : MapsHandoff.failed;
    }
    final order = [preferred, ...MapsApp.values.where((app) => app != preferred)];
    for (final app in order) {
      if (await _try(Uri.parse(appUris[app]!))) {
        return app == preferred ? MapsHandoff.opened : MapsHandoff.openedFallback;
      }
    }
    return await _try(web) ? MapsHandoff.openedFallback : MapsHandoff.failed;
  }

  /// A launch that throws means no app can handle the link.
  Future<bool> _try(Uri uri) async {
    try {
      return await _launch(uri);
    } on Object {
      return false;
    }
  }

  Future<bool> _can(Uri uri) async {
    try {
      return await _canLaunch(uri);
    } on Object {
      return false;
    }
  }
}
