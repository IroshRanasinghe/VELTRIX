import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/power_status.dart';
import '../../domain/repositories/power_repository.dart';

/// Device battery from `battery_plus`. Vehicle voltage needs a vehicle data
/// link, which the `vehicle` module (OBD2) will provide: until then it
/// reports `null` and the dashboard shows the device battery instead.
@LazySingleton(as: PowerRepository)
class DevicePowerRepository implements PowerRepository {
  DevicePowerRepository() : _battery = Battery();

  final Battery _battery;

  static const pollInterval = Duration(minutes: 1);

  @override
  Stream<DeviceBattery?> deviceBattery() {
    late final StreamController<DeviceBattery?> controller;
    StreamSubscription<BatteryState>? stateSubscription;
    Timer? poll;
    var charging = false;

    Future<void> read() async {
      try {
        final level = await _battery.batteryLevel;
        if (controller.isClosed) return;
        // Platforms without a battery report -1 or throw.
        if (level < 0 || level > 100) {
          controller.add(null);
          poll?.cancel();
          return;
        }
        controller.add(DeviceBattery(levelPercent: level, charging: charging));
      } on Object {
        if (controller.isClosed) return;
        controller.add(null);
        poll?.cancel();
        await stateSubscription?.cancel();
      }
    }

    controller = StreamController<DeviceBattery?>(
      onListen: () {
        unawaited(read());
        poll = Timer.periodic(pollInterval, (_) => read());
        try {
          stateSubscription = _battery.onBatteryStateChanged.listen(
            (state) {
              charging = state == BatteryState.charging || state == BatteryState.full;
              unawaited(read());
            },
            onError: (Object _) {}, // level polling still works
          );
        } on Object {
          // No charge-state stream on this platform; polling covers it.
        }
      },
      onCancel: () async {
        poll?.cancel();
        await stateSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  // Replaced by the vehicle bus voltage once the vehicle module ships.
  @override
  Stream<double?> vehicleVoltage() => Stream.value(null);
}
