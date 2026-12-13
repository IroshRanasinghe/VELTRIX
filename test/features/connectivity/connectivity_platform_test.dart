import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/connectivity/data/datasources/connectivity_platform_channel.dart';
import 'package:veltrix/features/connectivity/data/repositories/connectivity_plus_network_repository.dart';
import 'package:veltrix/features/connectivity/data/repositories/platform_bluetooth_repository.dart';
import 'package:veltrix/features/connectivity/data/repositories/platform_gnss_repository.dart';
import 'package:veltrix/features/connectivity/domain/entities/satellite_signal.dart';
import 'package:veltrix/features/connectivity/domain/repositories/gnss_repository.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';

import '../../helpers/mocks.dart';

const _android = PlatformCapabilities(platform: TargetPlatform.android);
const _ios = PlatformCapabilities(platform: TargetPlatform.iOS);
const _macOS = PlatformCapabilities(platform: TargetPlatform.macOS);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('parsing', () {
    test('gnss payload parses and ignores malformed entries', () {
      final satellites = ConnectivityPlatformChannel.parseSatellites([
        {'svid': 10, 'constellation': 'beidou', 'cn0': 41.2, 'used': true},
        {'svid': 17, 'constellation': 'gps', 'cn0': 37, 'used': false},
        {'svid': 3, 'constellation': 42, 'cn0': 20.0, 'used': 'yes'}, // odd fields
        {'svid': '5', 'constellation': 'gps', 'cn0': 30.0, 'used': true}, // svid not an int
        {'svid': 6, 'constellation': 'gps', 'used': true}, // no signal value
        {'svid': 7, 'constellation': 'gps', 'cn0': 0.0, 'used': false}, // not heard
        'garbage',
        null,
      ]);
      expect(satellites, const [
        SatelliteSignal(svid: 10, constellation: 'beidou', cn0: 41.2, usedInFix: true),
        SatelliteSignal(svid: 17, constellation: 'gps', cn0: 37, usedInFix: false),
        SatelliteSignal(svid: 3, constellation: 'unknown', cn0: 20, usedInFix: false),
      ]);
      expect(ConnectivityPlatformChannel.parseSatellites(null), isEmpty);
      expect(ConnectivityPlatformChannel.parseSatellites({'svid': 1}), isEmpty);
    });

    test('bluetooth adapter state', () {
      expect(ConnectivityPlatformChannel.parseAdapterEnabled(true), isTrue);
      expect(ConnectivityPlatformChannel.parseAdapterEnabled(false), isFalse);
      expect(ConnectivityPlatformChannel.parseAdapterEnabled(null), isNull);
      expect(ConnectivityPlatformChannel.parseAdapterEnabled('on'), isNull);
    });

    test('network kind from connectivity results', () {
      NetworkKind kind(List<ConnectivityResult> r) => ConnectivityPlusNetworkRepository.kindOf(r);
      expect(kind([ConnectivityResult.none]), NetworkKind.none);
      expect(kind([]), NetworkKind.none);
      expect(kind([ConnectivityResult.wifi]), NetworkKind.wifi);
      expect(kind([ConnectivityResult.ethernet]), NetworkKind.wifi);
      expect(kind([ConnectivityResult.mobile, ConnectivityResult.wifi]), NetworkKind.wifi);
      expect(kind([ConnectivityResult.mobile]), NetworkKind.mobile);
      expect(kind([ConnectivityResult.bluetooth]), NetworkKind.mobile);
    });
  });

  group('method contract', () {
    final calls = <MethodCall>[];
    setUp(calls.clear);
    tearDown(() => messenger.setMockMethodCallHandler(ConnectivityPlatformChannel.methods, null));

    test('opens bluetooth and wifi settings by panel name', () async {
      messenger.setMockMethodCallHandler(ConnectivityPlatformChannel.methods, (call) async {
        calls.add(call);
        return true;
      });
      final bluetooth = PlatformBluetoothRepository(
        const ConnectivityPlatformChannel(),
        _android,
        MockAppLogger(),
      );
      final network = ConnectivityPlusNetworkRepository(
        Connectivity(),
        const ConnectivityPlatformChannel(),
        _android,
        MockAppLogger(),
      );
      expect(await bluetooth.openSettings(), isTrue);
      expect(await network.openSettings(), isTrue);
      expect(calls.map((c) => (c.method, (c.arguments as Map)['panel'])), [
        ('openSettings', 'bluetooth'),
        ('openSettings', 'wifi'),
      ]);
    });

    test('a platform error or missing plugin becomes false', () async {
      messenger.setMockMethodCallHandler(ConnectivityPlatformChannel.methods, (call) async {
        throw PlatformException(code: 'no-activity');
      });
      final bluetooth = PlatformBluetoothRepository(
        const ConnectivityPlatformChannel(),
        _android,
        MockAppLogger(),
      );
      expect(await bluetooth.openSettings(), isFalse);

      messenger.setMockMethodCallHandler(ConnectivityPlatformChannel.methods, null);
      expect(await bluetooth.openSettings(), isFalse, reason: 'MissingPluginException');
    });
  });

  group('non-Android', () {
    test('never touches the channels', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(ConnectivityPlatformChannel.methods, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(ConnectivityPlatformChannel.methods, null),
      );

      final gnss = PlatformGnssRepository(const ConnectivityPlatformChannel(), _ios);
      expect(gnss.isSupported, isFalse);
      expect(await gnss.watch().toList(), isEmpty);

      final bluetooth = PlatformBluetoothRepository(
        const ConnectivityPlatformChannel(),
        _macOS,
        MockAppLogger(),
      );
      expect(await bluetooth.adapterEnabled().first, isNull);
      expect(await bluetooth.openSettings(), isFalse);

      final network = ConnectivityPlusNetworkRepository(
        Connectivity(),
        const ConnectivityPlatformChannel(),
        _macOS,
        MockAppLogger(),
      );
      expect(await network.openSettings(), isFalse);
      expect(calls, isEmpty);
    });
  });

  group('event streams', () {
    tearDown(() {
      messenger
        ..setMockStreamHandler(ConnectivityPlatformChannel.gnssEvents, null)
        ..setMockStreamHandler(ConnectivityPlatformChannel.bluetoothEvents, null);
    });

    test('one native gnss listener is shared, late listeners get the latest list', () async {
      var listens = 0;
      var cancels = 0;
      late MockStreamHandlerEventSink sink;
      messenger.setMockStreamHandler(
        ConnectivityPlatformChannel.gnssEvents,
        MockStreamHandler.inline(
          onListen: (_, events) {
            listens++;
            sink = events;
          },
          onCancel: (_) => cancels++,
        ),
      );
      final repository = PlatformGnssRepository(const ConnectivityPlatformChannel(), _android);

      final first = <List<SatelliteSignal>>[];
      final a = repository.watch().listen(first.add);
      await pumpEventQueue();
      sink.success([
        {'svid': 10, 'constellation': 'beidou', 'cn0': 41.0, 'used': true},
      ]);
      await pumpEventQueue();

      final second = <List<SatelliteSignal>>[];
      final b = repository.watch().listen(second.add);
      await pumpEventQueue();
      expect(listens, 1);
      expect(first.single.single.svid, 10);
      expect(second.single.single.svid, 10, reason: 'replayed');

      await a.cancel();
      expect(cancels, 0, reason: 'still one listener');
      await b.cancel();
      await pumpEventQueue();
      expect(cancels, 1);
    });

    test('gnss stream ends when the plugin ends it (no permission)', () async {
      messenger.setMockStreamHandler(
        ConnectivityPlatformChannel.gnssEvents,
        MockStreamHandler.inline(
          onListen: (_, events) {
            events
              ..error(code: 'permission', message: 'Location permission is missing')
              ..endOfStream();
          },
        ),
      );
      final repository = PlatformGnssRepository(const ConnectivityPlatformChannel(), _android);
      final done = Completer<void>();
      final errors = <Object>[];
      repository.watch().listen((_) {}, onError: errors.add, onDone: done.complete);
      await done.future;
      expect(errors.single, isA<GnssPermissionMissing>(), reason: 'no platform type leaks');
    });

    test('bluetooth events map to the adapter state', () async {
      late MockStreamHandlerEventSink sink;
      messenger.setMockStreamHandler(
        ConnectivityPlatformChannel.bluetoothEvents,
        MockStreamHandler.inline(onListen: (_, events) => sink = events),
      );
      final repository = PlatformBluetoothRepository(
        const ConnectivityPlatformChannel(),
        _android,
        MockAppLogger(),
      );
      final values = <bool?>[];
      final sub = repository.adapterEnabled().listen(values.add);
      await pumpEventQueue();
      sink
        ..success(true)
        ..success(false)
        ..success(null);
      await pumpEventQueue();
      expect(values, [true, false, null]);
      await sub.cancel();
    });
  });
}
