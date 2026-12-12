import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veltrix/core/constants/storage_keys.dart';
import 'package:veltrix/core/storage/shared_preferences_key_value_store.dart';
import 'package:veltrix/features/media/data/repositories/local_media_preferences_repository.dart';
import 'package:veltrix/features/media/data/repositories/local_recent_tracks_repository.dart';
import 'package:veltrix/features/media/domain/entities/media_app.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/media/domain/entities/recent_track.dart';
import 'package:veltrix/features/media/domain/media_catalog.dart';
import 'package:veltrix/features/media/domain/services/listening_history_recorder.dart';
import 'package:veltrix/features/media/presentation/bloc/media_library_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/media_player_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/volume_cubit.dart';

import '../../helpers/media_fakes.dart';
import '../../helpers/mocks.dart';

MediaSession playing(
  String id, {
  String title = 'Song',
  String package = MediaCatalog.spotify,
  MediaPlaybackStatus status = MediaPlaybackStatus.playing,
}) => MediaSession(
  id: id,
  packageName: package,
  appName: 'App $id',
  status: status,
  title: title,
  controls: MediaControl.values.toSet(),
);

MediaSessionsSnapshot granted(List<MediaSession> sessions) =>
    MediaSessionsSnapshot(access: MediaAccess.granted, sessions: sessions);

void main() {
  group('ListeningHistoryRecorder', () {
    late FakeMediaSessionRepository sessions;
    late FakeRecentTracksRepository history;
    late ListeningHistoryRecorder recorder;
    final now = DateTime(2026, 12, 12, 9);

    setUp(() {
      sessions = FakeMediaSessionRepository();
      history = FakeRecentTracksRepository();
      recorder = ListeningHistoryRecorder(sessions, history, now: () => now);
    });

    test('records a track once it has played for 10 seconds', () {
      fakeAsync((async) {
        recorder.start();
        sessions.emit(granted([playing('a', title: 'One')]));
        async.elapse(const Duration(seconds: 9));
        expect(history.tracks, isEmpty);
        async.elapse(const Duration(seconds: 2));
        expect(history.tracks.single.title, 'One');
        expect(history.tracks.single.playedAt, now);

        // Further updates of the same track don't record it again.
        sessions.emit(granted([playing('a', title: 'One')]));
        async.elapse(const Duration(seconds: 20));
        expect(history.tracks, hasLength(1));
        recorder.dispose();
      });
    });

    test('skipped and paused tracks are not recorded', () {
      fakeAsync((async) {
        recorder.start();
        sessions.emit(granted([playing('a', title: 'Skipped')]));
        async.elapse(const Duration(seconds: 3));
        sessions.emit(granted([playing('a', title: 'Kept')]));
        async.elapse(const Duration(seconds: 4));
        sessions.emit(granted([playing('a', title: 'Kept', status: MediaPlaybackStatus.paused)]));
        async.elapse(const Duration(seconds: 30));
        expect(history.tracks, isEmpty);

        sessions.emit(granted([playing('a', title: 'Kept')]));
        async.elapse(const Duration(seconds: 10));
        expect(history.tracks.map((t) => t.title), ['Kept']);
        recorder.dispose();
      });
    });

    test('tracks from several apps are recorded independently', () {
      fakeAsync((async) {
        recorder.start();
        sessions.emit(
          granted([
            playing('a', title: 'Song'),
            playing('b', title: 'News', package: 'com.caf.fmradio'),
          ]),
        );
        async.elapse(const Duration(seconds: 10));
        expect(history.tracks.map((t) => t.title), unorderedEquals(['Song', 'News']));
        recorder.dispose();
      });
    });
  });

  group('LocalRecentTracksRepository', () {
    Future<LocalRecentTracksRepository> repository([Map<String, Object> data = const {}]) async =>
        LocalRecentTracksRepository(
          SharedPreferencesKeyValueStore(await inMemoryPreferences(data)),
          MockAppLogger(),
        );

    test('newest first, one entry per track, capped, and persisted', () async {
      final repo = await repository();
      for (var i = 0; i < 35; i++) {
        await repo.record(recentTrack('Song $i'));
      }
      await repo.record(recentTrack('Song 20'));
      final tracks = await repo.watch().first;
      expect(tracks, hasLength(LocalRecentTracksRepository.maxTracks));
      expect(tracks.first.title, 'Song 20');
      expect(tracks.where((t) => t.title == 'Song 20'), hasLength(1));
      expect(tracks[1].title, 'Song 34');

      // A fresh instance reads what was saved.
      final reloaded = LocalRecentTracksRepository(
        SharedPreferencesKeyValueStore(
          // Same in-memory platform store, fresh cache: reads what was saved.
          await SharedPreferencesWithCache.create(
            cacheOptions: const SharedPreferencesWithCacheOptions(),
          ),
        ),
        MockAppLogger(),
      );
      expect((await reloaded.watch().first).first.title, 'Song 20');
    });

    test('watch emits every change; clear empties the history', () async {
      final repo = await repository();
      final emitted = <List<RecentTrack>>[];
      final subscription = repo.watch().listen(emitted.add);
      await repo.record(recentTrack('A'));
      await repo.clear();
      await pumpEventQueue();
      expect(emitted.map((list) => list.length), [0, 1, 0]);
      await subscription.cancel();
    });

    test('corrupt or partial history is skipped, not fatal', () async {
      final repo = await repository({
        StorageKeys.recentTracks:
            '{"tracks":[{"title":"Good","package":"p","appName":"P",'
            '"playedAt":"2026-12-12T09:00:00.000Z"},{"title":"No package"},42]}',
      });
      expect((await repo.watch().first).map((t) => t.title), ['Good']);

      final broken = await repository({StorageKeys.recentTracks: 'not json'});
      expect(await broken.watch().first, isEmpty);
    });
  });

  group('LocalMediaPreferencesRepository', () {
    test('saves, reads back and clears the preferred player', () async {
      final store = SharedPreferencesKeyValueStore(await inMemoryPreferences());
      final repo = LocalMediaPreferencesRepository(store, MockAppLogger());
      expect(repo.preferredPlayer, isNull);
      expect((await repo.setPreferredPlayer(MediaCatalog.spotify)).isSuccess, isTrue);
      expect(repo.preferredPlayer, MediaCatalog.spotify);
      expect(
        LocalMediaPreferencesRepository(store, MockAppLogger()).preferredPlayer,
        MediaCatalog.spotify,
      );
      await repo.setPreferredPlayer(null);
      expect(repo.preferredPlayer, isNull);
    });

    test('a settings reset (key removed) clears it, and junk is ignored', () async {
      final store = SharedPreferencesKeyValueStore(
        await inMemoryPreferences({StorageKeys.mediaPreferences: '{"preferredPlayer": 42}'}),
      );
      final repo = LocalMediaPreferencesRepository(store, MockAppLogger());
      expect(repo.preferredPlayer, isNull);
      await repo.setPreferredPlayer('a.b');
      await store.remove(StorageKeys.mediaPreferences);
      expect(repo.preferredPlayer, isNull);
      expect(StorageKeys.preferenceKeys, contains(StorageKeys.mediaPreferences));
    });
  });

  group('MediaPlayerCubit', () {
    late FakeMediaSessionRepository repository;

    setUp(() => repository = FakeMediaSessionRepository(granted([])));

    test('shuffle and like use the app\'s actions, else its rating', () async {
      final cubit = MediaPlayerCubit(repository)..start();
      await pumpEventQueue();
      expect(await cubit.shuffle(), isFalse, reason: 'nothing playing');

      repository.emit(
        granted([
          const MediaSession(
            id: 'a',
            packageName: 'p',
            appName: 'P',
            status: MediaPlaybackStatus.playing,
            title: 'Song',
            customActions: [MediaCustomAction(action: 'SHUFFLE', name: 'Shuffle')],
            controls: {MediaControl.setRating},
            ratingType: MediaRatingType.thumb,
            liked: true,
          ),
        ]),
      );
      await pumpEventQueue();
      expect(await cubit.shuffle(), isTrue);
      expect(await cubit.toggleLike(), isTrue);
      expect(repository.customActions, [('a', 'SHUFFLE')]);
      expect(repository.ratings, [('a', false)]);
      await cubit.close();
    });

    test('showApp selects that app\'s session, if it has one', () async {
      final cubit = MediaPlayerCubit(repository)..start();
      repository.emit(
        granted([playing('a'), playing('b', package: 'other', status: MediaPlaybackStatus.paused)]),
      );
      await pumpEventQueue();
      expect(cubit.showApp('other'), isTrue);
      expect(cubit.state.current?.id, 'b');
      expect(cubit.showApp('missing'), isFalse);
      await cubit.close();
    });

    blocTest<MediaPlayerCubit, MediaPlayerState>(
      'follows the playing session',
      build: () => MediaPlayerCubit(repository),
      act: (cubit) async {
        cubit.start();
        await pumpEventQueue();
        repository.emit(granted([playing('a', status: MediaPlaybackStatus.paused), playing('b')]));
      },
      verify: (cubit) {
        expect(cubit.state.current?.id, 'b');
        expect(cubit.state.loading, isFalse);
      },
    );

    blocTest<MediaPlayerCubit, MediaPlayerState>(
      'keeps the user pick until another app starts playing',
      build: () => MediaPlayerCubit(repository),
      act: (cubit) async {
        cubit.start();
        repository.emit(granted([playing('a'), playing('b', status: MediaPlaybackStatus.paused)]));
        await pumpEventQueue();
        cubit.select('b');
        expect(cubit.state.current?.id, 'b');
        // "a" keeps playing: no takeover.
        repository.emit(granted([playing('a'), playing('b', status: MediaPlaybackStatus.paused)]));
        await pumpEventQueue();
        expect(cubit.state.current?.id, 'b');
        // A third app starts: it takes over the screen.
        repository.emit(
          granted([playing('c'), playing('a'), playing('b', status: MediaPlaybackStatus.paused)]),
        );
      },
      verify: (cubit) {
        expect(cubit.state.selectedId, isNull);
        expect(cubit.state.current?.id, 'c');
      },
    );

    blocTest<MediaPlayerCubit, MediaPlayerState>(
      'sends real commands to the current session, never fakes state',
      build: () => MediaPlayerCubit(repository),
      act: (cubit) async {
        cubit.start();
        repository.emit(granted([playing('a')]));
        await pumpEventQueue();
        await cubit.togglePlayPause();
        await cubit.skipNext();
        await cubit.seek(const Duration(seconds: 42));
      },
      verify: (cubit) {
        expect(repository.commands, [
          ('a', MediaCommand.pause, null),
          ('a', MediaCommand.next, null),
          ('a', MediaCommand.seek, const Duration(seconds: 42)),
        ]);
        // Still "playing": only the app can say it paused.
        expect(cubit.state.current?.isPlaying, isTrue);
      },
    );

    test('a dropped selection falls back to the primary session', () async {
      final cubit = MediaPlayerCubit(repository)..start();
      repository.emit(granted([playing('a'), playing('b', status: MediaPlaybackStatus.paused)]));
      await pumpEventQueue();
      cubit.select('b');
      repository.emit(granted([playing('a')]));
      await pumpEventQueue();
      expect(cubit.state.selectedId, isNull);
      expect(cubit.state.current?.id, 'a');
      expect(await cubit.togglePlayPause(), isTrue);
      await cubit.close();
    });

    test('nothing to control means nothing is sent', () async {
      final cubit = MediaPlayerCubit(repository)..start();
      await pumpEventQueue();
      expect(await cubit.togglePlayPause(), isFalse);
      expect(await cubit.skipPrevious(), isFalse);
      expect(repository.commands, isEmpty);
      await cubit.close();
    });
  });

  group('VolumeCubit', () {
    test('steps within range and reflects the system level', () async {
      final audio = FakeAudioRepository();
      final cubit = VolumeCubit(audio)..start();
      await pumpEventQueue();
      expect(cubit.state.status?.volume, 9);
      await cubit.step(1);
      await pumpEventQueue();
      expect(cubit.state.status?.volume, 10);

      audio.emit(sampleAudio.copyWith(volume: 15));
      await pumpEventQueue();
      await cubit.step(1); // already at max
      expect(audio.volumes, [10]);
      await cubit.close();
    });

    test('a refused change is reported once per refusal', () async {
      final audio = FakeAudioRepository()..accept = false;
      final cubit = VolumeCubit(audio)..start();
      await pumpEventQueue();
      await cubit.toggleMute();
      await cubit.setVolume(3);
      expect(cubit.state.refusals, 2);
      expect(cubit.state.status?.volume, 9);
      await cubit.close();
    });

    test('unsupported platform', () async {
      final cubit = VolumeCubit(FakeAudioRepository(null))..start();
      await pumpEventQueue();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.supported, isFalse);
      await cubit.step(1);
      await cubit.close();
    });
  });

  group('MediaLibraryCubit', () {
    test('opens installed apps and sends missing ones to the store', () async {
      final apps = FakeMediaAppsRepository();
      final cubit = MediaLibraryCubit(
        apps,
        FakeMediaSessionRepository(),
        FakeRecentTracksRepository([recentTrack('A')]),
        FakeMediaPreferencesRepository(),
      )..start();
      await pumpEventQueue();
      expect(cubit.state.appsLoaded, isTrue);
      expect(cubit.state.recents.single.title, 'A');

      expect(await cubit.open(MediaCatalog.spotify), isTrue);
      expect(await cubit.open(MediaCatalog.youtubeMusic), isTrue);
      expect(apps.launched, [MediaCatalog.spotify]);
      expect(apps.storePages, [MediaCatalog.youtubeMusic]);

      expect(await cubit.clearHistory(), isTrue);
      await pumpEventQueue();
      expect(cubit.state.recents, isEmpty);
      await cubit.close();
    });

    test('the default player: preferred when installed, else Spotify first', () async {
      final preferences = FakeMediaPreferencesRepository('au.com.shiftyjelly.pocketcasts');
      final cubit = MediaLibraryCubit(
        FakeMediaAppsRepository(),
        FakeMediaSessionRepository(),
        FakeRecentTracksRepository(),
        preferences,
      )..start();
      await pumpEventQueue();
      expect(cubit.state.defaultPlayer?.label, 'Pocket Casts');

      await cubit.setPreferredPlayer('not.installed');
      expect(preferences.preferredPlayer, 'not.installed');
      expect(cubit.state.defaultPlayer?.packageName, MediaCatalog.spotify);

      await cubit.setPreferredPlayer(null);
      expect(cubit.state.preferredPlayer, isNull);
      await cubit.close();
    });

    test('no player apps: no default player', () {
      const state = MediaLibraryState(
        supported: true,
        apps: MediaAppInventory([MediaApp(packageName: 'com.caf.fmradio', label: 'FM')]),
      );
      expect(state.defaultPlayer, isNull);
    });
  });
}
