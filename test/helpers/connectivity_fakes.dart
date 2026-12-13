import 'dart:async';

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
  FakeGnssRepository({this.isSupported = true, this.initial});

  @override
  final bool isSupported;

  /// Sent to each new listener first, when set.
  List<SatelliteSignal>? initial;
  int listens = 0;
  final StreamController<List<SatelliteSignal>> _changes = StreamController.broadcast();

  void emit(List<SatelliteSignal> satellites) {
    initial = satellites;
    _changes.add(satellites);
  }

  @override
  Stream<List<SatelliteSignal>> watch() async* {
    listens++;
    if (!isSupported) return;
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
