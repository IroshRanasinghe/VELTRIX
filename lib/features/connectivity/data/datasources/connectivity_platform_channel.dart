import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/satellite_signal.dart';

/// Talks to the Android plugins in `android/.../connectivity/`:
/// `GnssStatusPlugin.kt`, `BluetoothStatePlugin.kt` and
/// `ConnectivitySettingsPlugin.kt`. Channel names and payload keys must
/// match them.
///
/// Only call this where the matching `PlatformCapabilities` flag is true.
@lazySingleton
class ConnectivityPlatformChannel {
  const ConnectivityPlatformChannel();

  static const gnssEvents = EventChannel('com.iroshana.veltrix/gnss');
  static const bluetoothEvents = EventChannel('com.iroshana.veltrix/bluetooth');
  static const methods = MethodChannel('com.iroshana.veltrix/connectivity');

  /// Raw satellite lists; parse with [parseSatellites]. Each call opens the
  /// native stream, so share it (see `SharedLatestStream`).
  Stream<Object?> gnss() => gnssEvents.receiveBroadcastStream();

  /// Raw adapter states; parse with [parseAdapterEnabled].
  Stream<Object?> bluetooth() => bluetoothEvents.receiveBroadcastStream();

  /// Opens a system settings screen: `bluetooth` or `wifi`.
  Future<bool> openSettings(String panel) async {
    try {
      return await methods.invokeMethod<bool>('openSettings', {'panel': panel}) ?? false;
    } on PlatformException catch (e) {
      throw AppException(UnexpectedFailure(e.message ?? e.code), cause: e);
    } on MissingPluginException catch (e) {
      throw AppException(const UnexpectedFailure('Connectivity integration unavailable'), cause: e);
    }
  }

  // region Parsing (static and pure, so it is unit-tested without a device)

  /// Parses a GNSS event: `[{svid, constellation, cn0, used}]`. Drops
  /// malformed entries and satellites with no signal (cn0 ≤ 0: listed from
  /// the almanac, not heard).
  static List<SatelliteSignal> parseSatellites(Object? event) {
    if (event is! List) return const [];
    return [
      for (final raw in event)
        if (raw is Map)
          if ((raw['svid'], raw['cn0']) case (final int svid, final num cn0) when cn0 > 0)
            SatelliteSignal(
              svid: svid,
              constellation: raw['constellation'] is String
                  ? raw['constellation'] as String
                  : 'unknown',
              cn0: cn0.toDouble(),
              usedInFix: raw['used'] == true,
            ),
    ];
  }

  /// `true`/`false` for the adapter being on or off; anything else (the
  /// plugin sends `null` with no adapter) is unavailable.
  static bool? parseAdapterEnabled(Object? event) => event is bool ? event : null;

  // endregion
}
