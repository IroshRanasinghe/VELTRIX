import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/features/media/domain/entities/audio_status.dart';
import 'package:veltrix/features/media/domain/entities/media_app.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/media/domain/entities/recent_track.dart';
import 'package:veltrix/features/media/domain/media_catalog.dart';
import 'package:veltrix/features/media/presentation/formatting/media_format.dart';

MediaSession session(
  String id, {
  MediaPlaybackStatus status = MediaPlaybackStatus.playing,
  String? title = 'Song',
  String package = 'com.example.player',
  Set<MediaControl> controls = const {},
  Duration? duration,
  PlaybackPosition? position,
}) => MediaSession(
  id: id,
  packageName: package,
  appName: 'Player',
  status: status,
  title: title,
  controls: controls,
  duration: duration,
  position: position,
);

void main() {
  final t0 = DateTime(2026, 12, 12, 10);

  group('PlaybackPosition', () {
    test('advances with time and speed while playing', () {
      final position = PlaybackPosition(
        position: const Duration(seconds: 30),
        capturedAt: t0,
        advancing: true,
      );
      expect(position.at(t0.add(const Duration(seconds: 10))), const Duration(seconds: 40));
      final fast = PlaybackPosition(
        position: const Duration(seconds: 30),
        capturedAt: t0,
        speed: 2,
        advancing: true,
      );
      expect(fast.at(t0.add(const Duration(seconds: 10))), const Duration(seconds: 50));
    });

    test('stands still when paused and clamps to the duration', () {
      final paused = PlaybackPosition(position: const Duration(seconds: 30), capturedAt: t0);
      expect(paused.at(t0.add(const Duration(minutes: 5))), const Duration(seconds: 30));
      final playing = PlaybackPosition(
        position: const Duration(seconds: 50),
        capturedAt: t0,
        advancing: true,
      );
      expect(
        playing.at(t0.add(const Duration(minutes: 5)), duration: const Duration(minutes: 1)),
        const Duration(minutes: 1),
      );
    });

    test('ignores a clock that went backwards', () {
      final position = PlaybackPosition(
        position: const Duration(seconds: 30),
        capturedAt: t0,
        advancing: true,
      );
      expect(position.at(t0.subtract(const Duration(seconds: 5))), const Duration(seconds: 30));
    });
  });

  group('MediaSession', () {
    test('progress, live streams and seekability', () {
      final track = session(
        'a',
        controls: {MediaControl.seek},
        duration: const Duration(minutes: 2),
        position: PlaybackPosition(position: const Duration(seconds: 30), capturedAt: t0),
      );
      expect(track.progressAt(t0), 0.25);
      expect(track.canSeek, isTrue);
      expect(track.isLive, isFalse);

      final radio = session(
        'b',
        position: PlaybackPosition(position: Duration.zero, capturedAt: t0),
      );
      expect(radio.isLive, isTrue);
      expect(radio.progressAt(t0), isNull);
      expect(radio.canSeek, isFalse);
    });

    test('play/pause is only offered when the app accepts it', () {
      expect(session('a', controls: {MediaControl.pause}).canTogglePlayback, isTrue);
      expect(session('a', controls: {MediaControl.play}).canTogglePlayback, isFalse);
      final paused = session(
        'a',
        status: MediaPlaybackStatus.paused,
        controls: {MediaControl.play},
      );
      expect(paused.canTogglePlayback, isTrue);
    });

    test('buffering counts as playing; paused and error do not', () {
      expect(MediaPlaybackStatus.buffering.isActive, isTrue);
      expect(MediaPlaybackStatus.paused.isActive, isFalse);
      expect(MediaPlaybackStatus.error.isActive, isFalse);
      expect(MediaPlaybackStatus.parse('nonsense'), MediaPlaybackStatus.none);
    });

    test('source kind comes from the package', () {
      expect(session('a', package: 'com.android.bluetooth').sourceKind, MediaSourceKind.bluetooth);
      expect(session('a', package: 'com.caf.fmradio').sourceKind, MediaSourceKind.radio);
      expect(session('a', package: MediaCatalog.spotify).sourceKind, MediaSourceKind.app);
    });
  });

  group('shuffle and like', () {
    MediaSession withActions(
      List<MediaCustomAction> actions, {
      MediaRatingType ratingType = MediaRatingType.none,
      Set<MediaControl> controls = const {},
      bool? liked,
    }) => MediaSession(
      id: 'a',
      packageName: 'p',
      appName: 'P',
      status: MediaPlaybackStatus.playing,
      customActions: actions,
      ratingType: ratingType,
      controls: controls,
      liked: liked,
    );

    test('finds the app\'s shuffle and like actions by id or label', () {
      final session = withActions(const [
        MediaCustomAction(action: 'com.app.THUMBS_DOWN', name: 'Dislike'),
        MediaCustomAction(action: 'ACTION_TOGGLE_SHUFFLE', name: 'Shuffle mode'),
        MediaCustomAction(action: 'x.1', name: 'Add to Favourites'),
      ]);
      expect(session.shuffleAction?.action, 'ACTION_TOGGLE_SHUFFLE');
      expect(session.likeAction?.action, 'x.1');
      expect(session.canLike, isTrue);
      expect(session.isLiked, isFalse);
    });

    test('an action that undoes a like reads as liked', () {
      final session = withActions(const [
        MediaCustomAction(action: 'x.2', name: 'Remove from Liked songs'),
      ]);
      expect(session.likeAction?.action, 'x.2');
      expect(session.isLiked, isTrue);
    });

    test('rating needs both a rating type and the setRating action', () {
      expect(withActions(const [], ratingType: MediaRatingType.heart).canLike, isFalse);
      expect(withActions(const [], controls: {MediaControl.setRating}).canLike, isFalse);
      final rated = withActions(
        const [],
        ratingType: MediaRatingType.heart,
        controls: {MediaControl.setRating},
        liked: true,
      );
      expect(rated.canLike, isTrue);
      expect(rated.isLiked, isTrue);
      expect(withActions(const []).shuffleAction, isNull);
    });
  });

  group('MediaAppInventory.players', () {
    test('Spotify, YouTube Music, then the rest; no tuners', () {
      const inventory = MediaAppInventory([
        MediaApp(packageName: 'z.player', label: 'Zed'),
        MediaApp(packageName: 'com.caf.fmradio', label: 'FM Radio'),
        MediaApp(packageName: MediaCatalog.youtubeMusic, label: 'YouTube Music'),
        MediaApp(packageName: 'a.player', label: 'Alpha'),
        MediaApp(packageName: MediaCatalog.spotify, label: 'Spotify'),
      ]);
      expect(inventory.players.map((a) => a.packageName), [
        MediaCatalog.spotify,
        MediaCatalog.youtubeMusic,
        'a.player',
        'z.player',
      ]);
    });
  });

  group('MediaSessionsSnapshot.primary', () {
    test('prefers a playing session over a more recent paused one', () {
      final snapshot = MediaSessionsSnapshot(
        access: MediaAccess.granted,
        sessions: [
          session('paused', status: MediaPlaybackStatus.paused),
          session('playing'),
        ],
      );
      expect(snapshot.primary?.id, 'playing');
    });

    test('falls back to the first session with a track', () {
      final snapshot = MediaSessionsSnapshot(
        access: MediaAccess.granted,
        sessions: [
          session('empty', status: MediaPlaybackStatus.paused, title: null),
          session('track', status: MediaPlaybackStatus.paused),
        ],
      );
      expect(snapshot.primary?.id, 'track');
      expect(const MediaSessionsSnapshot(access: MediaAccess.granted).primary, isNull);
    });
  });

  test('audio level, silence and adjustability', () {
    const audio = AudioStatus(volume: 5, maxVolume: 15, minVolume: 0);
    expect(audio.percent, 33);
    expect(audio.isSilent, isFalse);
    expect(audio.copyWith(muted: true).isSilent, isTrue);
    expect(const AudioStatus(volume: 0, maxVolume: 15).isSilent, isTrue);
    expect(const AudioStatus(volume: 5, maxVolume: 15, fixed: true).adjustable, isFalse);
    expect(const AudioStatus(volume: 0, maxVolume: 0).level, 0);
  });

  test('inventory picks the first installed radio app and lists the rest', () {
    const inventory = MediaAppInventory([
      MediaApp(packageName: 'com.caf.fmradio', label: 'Radio B'),
      MediaApp(packageName: 'com.android.car.radio', label: 'Radio A'),
      MediaApp(packageName: 'z.podcasts', label: 'zeta Podcasts'),
      MediaApp(packageName: 'a.books', label: 'Audiobooks'),
      MediaApp(packageName: 'hidden', label: 'Service only', launchable: false),
      MediaApp(packageName: MediaCatalog.spotify, label: 'Spotify'),
    ]);
    // AAOS radio comes first in the catalog order.
    expect(inventory.fmRadio?.label, 'Radio A');
    expect(inventory.spotify?.label, 'Spotify');
    expect(inventory.youtubeMusic, isNull);
    expect(inventory.others.map((a) => a.label), ['Audiobooks', 'zeta Podcasts']);
  });

  group('RecentTrack', () {
    test('JSON round trip', () {
      final track = RecentTrack(
        title: 'Song',
        artist: 'Artist',
        album: 'Album',
        packageName: MediaCatalog.spotify,
        appName: 'Spotify',
        mediaId: 'id:1',
        playedAt: DateTime.utc(2026, 12, 12, 9, 30),
      );
      expect(RecentTrack.fromJson(track.toJson()), track);
      expect(track.toJson().containsKey('artist'), isTrue);
    });

    test('optional fields are omitted, required ones enforced', () {
      final track = RecentTrack(
        title: 'Song',
        packageName: 'p',
        appName: 'P',
        playedAt: DateTime.utc(2026),
      );
      expect(track.toJson().containsKey('artist'), isFalse);
      expect(() => RecentTrack.fromJson({'title': 'x'}), throwsFormatException);
    });

    test('shares its identity with the session that produced it', () {
      final playing = session('s', package: MediaCatalog.spotify);
      expect(RecentTrack.fromSession(playing, t0).trackKey, playing.trackKey);
    });
  });

  group('MediaFormat', () {
    test('playback time', () {
      expect(MediaFormat.playbackTime(const Duration(seconds: 7)), '0:07');
      expect(MediaFormat.playbackTime(const Duration(minutes: 3, seconds: 7)), '3:07');
      expect(
        MediaFormat.playbackTime(const Duration(hours: 1, minutes: 2, seconds: 45)),
        '1:02:45',
      );
    });

    test('time ago', () {
      final now = DateTime(2026, 12, 12, 18);
      expect(MediaFormat.timeAgo(now.subtract(const Duration(seconds: 20)), now), 'Just now');
      expect(MediaFormat.timeAgo(now.subtract(const Duration(minutes: 5)), now), '5 min ago');
      expect(MediaFormat.timeAgo(now.subtract(const Duration(hours: 3)), now), '3 h ago');
      expect(MediaFormat.timeAgo(DateTime(2026, 12, 11, 23), now), 'Yesterday');
      expect(MediaFormat.timeAgo(DateTime(2026, 12, 8), now), '4 days ago');
      expect(MediaFormat.timeAgo(DateTime(2026, 11, 2), now), '2 Nov');
    });
  });
}
