import '../../../shared/models/maps_app.dart';
import 'nearby_kind.dart';

/// How a hand-off ended.
enum MapsHandoff {
  /// The preferred maps app opened.
  opened,

  /// The preferred app couldn't open, so the other app or the web did.
  openedFallback,

  /// Nothing could open the request.
  failed,
}

/// Opens a maps app with a destination or search already filled in. Callers
/// send an address only when the driver taps it.
abstract interface class MapsLauncher {
  /// The maps apps this device can open. Empty where none are installed
  /// (desktop, iOS) or when the platform can't be asked.
  Future<Set<MapsApp>> installed();

  /// Starts navigation to a free-text [address] (line breaks become commas).
  /// A blank address is never sent: it returns [MapsHandoff.failed].
  Future<MapsHandoff> navigateTo(String address, {required MapsApp preferred});

  /// Searches for [kind] near the car's current position.
  Future<MapsHandoff> searchNearby(NearbyKind kind, {required MapsApp preferred});

  /// Shows a coordinate on the map.
  Future<MapsHandoff> showLocation(double lat, double lng, {required MapsApp preferred});
}
