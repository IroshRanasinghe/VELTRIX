import 'dart:async';
import 'dart:typed_data';

import '../../domain/entities/media_session.dart';
import '../../domain/entities/recent_track.dart';
import '../../domain/repositories/media_session_repository.dart';

/// Development-only media session, used when `AppConfig.useDemoData` is on.
/// Responds to transport commands so the controls can be exercised on an
/// emulator or desktop. The UI marks it with a DEMO DATA badge.
class DemoMediaSessionRepository implements MediaSessionRepository {
  DemoMediaSessionRepository() {
    _capturedAt = DateTime.now();
  }

  static const _sessionId = 'veltrix-demo';
  static const _tracks = [
    ('Demo Track One', 'VELTRIX Demo', Duration(minutes: 3, seconds: 42)),
    ('Demo Track Two', 'VELTRIX Demo', Duration(minutes: 4, seconds: 8)),
    ('Demo Track Three', 'VELTRIX Demo', Duration(minutes: 2, seconds: 55)),
  ];

  final _changes = StreamController<MediaSessionsSnapshot>.broadcast();
  int _track = 0;
  bool _playing = true;
  Duration _position = const Duration(seconds: 48);
  late DateTime _capturedAt;

  MediaSessionsSnapshot get _snapshot {
    final (title, artist, duration) = _tracks[_track];
    return MediaSessionsSnapshot(
      access: MediaAccess.granted,
      sessions: [
        MediaSession(
          id: _sessionId,
          packageName: 'dev.veltrix.demo',
          appName: 'Demo player',
          status: _playing ? MediaPlaybackStatus.playing : MediaPlaybackStatus.paused,
          title: title,
          artist: artist,
          duration: duration,
          position: PlaybackPosition(
            position: _position,
            capturedAt: _capturedAt,
            advancing: _playing,
          ),
          controls: const {
            MediaControl.play,
            MediaControl.pause,
            MediaControl.next,
            MediaControl.previous,
            MediaControl.seek,
          },
        ),
      ],
    );
  }

  @override
  Stream<MediaSessionsSnapshot> watch() async* {
    yield _snapshot;
    yield* _changes.stream;
  }

  @override
  Future<void> refresh() async => _changes.add(_snapshot);

  @override
  Future<bool> openAccessSettings() async => false;

  @override
  Future<bool> send(String sessionId, MediaCommand command, {Duration? position}) async {
    final now = DateTime.now();
    final (_, _, duration) = _tracks[_track];
    final current = PlaybackPosition(
      position: _position,
      capturedAt: _capturedAt,
      advancing: _playing,
    ).at(now, duration: duration);
    switch (command) {
      case MediaCommand.play:
        _playing = true;
        _position = current;
      case MediaCommand.pause || MediaCommand.stop:
        _playing = false;
        _position = current;
      case MediaCommand.next:
        _track = (_track + 1) % _tracks.length;
        _position = Duration.zero;
      case MediaCommand.previous:
        _track = (_track - 1 + _tracks.length) % _tracks.length;
        _position = Duration.zero;
      case MediaCommand.seek:
        _position = position ?? current;
    }
    _capturedAt = now;
    _changes.add(_snapshot);
    return true;
  }

  @override
  Future<bool> sendCustomAction(String sessionId, MediaCustomAction action) async => false;

  @override
  Future<bool> setLiked(String sessionId, {required bool liked}) async => false;

  @override
  Future<Uint8List?> artwork(String artworkId) async => null;

  @override
  Future<ReplayOutcome> replay(RecentTrack track) async => ReplayOutcome.unavailable;
}
