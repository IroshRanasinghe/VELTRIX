import 'dart:async';
import 'dart:typed_data';

import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/media/domain/entities/audio_status.dart';
import 'package:veltrix/features/media/domain/entities/media_app.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/media/domain/entities/recent_track.dart';
import 'package:veltrix/features/media/domain/media_catalog.dart';
import 'package:veltrix/features/media/domain/repositories/audio_repository.dart';
import 'package:veltrix/features/media/domain/repositories/media_apps_repository.dart';
import 'package:veltrix/features/media/domain/repositories/media_preferences_repository.dart';
import 'package:veltrix/features/media/domain/repositories/media_session_repository.dart';
import 'package:veltrix/features/media/domain/repositories/recent_tracks_repository.dart';

/// Scriptable media sessions: push snapshots with [emit], inspect [commands].
class FakeMediaSessionRepository implements MediaSessionRepository {
  FakeMediaSessionRepository([MediaSessionsSnapshot? initial])
    : _snapshot = initial ?? const MediaSessionsSnapshot(access: MediaAccess.granted);

  MediaSessionsSnapshot _snapshot;
  final _changes = StreamController<MediaSessionsSnapshot>.broadcast();
  final List<(String, MediaCommand, Duration?)> commands = [];
  final List<RecentTrack> replayed = [];
  final List<(String, String)> customActions = [];
  final List<(String, bool)> ratings = [];
  final Map<String, Uint8List> artworkBytes = {};
  ReplayOutcome replayOutcome = ReplayOutcome.requested;
  int refreshes = 0;
  int accessRequests = 0;
  int artworkRequests = 0;

  void emit(MediaSessionsSnapshot snapshot) {
    _snapshot = snapshot;
    _changes.add(snapshot);
  }

  @override
  Stream<MediaSessionsSnapshot> watch() {
    late final StreamController<MediaSessionsSnapshot> controller;
    StreamSubscription<MediaSessionsSnapshot>? changes;
    controller = StreamController(
      onListen: () {
        controller.add(_snapshot);
        changes = _changes.stream.listen(controller.add);
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<bool> openAccessSettings() async {
    accessRequests++;
    return true;
  }

  @override
  Future<bool> send(String sessionId, MediaCommand command, {Duration? position}) async {
    commands.add((sessionId, command, position));
    return true;
  }

  @override
  Future<bool> sendCustomAction(String sessionId, MediaCustomAction action) async {
    customActions.add((sessionId, action.action));
    return true;
  }

  @override
  Future<bool> setLiked(String sessionId, {required bool liked}) async {
    ratings.add((sessionId, liked));
    return true;
  }

  @override
  Future<Uint8List?> artwork(String artworkId) async {
    artworkRequests++;
    return artworkBytes[artworkId];
  }

  @override
  Future<ReplayOutcome> replay(RecentTrack track) async {
    replayed.add(track);
    return replayOutcome;
  }
}

class FakeAudioRepository implements AudioRepository {
  FakeAudioRepository([this.status = sampleAudio]);

  AudioStatus? status;
  bool accept = true;
  final List<int> volumes = [];
  final List<bool> mutes = [];
  final _changes = StreamController<AudioStatus?>.broadcast();

  void emit(AudioStatus? value) {
    status = value;
    _changes.add(value);
  }

  @override
  Stream<AudioStatus?> watch() {
    late final StreamController<AudioStatus?> controller;
    StreamSubscription<AudioStatus?>? changes;
    controller = StreamController(
      onListen: () {
        controller.add(status);
        changes = _changes.stream.listen(controller.add);
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<bool> setVolume(int volume) async {
    volumes.add(volume);
    if (accept && status != null) emit(status!.copyWith(volume: volume));
    return accept;
  }

  @override
  Future<bool> setMuted({required bool muted}) async {
    mutes.add(muted);
    if (accept && status != null) emit(status!.copyWith(muted: muted));
    return accept;
  }
}

class FakeMediaAppsRepository implements MediaAppsRepository {
  FakeMediaAppsRepository({this.isSupported = true, this.inventory = sampleApps});

  @override
  final bool isSupported;
  MediaAppInventory inventory;
  final List<String> launched = [];
  final List<String> storePages = [];
  int bluetoothSettings = 0;

  @override
  Future<Result<MediaAppInventory>> installed() async =>
      isSupported ? Success(inventory) : const Success(MediaAppInventory.empty);

  @override
  Future<bool> launch(String packageName) async {
    launched.add(packageName);
    return inventory.find(packageName) != null;
  }

  @override
  Future<bool> openStore(String packageName) async {
    storePages.add(packageName);
    return true;
  }

  @override
  Future<bool> openBluetoothSettings() async {
    bluetoothSettings++;
    return true;
  }
}

class FakeRecentTracksRepository implements RecentTracksRepository {
  FakeRecentTracksRepository([List<RecentTrack> tracks = const []]) : tracks = [...tracks];

  final List<RecentTrack> tracks;
  bool failWrites = false;
  final _changes = StreamController<List<RecentTrack>>.broadcast();

  @override
  Stream<List<RecentTrack>> watch() {
    late final StreamController<List<RecentTrack>> controller;
    StreamSubscription<List<RecentTrack>>? changes;
    controller = StreamController(
      onListen: () {
        controller.add(List.of(tracks));
        changes = _changes.stream.listen(controller.add);
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<Result<void>> record(RecentTrack track) async {
    tracks
      ..removeWhere((t) => t.trackKey == track.trackKey)
      ..insert(0, track);
    _changes.add(List.of(tracks));
    return failWrites ? const Failed(StorageFailure()) : const Success(null);
  }

  @override
  Future<Result<void>> clear() async {
    tracks.clear();
    _changes.add(const []);
    return const Success(null);
  }
}

/// Playing for 1:20 of 4:00, anchored at first use.
final sampleSession = MediaSession(
  id: 'spotify#1',
  packageName: MediaCatalog.spotify,
  appName: 'Spotify',
  status: MediaPlaybackStatus.playing,
  title: 'Midnight Drive (Extended Mix)',
  artist: 'Neon Avenue',
  album: 'Night Lines',
  mediaId: 'spotify:track:1',
  duration: const Duration(minutes: 4),
  position: PlaybackPosition(
    position: const Duration(minutes: 1, seconds: 20),
    capturedAt: DateTime.now(),
    advancing: true,
  ),
  controls: MediaControl.values.toSet(),
);

final samplePlaying = MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [sampleSession]);

const sampleAudio = AudioStatus(volume: 9, maxVolume: 15);

const sampleApps = MediaAppInventory([
  MediaApp(packageName: MediaCatalog.spotify, label: 'Spotify'),
  MediaApp(packageName: 'com.caf.fmradio', label: 'FM Radio'),
  MediaApp(packageName: 'au.com.shiftyjelly.pocketcasts', label: 'Pocket Casts'),
]);

RecentTrack recentTrack(String title, {String package = MediaCatalog.spotify, DateTime? at}) =>
    RecentTrack(
      title: title,
      artist: 'Artist',
      packageName: package,
      appName: package == MediaCatalog.spotify ? 'Spotify' : 'Radio',
      playedAt: at ?? DateTime(2026, 12, 12, 9),
    );

class FakeMediaPreferencesRepository implements MediaPreferencesRepository {
  FakeMediaPreferencesRepository([this.preferredPlayer]);

  @override
  String? preferredPlayer;

  @override
  Future<Result<void>> setPreferredPlayer(String? packageName) async {
    preferredPlayer = packageName;
    return const Success(null);
  }
}
