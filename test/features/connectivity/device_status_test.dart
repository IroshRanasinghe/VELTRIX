import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/connectivity/domain/entities/source_status.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';
import 'package:veltrix/features/connectivity/presentation/bloc/device_status_cubit.dart';
import 'package:veltrix/features/connectivity/presentation/formatting/status_format.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/entities/power_status.dart';

import '../../helpers/connectivity_fakes.dart';
import '../../helpers/dashboard_fakes.dart';

const _android = PlatformCapabilities(platform: TargetPlatform.android);
const _macOS = PlatformCapabilities(platform: TargetPlatform.macOS);

final _now = DateTime.utc(2026, 12, 12, 10);

class _Harness {
  _Harness({
    LocationAvailability location = LocationAvailability.available,
    NetworkKind network = NetworkKind.wifi,
    bool? bluetooth = true,
    DeviceBattery? battery = const DeviceBattery(levelPercent: 82, charging: false),
    double? voltage,
    PlatformCapabilities platform = _android,
  }) : locationRepository = FakeLocationRepository(current: location),
       networkRepository = FakeNetworkRepository(network),
       bluetoothRepository = FakeBluetoothRepository(bluetooth),
       gnssRepository = FakeGnssRepository(isSupported: platform.canReadGnssStatus),
       powerRepository = FakePowerRepository(device: battery, voltage: voltage) {
    cubit = DeviceStatusCubit(
      locationRepository,
      powerRepository,
      networkRepository,
      bluetoothRepository,
      gnssRepository,
      platform,
      now: () => now,
    );
  }

  final FakeLocationRepository locationRepository;
  final FakeNetworkRepository networkRepository;
  final FakeBluetoothRepository bluetoothRepository;
  final FakeGnssRepository gnssRepository;
  final FakePowerRepository powerRepository;
  late final DeviceStatusCubit cubit;
  DateTime now = _now;

  Future<DeviceStatusState> start() async {
    await cubit.start();
    await pumpEventQueue();
    return cubit.state;
  }

  Future<void> fix({double? speedMps, double? heading, double accuracy = 3, DateTime? at}) async {
    locationRepository.emit(
      fixAt(at ?? now, speedMps: speedMps, heading: heading, accuracy: accuracy),
    );
    await pumpEventQueue();
  }
}

void main() {
  late _Harness h;

  tearDown(() => h.cubit.close());

  test('obd is not set up', () async {
    h = _Harness();
    final obd = (await h.start()).of(StatusSource.obd);
    expect(obd.state, SourceState.notSetUp);
    expect(obd.headline, 'No adapter');
    expect(StatusFormat.pill(obd.state), 'NOT SET UP');
  });

  test('no network shows offline with reason', () async {
    h = _Harness(network: NetworkKind.none);
    final network = (await h.start()).of(StatusSource.network);
    expect(network.state, SourceState.offline);
    expect(network.headline, 'No internet');
    expect(network.reason, 'Weather and radio are paused.');

    h.networkRepository.emit(NetworkKind.mobile);
    await pumpEventQueue();
    expect(h.cubit.state.of(StatusSource.network).state, SourceState.live);
  });

  test('location denied shows denied', () async {
    h = _Harness(location: LocationAvailability.deniedForever);
    final state = await h.start();
    expect(state.of(StatusSource.gps).state, SourceState.denied);
    expect(state.of(StatusSource.gps).headline, 'Location denied');
    expect(state.of(StatusSource.compass).state, SourceState.denied);
    expect(state.of(StatusSource.compass).headline, '—');

    await h.cubit.openLocationSettings();
    expect(h.locationRepository.openedSettingsFor, [LocationAvailability.deniedForever]);
  });

  test('available count counts live sources only', () async {
    // Mockup 11's mix: GPS, compass, Bluetooth and power live; network
    // offline; OBD not set up → 4 of 6.
    h = _Harness(network: NetworkKind.none);
    await h.start();
    h.gnssRepository.emit(sampleSatellites());
    await h.fix(speedMps: 12, heading: 42);

    final state = h.cubit.state;
    expect(state.sources.map((s) => s.source), StatusSource.values);
    expect(state.availableCount, 4);
    expect(
      StatusFormat.available(state.availableCount, state.sources.length),
      '4 of 6 sources available',
    );

    // A parked car has no heading: compass drops out of the count.
    await h.fix(speedMps: 0);
    expect(h.cubit.state.of(StatusSource.compass).state, SourceState.degraded);
    expect(h.cubit.state.availableCount, 3);
  });

  test('bluetooth unavailable on desktop', () async {
    h = _Harness(platform: _macOS);
    final state = await h.start();
    final bluetooth = state.of(StatusSource.bluetooth);
    expect(bluetooth.state, SourceState.unavailable);
    expect(bluetooth.reason, 'Not available on this device');
    expect(h.cubit.canOpenConnectivitySettings, isFalse);
    expect(h.gnssRepository.listens, 0, reason: 'no GNSS on desktop');
  });

  test('bluetooth with no adapter is unavailable, off is offline', () async {
    h = _Harness(bluetooth: null);
    expect((await h.start()).of(StatusSource.bluetooth).state, SourceState.unavailable);
    h.bluetoothRepository.emit(false);
    await pumpEventQueue();
    expect(h.cubit.state.of(StatusSource.bluetooth).state, SourceState.offline);
    h.bluetoothRepository.emit(true);
    await pumpEventQueue();
    expect(h.cubit.state.of(StatusSource.bluetooth).headline, 'Bluetooth on');
  });

  test('gps shows satellites used and accuracy from real data', () async {
    h = _Harness();
    expect((await h.start()).of(StatusSource.gps).state, SourceState.degraded);

    h.gnssRepository.emit(sampleSatellites());
    await h.fix(accuracy: 3);
    final gps = h.cubit.state.of(StatusSource.gps);
    expect(gps.state, SourceState.live);
    expect(gps.headline, '15');
    expect(gps.unit, 'satellites · ± 3 m');
    expect(h.cubit.state.satellitesUsed, 15);
    expect(h.cubit.state.lastFixAt, _now);
  });

  test('compass shows a real GPS course only', () async {
    h = _Harness();
    await h.start();
    expect(h.cubit.state.of(StatusSource.compass).headline, '—');

    await h.fix(speedMps: 15, heading: 42);
    final compass = h.cubit.state.of(StatusSource.compass);
    expect(compass.state, SourceState.live);
    expect(compass.headline, 'NE');
    expect(compass.unit, '42°');
  });

  test('a fix that stops arriving turns stale', () async {
    h = _Harness();
    await h.start();
    await h.fix();
    expect(h.cubit.state.of(StatusSource.gps).state, SourceState.live);

    h.now = _now.add(const Duration(seconds: 11));
    await h.fix(at: _now); // the same old fix: no new data
    expect(h.cubit.state.of(StatusSource.gps).state, SourceState.degraded);
    expect(h.cubit.state.of(StatusSource.gps).headline, 'No fix');
  });

  test('power: car voltage first, then device battery, else unavailable', () async {
    h = _Harness(voltage: 12.6);
    expect((await h.start()).of(StatusSource.power).headline, '12.6 V');
    await h.cubit.close();

    h = _Harness();
    final device = (await h.start()).of(StatusSource.power);
    expect(device.headline, '82%');
    expect(device.detail, 'Device battery · on battery');
    await h.cubit.close();

    h = _Harness(battery: null);
    final none = (await h.start()).of(StatusSource.power);
    expect(none.state, SourceState.unavailable);
  });

  test('location unsupported shows unavailable', () async {
    h = _Harness(location: LocationAvailability.unsupported);
    final gps = (await h.start()).of(StatusSource.gps);
    expect(gps.state, SourceState.unavailable);
    expect(gps.reason, 'Not available on this device');
  });

  test('status format', () {
    expect(StatusFormat.fixAge(const Duration(seconds: 1)), '1 s ago');
    expect(StatusFormat.fixAge(const Duration(minutes: 3)), '3 min ago');
    expect(StatusFormat.lastFix(const Duration(seconds: 1)), 'now');
    expect(StatusFormat.lastFix(const Duration(seconds: 12)), '12 s');
    expect(StatusFormat.satelliteLabel('beidou', 10), 'C10');
    expect(StatusFormat.satelliteLabel('qzss', 195), 'J195');
    expect(StatusFormat.satelliteLabel('weird', 3), '?3');
    expect(StatusFormat.pill(SourceState.unavailable), 'NOT AVAILABLE');
  });
}
