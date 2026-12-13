import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:veltrix/app/lifecycle/app_lifecycle_observer.dart';

import 'package:veltrix/features/connectivity/domain/entities/satellite_signal.dart';
import 'package:veltrix/features/connectivity/domain/repositories/bluetooth_repository.dart';
import 'package:veltrix/features/connectivity/domain/repositories/gnss_repository.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';

/// Emits [kind] to every listener; push changes with [emit].
class FakeNetworkRepository implements NetworkRepository {
  FakeNetworkRepository([this.kind = NetworkKind.wifi]);

  NetworkKind kind;
  int openedSettings = 0;
  bool opens = true;
  final StreamController<NetworkKind> _changes = StreamController.broadcast();

  void emit(NetworkKind value) {
    kind = value;
    _changes.add(value);
  }

  @override
  Stream<NetworkKind> watch() async* {
    yield kind;
    yield* _changes.stream;
  }

  @override
  Future<bool> openSettings() async {
    openedSettings++;
    return opens;
  }
}

/// `null` [enabled] is "no adapter".
class FakeBluetoothRepository implements BluetoothRepository {
  FakeBluetoothRepository([this.enabled = true]);

  bool? enabled;
  int openedSettings = 0;
  final StreamController<bool?> _changes = StreamController.broadcast();

  void emit(bool? value) {
    enabled = value;
    _changes.add(value);
  }

  @override
  Stream<bool?> adapterEnabled() async* {
    yield enabled;
    yield* _changes.stream;
  }

  @override
  Future<bool> openSettings() async {
    openedSettings++;
    return true;
  }
}

/// Push satellite lists with [emit].
class FakeGnssRepository implements GnssRepository {
  FakeGnssRepository({this.isSupported = true, this.initial, this.permissionMissing = false});

  @override
  final bool isSupported;

  /// Sent to each new listener first, when set.
  List<SatelliteSignal>? initial;
  int listens = 0;

  /// Only approximate location is allowed: each listen gets
  /// [GnssPermissionMissing] and ends, as on Android.
  bool permissionMissing;
  final StreamController<List<SatelliteSignal>> _changes = StreamController.broadcast();

  void emit(List<SatelliteSignal> satellites) {
    initial = satellites;
    _changes.add(satellites);
  }

  @override
  Stream<List<SatelliteSignal>> watch() async* {
    listens++;
    if (!isSupported) return;
    if (permissionMissing) throw const GnssPermissionMissing();
    if (initial case final list?) yield list;
    yield* _changes.stream;
  }
}

/// [used] satellites in the fix and [heard] - [used] heard only, with
/// strengths falling from 41 dB-Hz (mockup 12's chart).
List<SatelliteSignal> sampleSatellites({int used = 15, int heard = 27}) => [
  for (var i = 0; i < heard; i++)
    SatelliteSignal(
      svid: i + 1,
      constellation: const ['beidou', 'gps', 'galileo', 'glonass'][i % 4],
      cn0: (i < used ? 41 - i : 32 - (i - used) * 1.4).toDouble(),
      usedInFix: i < used,
    ),
];

/// Lifecycle without a binding: set [state] to simulate a resume.
class FakeAppLifecycleObserver implements AppLifecycleObserver {
  @override
  final ValueNotifier<AppLifecycleState> state = ValueNotifier(AppLifecycleState.resumed);

  void resume() {
    state.value = AppLifecycleState.paused;
    state.value = AppLifecycleState.resumed;
  }

  @override
  void start() {}

  @override
  void dispose() => state.dispose();
}

/// Whether [watch] fails with [GnssPermissionMissing] (precise location
/// missing), like the plugin.
class RefusingGnssRepository implements GnssRepository {
  bool refuses = true;
  int listens = 0;

  @override
  bool get isSupported => true;

  @override
  Stream<List<SatelliteSignal>> watch() async* {
    listens++;
    if (refuses) throw const GnssPermissionMissing();
    yield sampleSatellites();
    // Stays open, like the plugin, until cancelled.
    yield* StreamController<List<SatelliteSignal>>().stream;
  }
}
