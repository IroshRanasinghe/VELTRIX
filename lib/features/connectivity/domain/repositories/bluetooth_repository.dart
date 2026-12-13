/// The device's Bluetooth adapter.
abstract interface class BluetoothRepository {
  /// `true` while the adapter is on, `false` while it is off, `null` when
  /// the device has no adapter or the platform doesn't say.
  Stream<bool?> adapterEnabled();

  /// Opens the system Bluetooth settings. `false` if it could not.
  Future<bool> openSettings();
}
