import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../app/lifecycle/app_lifecycle_observer.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../dashboard/domain/entities/location_fix.dart';
import '../../../dashboard/domain/entities/power_status.dart';
import '../../../dashboard/domain/repositories/location_repository.dart';
import '../../../dashboard/domain/repositories/power_repository.dart';
import '../../../dashboard/presentation/formatting/dashboard_format.dart';
import '../../domain/entities/satellite_signal.dart';
import '../../domain/entities/source_status.dart';
import '../../domain/repositories/bluetooth_repository.dart';
import '../../domain/repositories/gnss_repository.dart';
import '../../domain/repositories/network_repository.dart';

final class DeviceStatusState extends Equatable {
  const DeviceStatusState({
    required this.sources,
    this.satellitesUsed,
    this.lastFixAt,
    this.locationAvailability,
    this.network,
  });

  /// One entry per [StatusSource], in its order.
  final List<SourceStatus> sources;

  /// Satellites in the current fix; `null` without GNSS data.
  final int? satellitesUsed;

  /// When the last position arrived (the UI shows its age).
  final DateTime? lastFixAt;

  /// `null` until the first check.
  final LocationAvailability? locationAvailability;

  /// The current link (the status bar picks its icon from it); `null`
  /// until the first check.
  final NetworkKind? network;

  /// How many sources are [SourceState.live].
  int get availableCount => sources.where((s) => s.isLive).length;

  SourceStatus of(StatusSource source) => sources.firstWhere((s) => s.source == source);

  @override
  List<Object?> get props => [sources, satellitesUsed, lastFixAt, locationAvailability, network];
}

/// Every device source at a glance (spec §7, mockup 11). App-wide: the
/// Status screen and the status bar read the same instance.
@lazySingleton
class DeviceStatusCubit extends Cubit<DeviceStatusState> {
  DeviceStatusCubit(
    this._location,
    this._power,
    this._network,
    this._bluetooth,
    this._gnss,
    this._capabilities,
    this._lifecycle,
    this._logger, {
    @ignoreParam DateTime Function() now = DateTime.now,
    @ignoreParam this.staleAfter = const Duration(seconds: 10),
    @ignoreParam this.recheckInterval = const Duration(seconds: 10),
  }) : _now = now,
       super(
         DeviceStatusState(sources: _derive(const _Inputs(), _capabilities, now(), staleAfter)),
       );

  final LocationRepository _location;
  final PowerRepository _power;
  final NetworkRepository _network;
  final BluetoothRepository _bluetooth;
  final GnssRepository _gnss;
  final PlatformCapabilities _capabilities;
  final AppLifecycleObserver _lifecycle;
  final AppLogger _logger;
  final DateTime Function() _now;

  /// A fix older than this no longer counts as live.
  final Duration staleAfter;

  /// How often location availability is re-checked (and lost streams
  /// re-opened) while the app runs. Returning to the app re-checks at once.
  final Duration recheckInterval;

  _Inputs _inputs = const _Inputs();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  StreamSubscription<LocationFix>? _fixes;
  StreamSubscription<List<SatelliteSignal>>? _satellites;
  Timer? _ticker;
  Timer? _recheck;
  bool _started = false;
  bool _checking = false;

  /// Set when GNSS refused for want of the location permission: satellites
  /// aren't asked for again until availability changes or the app resumes.
  bool _gnssBlocked = false;

  bool get canOpenConnectivitySettings => _capabilities.canOpenConnectivitySettings;

  /// Subscribes to every source. Re-derives every second (no platform
  /// calls) so a fix that stops arriving turns stale; re-checks location
  /// every [recheckInterval] and whenever the app resumes, so a permission
  /// granted in system settings is picked up.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    _subscriptions
      ..add(
        _power.deviceBattery().listen(
          (b) => _update(_inputs.copyWith(battery: () => b, batteryKnown: true)),
          onError: (Object e, StackTrace s) => _logger.warning('Status: battery failed', e, s),
        ),
      )
      ..add(
        _power.vehicleVoltage().listen(
          (v) => _update(_inputs.copyWith(voltage: () => v)),
          onError: (Object e, StackTrace s) => _logger.warning('Status: voltage failed', e, s),
        ),
      )
      ..add(
        _network.watch().listen(
          (k) => _update(_inputs.copyWith(network: () => k)),
          onError: (Object e, StackTrace s) => _logger.warning('Status: network failed', e, s),
        ),
      )
      ..add(
        _bluetooth.adapterEnabled().listen(
          (on) => _update(_inputs.copyWith(bluetooth: () => on, bluetoothKnown: true)),
          onError: (Object e, StackTrace s) {
            _logger.warning('Status: Bluetooth failed', e, s);
            _update(_inputs.copyWith(bluetooth: () => null, bluetoothKnown: true));
          },
        ),
      );
    _lifecycle.state.addListener(_onLifecycle);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _update(_inputs));
    _recheck = Timer.periodic(recheckInterval, (_) => unawaited(_listenLocation()));
    await _listenLocation();
  }

  Future<bool> openLocationSettings() =>
      _location.openSettings(_inputs.availability ?? LocationAvailability.available);

  Future<bool> openBluetoothSettings() => _bluetooth.openSettings();

  Future<bool> openWifiSettings() => _network.openSettings();

  void _onLifecycle() {
    if (_lifecycle.state.value != AppLifecycleState.resumed) return;
    _gnssBlocked = false;
    unawaited(_listenLocation());
  }

  bool get _wantsSatellites => _gnss.isSupported && !_gnssBlocked;

  Future<void> _listenLocation() async {
    if (_checking || isClosed) return;
    if (_fixes != null && (_satellites != null || !_wantsSatellites)) return;
    _checking = true;
    LocationAvailability availability;
    try {
      availability = await _location.availability();
    } on Object catch (e, s) {
      _logger.warning('Status: location availability check failed', e, s);
      return;
    } finally {
      _checking = false;
    }
    if (isClosed) return;
    if (availability != _inputs.availability) _gnssBlocked = false;
    if (availability != LocationAvailability.available) {
      await _dropLocation();
      _update(_inputs.copyWith(availability: () => availability));
      return;
    }
    _fixes ??= _location.watch().listen(
      (fix) => _update(_inputs.copyWith(fix: () => fix)),
      onError: (Object e, StackTrace s) {
        _logger.warning('Status: location stream failed', e, s);
        _dropFixes();
      },
      onDone: _dropFixes,
    );
    if (_wantsSatellites) {
      _satellites ??= _gnss.watch().listen(
        (list) => _update(_inputs.copyWith(satellites: () => list)),
        onError: (Object e, StackTrace s) {
          if (e is GnssPermissionMissing) {
            _gnssBlocked = true;
          } else {
            _logger.warning('Status: GNSS stream failed', e, s);
          }
          _dropSatellites();
        },
        onDone: _dropSatellites,
      );
    }
    _update(_inputs.copyWith(availability: () => availability));
  }

  void _dropFixes() {
    unawaited(_fixes?.cancel());
    _fixes = null;
  }

  void _dropSatellites() {
    unawaited(_satellites?.cancel());
    _satellites = null;
    _update(_inputs.copyWith(satellites: () => null));
  }

  Future<void> _dropLocation() async {
    final fixes = _fixes;
    final satellites = _satellites;
    _fixes = null;
    _satellites = null;
    await fixes?.cancel();
    await satellites?.cancel();
    _inputs = _inputs.copyWith(satellites: () => null);
  }

  void _update(_Inputs inputs) {
    _inputs = inputs;
    if (isClosed) return;
    final satellites = inputs.satellites;
    emit(
      DeviceStatusState(
        sources: _derive(inputs, _capabilities, _now(), staleAfter),
        satellitesUsed: satellites?.where((s) => s.usedInFix).length,
        lastFixAt: inputs.fix?.timestamp,
        locationAvailability: inputs.availability,
        network: inputs.network,
      ),
    );
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    _recheck?.cancel();
    _lifecycle.state.removeListener(_onLifecycle);
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _fixes?.cancel();
    await _satellites?.cancel();
    return super.close();
  }

  // region Deriving each source (spec §7: never an invented value)

  static List<SourceStatus> _derive(
    _Inputs inputs,
    PlatformCapabilities capabilities,
    DateTime now,
    Duration staleAfter,
  ) {
    final fix = inputs.fix;
    final fresh = fix != null && now.difference(fix.timestamp) <= staleAfter;
    return [
      _gps(inputs, fresh),
      _compass(inputs, fresh),
      _bluetoothStatus(inputs, capabilities),
      _networkStatus(inputs.network),
      const SourceStatus(
        source: StatusSource.obd,
        state: SourceState.notSetUp,
        headline: 'No adapter',
        detail: 'Pair a Bluetooth ELM327 adapter to see car data.',
      ),
      _powerStatus(inputs),
    ];
  }

  static const notAvailable = 'Not available on this device';

  /// The shared non-live states of GPS and compass, from availability.
  static SourceStatus? _locationBlocked(StatusSource source, LocationAvailability? availability) =>
      switch (availability) {
        LocationAvailability.unsupported => SourceStatus(
          source: source,
          state: SourceState.unavailable,
          headline: '—',
          reason: notAvailable,
        ),
        LocationAvailability.denied || LocationAvailability.deniedForever => SourceStatus(
          source: source,
          state: SourceState.denied,
          headline: 'Location denied',
          reason: 'Allow location for speed, heading and weather.',
        ),
        LocationAvailability.serviceDisabled => SourceStatus(
          source: source,
          state: SourceState.offline,
          headline: 'Location off',
          reason: 'Turn on location for speed, heading and weather.',
        ),
        _ => null,
      };

  static SourceStatus _gps(_Inputs inputs, bool fresh) {
    if (_locationBlocked(StatusSource.gps, inputs.availability) case final blocked?) {
      return blocked;
    }
    final fix = inputs.fix;
    final satellites = inputs.satellites;
    final used = satellites?.where((s) => s.usedInFix).length;
    if (fix == null || !fresh) {
      return SourceStatus(
        source: StatusSource.gps,
        state: SourceState.degraded,
        headline: fix == null ? 'Searching' : 'No fix',
        detail: satellites == null
            ? 'A clear view of the sky helps.'
            : '${satellites.length} satellites heard',
      );
    }
    final accuracy = fix.accuracyMeters;
    final accuracyText = accuracy == null ? null : '± ${accuracy.round()} m';
    // A fresh fix with no satellites in it (GNSS stopped, or a network
    // fix) shows its accuracy, never "0 satellites".
    if (used != null && used > 0) {
      return SourceStatus(
        source: StatusSource.gps,
        state: SourceState.live,
        headline: '$used',
        unit: ['satellites', ?accuracyText].join(' · '),
        numeric: true,
      );
    }
    return SourceStatus(
      source: StatusSource.gps,
      state: SourceState.live,
      headline: accuracyText ?? 'Fix',
      unit: accuracyText == null ? null : 'accuracy',
      numeric: true,
    );
  }

  static SourceStatus _compass(_Inputs inputs, bool fresh) {
    if (_locationBlocked(StatusSource.compass, inputs.availability) case final blocked?) {
      return SourceStatus(
        source: StatusSource.compass,
        state: blocked.state,
        headline: '—',
        reason: blocked.state == SourceState.unavailable ? notAvailable : 'Needs location.',
      );
    }
    final heading = fresh ? inputs.fix?.headingDegrees : null;
    if (heading == null) {
      return const SourceStatus(
        source: StatusSource.compass,
        state: SourceState.degraded,
        headline: '—',
        numeric: true,
        detail: 'Drive to show heading',
      );
    }
    return SourceStatus(
      source: StatusSource.compass,
      state: SourceState.live,
      headline: DashboardFormat.cardinal(heading),
      unit: '${(heading % 360).round()}°',
      numeric: true,
      detail: 'From GPS course while moving',
    );
  }

  static SourceStatus _bluetoothStatus(_Inputs inputs, PlatformCapabilities capabilities) {
    if (!capabilities.canReadBluetoothState ||
        (inputs.bluetoothKnown && inputs.bluetooth == null)) {
      return const SourceStatus(
        source: StatusSource.bluetooth,
        state: SourceState.unavailable,
        headline: 'Not available',
        reason: notAvailable,
      );
    }
    return switch (inputs.bluetooth) {
      true => const SourceStatus(
        source: StatusSource.bluetooth,
        state: SourceState.live,
        headline: 'Bluetooth on',
        detail: 'Ready for your phone and audio.',
      ),
      false => const SourceStatus(
        source: StatusSource.bluetooth,
        state: SourceState.offline,
        headline: 'Bluetooth off',
        reason: 'Turn it on to connect your phone.',
      ),
      null => const SourceStatus(
        source: StatusSource.bluetooth,
        state: SourceState.degraded,
        headline: 'Checking…',
      ),
    };
  }

  static SourceStatus _networkStatus(NetworkKind? kind) => switch (kind) {
    NetworkKind.wifi => const SourceStatus(
      source: StatusSource.network,
      state: SourceState.live,
      headline: 'Connected',
      detail: 'Over Wi-Fi or a wired network.',
    ),
    NetworkKind.mobile => const SourceStatus(
      source: StatusSource.network,
      state: SourceState.live,
      headline: 'Connected',
      detail: 'Over mobile data.',
    ),
    NetworkKind.none => const SourceStatus(
      source: StatusSource.network,
      state: SourceState.offline,
      headline: 'No internet',
      reason: 'Weather and radio are paused.',
      detail: "Turn on your phone's hotspot.",
    ),
    null => const SourceStatus(
      source: StatusSource.network,
      state: SourceState.degraded,
      headline: 'Checking…',
    ),
  };

  static SourceStatus _powerStatus(_Inputs inputs) {
    final volts = inputs.voltage;
    if (volts != null) {
      return SourceStatus(
        source: StatusSource.power,
        state: SourceState.live,
        headline: '${volts.toStringAsFixed(1)} V',
        numeric: true,
        detail: 'Car battery',
      );
    }
    final battery = inputs.battery;
    if (battery != null) {
      return SourceStatus(
        source: StatusSource.power,
        state: SourceState.live,
        headline: '${battery.levelPercent}%',
        numeric: true,
        detail: battery.charging ? 'Device battery · charging' : 'Device battery · on battery',
      );
    }
    if (inputs.batteryKnown) {
      return const SourceStatus(
        source: StatusSource.power,
        state: SourceState.unavailable,
        headline: 'No battery data',
        reason: notAvailable,
      );
    }
    return const SourceStatus(
      source: StatusSource.power,
      state: SourceState.degraded,
      headline: 'Checking…',
    );
  }

  // endregion
}

/// Everything the sources are derived from.
final class _Inputs {
  const _Inputs({
    this.availability,
    this.fix,
    this.satellites,
    this.bluetooth,
    this.bluetoothKnown = false,
    this.network,
    this.battery,
    this.batteryKnown = false,
    this.voltage,
  });

  final LocationAvailability? availability;
  final LocationFix? fix;
  final List<SatelliteSignal>? satellites;
  final bool? bluetooth;
  final bool bluetoothKnown;
  final NetworkKind? network;
  final DeviceBattery? battery;
  final bool batteryKnown;
  final double? voltage;

  _Inputs copyWith({
    LocationAvailability? Function()? availability,
    LocationFix? Function()? fix,
    List<SatelliteSignal>? Function()? satellites,
    bool? Function()? bluetooth,
    bool? bluetoothKnown,
    NetworkKind? Function()? network,
    DeviceBattery? Function()? battery,
    bool? batteryKnown,
    double? Function()? voltage,
  }) => _Inputs(
    availability: availability == null ? this.availability : availability(),
    fix: fix == null ? this.fix : fix(),
    satellites: satellites == null ? this.satellites : satellites(),
    bluetooth: bluetooth == null ? this.bluetooth : bluetooth(),
    bluetoothKnown: bluetoothKnown ?? this.bluetoothKnown,
    network: network == null ? this.network : network(),
    battery: battery == null ? this.battery : battery(),
    batteryKnown: batteryKnown ?? this.batteryKnown,
    voltage: voltage == null ? this.voltage : voltage(),
  );
}
