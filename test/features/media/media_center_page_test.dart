import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/media/domain/entities/audio_status.dart';
import 'package:veltrix/features/media/domain/entities/media_app.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/media/domain/media_catalog.dart';
import 'package:veltrix/features/media/presentation/pages/media_center_page.dart';
import 'package:veltrix/features/media/presentation/widgets/media_library_sections.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/media_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';

/// 1×1 transparent PNG, so artwork paths render a real image.
final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

MediaSession longTrack({MediaPlaybackStatus status = MediaPlaybackStatus.playing}) => MediaSession(
  id: 'ytm#1',
  packageName: MediaCatalog.youtubeMusic,
  appName: 'YouTube Music',
  status: status,
  title: 'An Extraordinarily Long Song Title That Keeps Going Past Any Reasonable Width (Live)',
  artist: 'A Band With An Unusually Long Name Featuring Several Guest Artists',
  album: 'The Complete Anthology, Remastered Deluxe Edition, Disc Four',
  duration: const Duration(hours: 1, minutes: 12),
  position: PlaybackPosition(
    position: const Duration(minutes: 31, seconds: 4),
    capturedAt: DateTime.now(),
    advancing: status == MediaPlaybackStatus.playing,
  ),
  controls: const {MediaControl.play, MediaControl.pause, MediaControl.next},
  artworkId: 'art-1',
);

final liveRadio = MediaSession(
  id: 'radio#1',
  packageName: 'com.caf.fmradio',
  appName: 'FM Radio',
  status: MediaPlaybackStatus.playing,
  title: '98.1 FM · Morning Show',
  position: PlaybackPosition(position: Duration.zero, capturedAt: DateTime.now(), advancing: true),
  controls: const {MediaControl.play, MediaControl.pause, MediaControl.next, MediaControl.previous},
);

const bluetoothPhone = MediaSession(
  id: 'bt#1',
  packageName: 'com.android.bluetooth',
  appName: 'Bluetooth audio',
  status: MediaPlaybackStatus.paused,
  title: 'Song From The Phone',
  artist: 'Phone Artist',
  controls: {MediaControl.play, MediaControl.next, MediaControl.previous},
);

/// The states the page must handle on every screen.
final states = <String, MediaSessionsSnapshot>{
  'needs permission': const MediaSessionsSnapshot(access: MediaAccess.needsPermission),
  'unsupported platform': MediaSessionsSnapshot.unsupported,
  'nothing playing': const MediaSessionsSnapshot(access: MediaAccess.granted),
  'playing': samplePlaying,
  'long text, artwork, several players': MediaSessionsSnapshot(
    access: MediaAccess.granted,
    sessions: [longTrack(), bluetoothPhone, liveRadio],
  ),
  'live radio': MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [liveRadio]),
};

TestApp mediaApp(
  MediaSessionsSnapshot snapshot, {
  AudioStatus? audio = const AudioStatus(
    volume: 9,
    maxVolume: 15,
    bluetoothOutputs: ['Galaxy Buds Pro With A Long Name'],
  ),
  bool supported = true,
  AppSettings stored = const AppSettings(),
}) {
  final media = FakeMediaSessionRepository(snapshot)..artworkBytes['art-1'] = pixel;
  return TestApp(
    stored: stored,
    media: media,
    audio: FakeAudioRepository(snapshot.access == MediaAccess.unsupported ? null : audio),
    apps: FakeMediaAppsRepository(
      isSupported: supported && snapshot.access != MediaAccess.unsupported,
      inventory: MediaAppInventory([
        ...sampleApps.apps,
        for (var i = 0; i < 5; i++) MediaApp(packageName: 'more.app$i', label: 'More app $i'),
      ]),
    ),
    recents: FakeRecentTracksRepository([
      for (var i = 0; i < 12; i++) recentTrack('Recently played song number $i'),
    ]),
  );
}

Future<TestApp> pumpMedia(WidgetTester tester, TestApp app) async {
  await app.pump(tester, initialLocation: FeatureDestination.media.path);
  return app;
}

void main() {
  tearDown(getIt.reset);

  group('renders without overflow', () {
    for (final MapEntry(key: screenName, value: size) in mediaScreens.entries) {
      testWidgets('$screenName · every state', (tester) async {
        setMediaScreen(tester, size);
        for (final MapEntry(key: stateName, value: snapshot) in states.entries) {
          await getIt.reset();
          await pumpMedia(tester, mediaApp(snapshot));
          expect(find.byType(MediaCenterPage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: stateName);
        }
      });
    }

    testWidgets('large text (1.3x) on short head units and a small phone', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in const [Size(800, 480), Size(1280, 480), Size(844, 390), Size(375, 667)]) {
        setMediaScreen(tester, size);
        for (final MapEntry(key: stateName, value: snapshot) in states.entries) {
          await getIt.reset();
          await pumpMedia(tester, mediaApp(snapshot));
          expect(tester.takeException(), isNull, reason: '$size · $stateName');
        }
      }
    });

    testWidgets('light theme and a fixed (vehicle-controlled) volume', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await pumpMedia(
        tester,
        mediaApp(
          states['long text, artwork, several players']!,
          audio: const AudioStatus(volume: 10, maxVolume: 10, fixed: true),
          stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysDay)),
        ),
      );
      expect(find.text('Volume is set by the vehicle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('player', () {
    testWidgets('shows the real track and sends transport commands', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(samplePlaying));

      expect(find.text('PLAYING VIA SPOTIFY'), findsOneWidget);
      expect(find.text('Midnight Drive (Extended Mix)'), findsOneWidget);
      expect(find.text('Neon Avenue · Night Lines'), findsOneWidget);
      expect(find.text('4:00'), findsOneWidget);

      await tester.tap(find.byTooltip('Pause'));
      await tester.tap(find.byTooltip('Next'));
      await tester.tap(find.byTooltip('Previous'));
      expect(app.mediaRepository.commands.map((c) => c.$2), [
        MediaCommand.pause,
        MediaCommand.next,
        MediaCommand.previous,
      ]);
      // The button only changes when the app reports it.
      await tester.pump();
      expect(find.byTooltip('Pause'), findsOneWidget);

      app.mediaRepository.emit(
        MediaSessionsSnapshot(
          access: MediaAccess.granted,
          sessions: [
            MediaSession(
              id: sampleSession.id,
              packageName: sampleSession.packageName,
              appName: sampleSession.appName,
              status: MediaPlaybackStatus.paused,
              title: sampleSession.title,
              controls: sampleSession.controls,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Play'), findsOneWidget);
    });

    testWidgets('controls the app does not accept are disabled', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(
        tester,
        mediaApp(MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [longTrack()])),
      );
      await tester.tap(find.byTooltip('Previous'));
      // No shuffle or like action from this app: shown, but disabled.
      await tester.tap(find.byTooltip('Shuffle'));
      await tester.tap(find.byTooltip('Like'));
      expect(app.mediaRepository.commands, isEmpty);
      expect(app.mediaRepository.customActions, isEmpty);
      expect(app.mediaRepository.ratings, isEmpty);
      // Not seekable: a read-only progress bar instead of a slider.
      expect(find.byType(LinearProgressIndicator), findsWidgets);
      expect(find.byType(Slider), findsOneWidget, reason: 'only the volume slider');
    });

    testWidgets('dragging the seek bar seeks the app', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(samplePlaying));
      final seek = find.byType(Slider).first;
      await tester.drag(seek, const Offset(-2000, 0));
      await tester.pump();
      final (_, command, position) = app.mediaRepository.commands.single;
      expect(command, MediaCommand.seek);
      expect(position, Duration.zero);
    });

    testWidgets('live radio shows LIVE instead of a duration', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await pumpMedia(
        tester,
        mediaApp(MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [liveRadio])),
      );
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('98.1 FM · Morning Show'), findsOneWidget);
    });

    testWidgets('shuffle and like use the app\'s own actions', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final session = MediaSession(
        id: sampleSession.id,
        packageName: sampleSession.packageName,
        appName: sampleSession.appName,
        status: MediaPlaybackStatus.playing,
        title: sampleSession.title,
        controls: sampleSession.controls,
        customActions: const [
          MediaCustomAction(action: 'TOGGLE_SHUFFLE', name: 'Shuffle'),
          MediaCustomAction(action: 'ADD_TO_LIBRARY', name: 'Like'),
        ],
      );
      final app = await pumpMedia(
        tester,
        mediaApp(MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [session])),
      );
      await tester.tap(find.byTooltip('Shuffle'));
      await tester.tap(find.byTooltip('Like'));
      expect(app.mediaRepository.customActions, [
        (sampleSession.id, 'TOGGLE_SHUFFLE'),
        (sampleSession.id, 'ADD_TO_LIBRARY'),
      ]);
    });

    testWidgets('like falls back to the app\'s rating and shows the reported state', (
      tester,
    ) async {
      setMediaScreen(tester, const Size(1280, 720));
      MediaSession rated({required bool liked}) => MediaSession(
        id: sampleSession.id,
        packageName: sampleSession.packageName,
        appName: sampleSession.appName,
        status: MediaPlaybackStatus.playing,
        title: sampleSession.title,
        controls: sampleSession.controls,
        ratingType: MediaRatingType.heart,
        liked: liked,
      );
      final app = await pumpMedia(
        tester,
        mediaApp(
          MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [rated(liked: false)]),
        ),
      );
      await tester.tap(find.byTooltip('Like'));
      expect(app.mediaRepository.ratings, [(sampleSession.id, true)]);
      // Only the app's report changes the heart.
      await tester.pump();
      expect(find.byTooltip('Like'), findsOneWidget);
      app.mediaRepository.emit(
        MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [rated(liked: true)]),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Unlike'), findsOneWidget);
    });

    testWidgets('tapping a source with a session shows it in the player', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(states['long text, artwork, several players']!));
      await tester.tap(find.byTooltip('Bluetooth audio · Galaxy Buds Pro With A Long Name'));
      await tester.pumpAndSettle();

      expect(find.text('Song From The Phone'), findsOneWidget);
      expect(find.text('Phone Artist'), findsOneWidget);
      await tester.tap(find.byTooltip('Play'));
      expect(app.mediaRepository.commands.single, ('bt#1', MediaCommand.play, null));
      expect(app.appsRepository.bluetoothSettings, 0);

      await tester.tap(find.byTooltip('FM Radio'));
      await tester.pumpAndSettle();
      expect(find.text('98.1 FM · Morning Show'), findsOneWidget);
      expect(app.appsRepository.launched, isEmpty);
    });

    testWidgets('nothing playing offers the preferred player', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = mediaApp(const MediaSessionsSnapshot(access: MediaAccess.granted));
      app.mediaPreferencesRepository.preferredPlayer = 'au.com.shiftyjelly.pocketcasts';
      await pumpMedia(tester, app);
      expect(find.text('Nothing playing'), findsOneWidget);
      await tester.tap(find.text('Open Pocket Casts'));
      expect(app.appsRepository.launched, ['au.com.shiftyjelly.pocketcasts']);
    });

    testWidgets('nothing playing without a preference offers Spotify first', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await pumpMedia(tester, mediaApp(const MediaSessionsSnapshot(access: MediaAccess.granted)));
      expect(find.text('Open Spotify'), findsOneWidget);
    });

    testWidgets('asks for notification access and re-checks on resume', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(
        tester,
        mediaApp(const MediaSessionsSnapshot(access: MediaAccess.needsPermission)),
      );
      expect(find.text('Connect your music'), findsOneWidget);
      await tester.tap(find.text('Allow access'));
      expect(app.mediaRepository.accessRequests, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(app.mediaRepository.refreshes, 1);

      app.mediaRepository.emit(samplePlaying);
      await tester.pumpAndSettle();
      expect(find.text('Midnight Drive (Extended Mix)'), findsOneWidget);
    });

    testWidgets('unsupported platforms say so plainly', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await pumpMedia(tester, mediaApp(MediaSessionsSnapshot.unsupported, supported: false));
      expect(find.text('Media control needs Android'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);
    });
  });

  group('volume', () {
    testWidgets('buttons and mute change the system volume', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(samplePlaying));
      expect(find.text('60%'), findsOneWidget);

      await tester.tap(find.byTooltip('Volume up'));
      await tester.pumpAndSettle();
      expect(app.audioRepository.volumes, [10]);
      expect(find.text('67%'), findsOneWidget);

      await tester.tap(find.byTooltip('Mute'));
      await tester.pumpAndSettle();
      expect(app.audioRepository.mutes, [true]);
      expect(find.byTooltip('Unmute'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
    });

    testWidgets('hardware volume keys show up on screen', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(samplePlaying));
      app.audioRepository.emit(sampleAudio.copyWith(volume: 3));
      await tester.pumpAndSettle();
      expect(find.text('20%'), findsOneWidget);
    });
  });

  group('sources and history', () {
    testWidgets('installed sources open their app', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(
        tester,
        mediaApp(MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [liveRadio])),
      );
      expect(find.text('SOURCES · INSTALLED'), findsOneWidget);
      // Spotify has no session here: opens the app.
      await tester.tap(find.byTooltip('Spotify'));
      expect(app.appsRepository.launched, [MediaCatalog.spotify]);
    });

    testWidgets('long-press makes a source the preferred player', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(samplePlaying));
      await tester.longPress(find.byTooltip('FM Radio'));
      await tester.pumpAndSettle();
      expect(app.mediaPreferencesRepository.preferredPlayer, 'com.caf.fmradio');
      expect(find.text('FM Radio is now your preferred player'), findsOneWidget);

      await tester.longPress(find.byTooltip('FM Radio'));
      await tester.pumpAndSettle();
      expect(app.mediaPreferencesRepository.preferredPlayer, isNull);
    });

    testWidgets('all sources: store pages, FM, Bluetooth and the preferred player', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(samplePlaying));
      await tester.tap(find.byTooltip('All sources'));
      await tester.pumpAndSettle();
      final sheet = find.byType(AllSourcesSheet);

      expect(find.text('Output: Galaxy Buds Pro With A Long Name'), findsOneWidget);
      expect(find.text('Not installed · Get it'), findsOneWidget);
      await tester.tap(find.descendant(of: sheet, matching: find.text('YouTube Music')));
      await tester.tap(find.descendant(of: sheet, matching: find.text('FM Radio')).first);
      await tester.tap(find.descendant(of: sheet, matching: find.text('Bluetooth audio')));
      expect(app.appsRepository.storePages, [MediaCatalog.youtubeMusic]);
      expect(app.appsRepository.launched, ['com.caf.fmradio']);
      expect(app.appsRepository.bluetoothSettings, 1);

      await tester.scrollUntilVisible(
        find.text('No preference'),
        200,
        scrollable: find.descendant(of: sheet, matching: find.byType(Scrollable)).first,
      );
      await tester.tap(find.descendant(of: sheet, matching: find.text('Pocket Casts')).last);
      await tester.pumpAndSettle();
      expect(app.mediaPreferencesRepository.preferredPlayer, 'au.com.shiftyjelly.pocketcasts');
    });

    testWidgets('no radio app: the FM tile says so and does nothing', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = mediaApp(samplePlaying);
      app.appsRepository.inventory = const MediaAppInventory([]);
      await pumpMedia(tester, app);
      await tester.tap(find.byTooltip('All sources'));
      await tester.pumpAndSettle();
      expect(find.text('No radio app found'), findsOneWidget);
      await tester.tap(find.text('FM Radio'));
      expect(app.appsRepository.launched, isEmpty);
    });

    testWidgets('recently played replays a track and can be cleared', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = await pumpMedia(tester, mediaApp(samplePlaying));
      expect(find.text('RECENTLY PLAYED'), findsOneWidget);
      expect(find.text('Artist · Spotify'), findsWidgets);

      await tester.tap(find.text('Recently played song number 0'));
      await tester.pumpAndSettle();
      expect(app.mediaRepository.replayed.single.title, 'Recently played song number 0');
      expect(find.text('Asked Spotify to play “Recently played song number 0”'), findsOneWidget);

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
      await tester.pumpAndSettle();
      expect(app.recentsRepository.tracks, isEmpty);
      expect(find.textContaining('Songs you listen to'), findsOneWidget);
    });

    testWidgets('portrait stacks player, sources and history', (tester) async {
      setMediaScreen(tester, const Size(390, 844));
      await pumpMedia(tester, mediaApp(samplePlaying));
      expect(find.text('SOURCES · INSTALLED'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('RECENTLY PLAYED'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('RECENTLY PLAYED'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('dashboard mini player opens the Media Center', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final router = await mediaApp(samplePlaying).pump(tester);
    await tester.tap(find.text('Midnight Drive (Extended Mix)'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, FeatureDestination.media.path);
    expect(find.byType(MediaCenterPage), findsOneWidget);
  });
}
