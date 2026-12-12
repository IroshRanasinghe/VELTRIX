import '../entities/power_status.dart';

abstract interface class PowerRepository {
  /// Device battery, polled and on charge-state changes. Emits `null` once
  /// when the device has no readable battery (most desktops, web).
  Stream<DeviceBattery?> deviceBattery();

  /// Vehicle battery voltage in volts, or `null` while no vehicle data link
  /// (OBD2 adapter / vehicle bus) is connected.
  Stream<double?> vehicleVoltage();
}
