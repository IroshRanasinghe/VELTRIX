/// The kind of network link the device has. It says nothing about whether
/// the internet is reachable through it.
enum NetworkKind { wifi, mobile, none }

/// The device's network link.
abstract interface class NetworkRepository {
  /// The current link, then every change.
  Stream<NetworkKind> watch();

  /// Opens the system Wi-Fi settings. `false` if it could not.
  Future<bool> openSettings();
}
