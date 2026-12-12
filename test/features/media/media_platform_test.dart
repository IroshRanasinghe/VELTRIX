import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/core/utils/shared_latest_stream.dart';
import 'package:veltrix/features/media/data/datasources/media_platform_channel.dart';
import 'package:veltrix/features/media/data/repositories/platform_audio_repository.dart';
import 'package:veltrix/features/media/data/repositories/platform_media_apps_repository.dart';
import 'package:veltrix/features/media/data/repositories/platform_media_session_repository.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/media/domain/entities/recent_track.dart';
import 'package:veltrix/features/media/domain/media_catalog.dart';
import 'package:veltrix/features/media/domain/repositories/media_session_repository.dart';

import '../../helpers/mocks.dart';

const android = PlatformCapabilities(platform: TargetPlatform.android);
const ios = PlatformCapabilities(platform: TargetPlatform.iOS);

Map<String, Object?> rawSession({
  String id = 'com.spotify.music#1',
  String package = MediaCatalog.spotify,
  String status = 'playing',
  String? title = 'Song',
  Object? positionMs = 30000,
  Object? durationMs = 240000,
  List<Object?> actions = const ['play', 'pause', 'next', 'seek', 'bogus'],
}) => {
  'id': id,
  'package': package,
  'appName': 'Spotify',
  'status': status,
  'positionMs': positionMs,
  'speed': 1.0,
  'durationMs': durationMs,
  'title': title,
  'artist': '  Artist  ',
  'album': '',
  'mediaId': 'spotify:track:1',
  'artworkId': 'abc-123',
  'artworkUrl': null,
  'actions': actions,
  'error': null,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final received = DateTime(2026, 12, 12, 10);

  group('parsing', () {
    test('denied access', () {
      final snapshot = MediaPlatformChannel.parseSnapshot({
        'access': 'denied',
        'sessions': <Object?>[],
      }, received);
      expect(snapshot.access, MediaAccess.needsPermission);
      expect(snapshot.sessions, isEmpty);
    });

    test('sessions with metadata, state, position and controls', () {
      final snapshot = MediaPlatformChannel.parseSnapshot({
        'access': 'granted',
        'sessions': [rawSession()],
      }, received);
      final session = snapshot.sessions.single;
      expect(session.id, 'com.spotify.music#1');
      expect(session.status, MediaPlaybackStatus.playing);
      expect(session.title, 'Song');
      expect(session.artist, 'Artist', reason: 'trimmed');
      expect(session.album, isNull, reason: 'blank is absent');
      expect(session.duration, const Duration(minutes: 4));
      expect(session.position?.position, const Duration(seconds: 30));
      expect(session.position?.capturedAt, received);
      expect(session.position?.advancing, isTrue);
      expect(session.controls, {
        MediaControl.play,
        MediaControl.pause,
        MediaControl.next,
        MediaControl.seek,
      });
      expect(session.artworkId, 'abc-123');
    });

    test('idle sessions without a track are dropped; paused ones are kept', () {
      final snapshot = MediaPlatformChannel.parseSnapshot({
        'access': 'granted',
        'sessions': [
          rawSession(id: 'idle', status: 'none', title: null),
          rawSession(id: 'stopped', status: 'stopped', title: null),
          rawSession(id: 'paused', status: 'paused'),
          {'package': 'missing id'},
          'garbage',
        ],
      }, received);
      expect(snapshot.sessions.map((s) => s.id), ['paused']);
      expect(snapshot.sessions.single.position?.advancing, isFalse);
    });

    test('custom actions, rating type and the user rating', () {
      final session = MediaPlatformChannel.parseSession({
        ...rawSession(actions: const ['play', 'setRating']),
        'customActions': [
          {'action': 'SHUFFLE', 'name': 'Shuffle'},
          {'action': 'LIKE'},
          {'name': 'no action'},
          'bogus',
        ],
        'ratingType': 'thumb',
        'liked': true,
      }, received)!;
      expect(session.customActions, const [
        MediaCustomAction(action: 'SHUFFLE', name: 'Shuffle'),
        MediaCustomAction(action: 'LIKE', name: ''),
      ]);
      expect(session.ratingType, MediaRatingType.thumb);
      expect(session.liked, isTrue);
      expect(session.can(MediaControl.setRating), isTrue);

      final plain = MediaPlatformChannel.parseSession(rawSession(), received)!;
      expect(plain.customActions, isEmpty);
      expect(plain.ratingType, MediaRatingType.none);
      expect(plain.liked, isNull);
    });

    test('live streams have no duration', () {
      final session = MediaPlatformChannel.parseSession(
        rawSession(durationMs: null, positionMs: null),
        received,
      )!;
      expect(session.isLive, isTrue);
      expect(session.position, isNull);
    });

    test('malformed events never throw', () {
      expect(
        MediaPlatformChannel.parseSnapshot(null, received).access,
        MediaAccess.needsPermission,
      );
      expect(MediaPlatformChannel.parseAudio('x').maxVolume, 0);
      expect(MediaPlatformChannel.parseApps(42).apps, isEmpty);
    });

    test('audio status', () {
      final audio = MediaPlatformChannel.parseAudio({
        'volume': 7,
        'minVolume': 1,
        'maxVolume': 25,
        'muted': true,
        'fixed': false,
        'bluetooth': ['Pixel 9', null, ''],
      });
      expect(audio.volume, 7);
      expect(audio.minVolume, 1);
      expect(audio.maxVolume, 25);
      expect(audio.muted, isTrue);
      expect(audio.bluetoothOutputs, ['Pixel 9']);
    });

    test('media apps', () {
      final inventory = MediaPlatformChannel.parseApps([
        {
          'package': MediaCatalog.spotify,
          'label': 'Spotify',
          'icon': Uint8List.fromList([1, 2, 3]),
          'launchable': true,
        },
        {'package': 'svc.only', 'label': 'Service', 'launchable': false},
        {'label': 'no package'},
      ]);
      expect(inventory.apps.map((a) => a.packageName), [MediaCatalog.spotify, 'svc.only']);
      expect(inventory.spotify?.icon, [1, 2, 3]);
      expect(inventory.find('svc.only')?.launchable, isFalse);
    });
  });

  group('channel contract', () {
    late List<MethodCall> calls;
    Object? Function(MethodCall call) answer = (_) => true;

    setUp(() {
      calls = [];
      answer = (_) => true;
      messenger.setMockMethodCallHandler(MediaPlatformChannel.methods, (call) async {
        calls.add(call);
        return answer(call);
      });
    });

    tearDown(() => messenger.setMockMethodCallHandler(MediaPlatformChannel.methods, null));

    PlatformMediaSessionRepository sessions([PlatformCapabilities caps = android]) =>
        PlatformMediaSessionRepository(const MediaPlatformChannel(), caps, MockAppLogger());

    test('transport commands carry the session id and seek position', () async {
      final repository = sessions();
      expect(await repository.send('s1', MediaCommand.next), isTrue);
      await repository.send('s1', MediaCommand.seek, position: const Duration(seconds: 95));
      expect(calls.map((c) => c.method), ['command', 'command']);
      expect(calls[0].arguments, {'sessionId': 's1', 'action': 'next'});
      expect(calls[1].arguments, {'sessionId': 's1', 'action': 'seek', 'positionMs': 95000});
    });

    test('custom actions and ratings go through the command method', () async {
      final repository = sessions();
      await repository.sendCustomAction(
        's1',
        const MediaCustomAction(action: 'SHUFFLE', name: 'Shuffle'),
      );
      await repository.setLiked('s1', liked: true);
      expect(calls[0].arguments, {
        'sessionId': 's1',
        'action': 'custom',
        'customAction': 'SHUFFLE',
      });
      expect(calls[1].arguments, {'sessionId': 's1', 'action': 'rate', 'liked': true});
    });

    test('seek without a position is a programming error', () {
      expect(() => sessions().send('s1', MediaCommand.seek), throwsArgumentError);
    });

    test('a platform error reads as "not done", never a crash', () async {
      answer = (_) => throw PlatformException(code: 'failed', message: 'boom');
      expect(await sessions().send('s1', MediaCommand.play), isFalse);
      expect(await sessions().openAccessSettings(), isFalse);
    });

    test('artwork is fetched once and then served from memory', () async {
      answer = (call) => Uint8List.fromList([9, 9, 9]);
      final repository = sessions();
      final first = await repository.artwork('art-1');
      final second = await repository.artwork('art-1');
      expect(first, [9, 9, 9]);
      expect(identical(first, second), isTrue);
      expect(calls.where((c) => c.method == 'artwork'), hasLength(1));
      expect(calls.single.arguments, {'artworkId': 'art-1'});
    });

    test('replay passes the track and maps the outcome', () async {
      answer = (_) => 'opened';
      final outcome = await sessions().replay(
        RecentTrack(
          title: 'Song',
          artist: 'Artist',
          packageName: MediaCatalog.spotify,
          appName: 'Spotify',
          mediaId: 'id:1',
          playedAt: received,
        ),
      );
      expect(outcome, ReplayOutcome.opened);
      expect(calls.single.method, 'playRecent');
      expect(calls.single.arguments, {
        'package': MediaCatalog.spotify,
        'title': 'Song',
        'artist': 'Artist',
        'mediaId': 'id:1',
      });
    });

    test('volume, apps and settings calls', () async {
      final audio = PlatformAudioRepository(const MediaPlatformChannel(), android, MockAppLogger());
      await audio.setVolume(4);
      await audio.setMuted(muted: true);
      final apps = PlatformMediaAppsRepository(
        const MediaPlatformChannel(),
        android,
        MockAppLogger(),
      );
      answer = (call) => call.method == 'mediaApps' ? <Object?>[] : true;
      await apps.installed();
      await apps.launch(MediaCatalog.spotify);
      await apps.openStore(MediaCatalog.youtubeMusic);
      await apps.openBluetoothSettings();
      expect(calls.map((c) => c.method), [
        'setVolume',
        'setMuted',
        'mediaApps',
        'launchApp',
        'openStore',
        'openBluetoothSettings',
      ]);
      expect(calls[0].arguments, {'volume': 4});
      expect(calls[1].arguments, {'muted': true});
      expect((calls[2].arguments as Map)['candidates'], MediaCatalog.candidates);
    });

    test('other platforms report unsupported without touching the channel', () async {
      final repository = sessions(ios);
      expect(await repository.watch().first, MediaSessionsSnapshot.unsupported);
      expect(await repository.send('s1', MediaCommand.play), isFalse);
      expect(
        await repository.replay(
          RecentTrack(title: 't', packageName: 'p', appName: 'P', playedAt: received),
        ),
        ReplayOutcome.unavailable,
      );
      final audio = PlatformAudioRepository(const MediaPlatformChannel(), ios, MockAppLogger());
      expect(await audio.watch().first, isNull);
      final apps = PlatformMediaAppsRepository(const MediaPlatformChannel(), ios, MockAppLogger());
      expect(apps.isSupported, isFalse);
      expect((await apps.installed()).valueOrNull?.apps, isEmpty);
      expect(calls, isEmpty);
    });
  });

  group('session stream', () {
    tearDown(() => messenger.setMockStreamHandler(MediaPlatformChannel.sessionEvents, null));

    test('one native listener is shared, and late listeners get the latest snapshot', () async {
      var listens = 0;
      var cancels = 0;
      late MockStreamHandlerEventSink sink;
      messenger.setMockStreamHandler(
        MediaPlatformChannel.sessionEvents,
        MockStreamHandler.inline(
          onListen: (_, events) {
            listens++;
            sink = events;
          },
          onCancel: (_) => cancels++,
        ),
      );
      final repository = PlatformMediaSessionRepository(
        const MediaPlatformChannel(),
        android,
        MockAppLogger(),
      );

      final first = <MediaSessionsSnapshot>[];
      final a = repository.watch().listen(first.add);
      await pumpEventQueue();
      sink.success({
        'access': 'granted',
        'sessions': [rawSession()],
      });
      await pumpEventQueue();

      final second = <MediaSessionsSnapshot>[];
      final b = repository.watch().listen(second.add);
      await pumpEventQueue();
      expect(listens, 1);
      expect(first.single.sessions.single.title, 'Song');
      expect(second.single.sessions.single.title, 'Song', reason: 'replayed');

      await a.cancel();
      expect(cancels, 0, reason: 'still one listener');
      await b.cancel();
      await pumpEventQueue();
      expect(cancels, 1);
    });
  });

  test('SharedLatestStream forwards errors and reconnects after the last cancel', () async {
    var connections = 0;
    final upstream = StreamController<int>.broadcast();
    final shared = SharedLatestStream<int>(() {
      connections++;
      return upstream.stream;
    });
    final errors = <Object>[];
    final values = <int>[];
    final first = shared.stream().listen(values.add, onError: errors.add);
    await pumpEventQueue();
    upstream
      ..add(1)
      ..addError(StateError('x'));
    await pumpEventQueue();
    expect(values, [1]);
    expect(errors, hasLength(1));
    await first.cancel();
    expect(shared.isConnected, isFalse);

    final again = shared.stream().listen(values.add);
    await pumpEventQueue();
    expect(connections, 2);
    expect(values, [1], reason: 'stale value is not replayed after disconnect');
    await again.cancel();
    await upstream.close();
  });

  test('SharedLatestStream ends its listeners when the upstream ends, then reconnects', () async {
    var connections = 0;
    var upstream = StreamController<int>();
    final shared = SharedLatestStream<int>(() {
      connections++;
      return upstream.stream;
    });
    var done = 0;
    shared.stream().listen((_) {}, onDone: () => done++);
    shared.stream().listen((_) {}, onDone: () => done++);
    await pumpEventQueue();
    upstream.add(1);
    await upstream.close();
    await pumpEventQueue();
    expect(done, 2);
    expect(shared.isConnected, isFalse);

    upstream = StreamController<int>();
    final values = <int>[];
    final again = shared.stream().listen(values.add);
    await pumpEventQueue();
    upstream.add(2);
    await pumpEventQueue();
    expect(connections, 2);
    expect(values, [2], reason: 'the ended stream\'s value is not replayed');
    await again.cancel();
    expect(shared.isConnected, isFalse);
  });
}
