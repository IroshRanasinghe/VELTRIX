import 'package:equatable/equatable.dart';

/// Battery of the device running the launcher (phone, tablet, laptop).
final class DeviceBattery extends Equatable {
  const DeviceBattery({required this.levelPercent, required this.charging});

  final int levelPercent;
  final bool charging;

  @override
  List<Object?> get props => [levelPercent, charging];
}

/// Health bands for a 12 V lead-acid / AGM vehicle battery.
enum VoltageHealth {
  /// Above 13.2 V: the alternator is charging (engine running).
  charging,

  /// 12.4 – 13.2 V at rest.
  good,

  /// 12.0 – 12.4 V: partially discharged.
  low,

  /// Below 12.0 V: may not start the engine.
  critical;

  static VoltageHealth of(double volts) {
    if (volts > 13.2) return charging;
    if (volts >= 12.4) return good;
    if (volts >= 12.0) return low;
    return critical;
  }
}
