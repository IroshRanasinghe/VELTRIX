import 'dart:async';

import 'package:injectable/injectable.dart';

import '../entities/media_session.dart';
import '../entities/recent_track.dart';
import '../repositories/media_session_repository.dart';
import '../repositories/recent_tracks_repository.dart';

/// Builds "Recently played" from real playback: a track is recorded once it
/// has played for [threshold] without changing, so skipped tracks don't
/// fill the history. Runs app-wide (started in bootstrap), so music played
/// while another screen or app is in front is still recorded.
@lazySingleton
class ListeningHistoryRecorder {
  ListeningHistoryRecorder(
    this._sessions,
    this._history, {
    @ignoreParam Duration threshold = const Duration(seconds: 10),
    @ignoreParam DateTime Function()? now,
  }) : _threshold = threshold,
       _now = now ?? DateTime.now;

  final MediaSessionRepository _sessions;
  final RecentTracksRepository _history;
  final Duration _threshold;
  final DateTime Function() _now;

  StreamSubscription<MediaSessionsSnapshot>? _subscription;
  MediaSessionsSnapshot? _latest;

  /// Per package: the track waiting to reach the threshold.
  final Map<String, ({String key, Timer timer})> _pending = {};

  /// Per package: the last track recorded, so a long track isn't re-recorded
  /// every time its session updates.
  final Map<String, String> _lastRecorded = {};

  void start() => _subscription ??= _sessions.watch().listen(_onSnapshot, onError: (Object _) {});

  void _onSnapshot(MediaSessionsSnapshot snapshot) {
    _latest = snapshot;
    final playing = <String, MediaSession>{
      for (final session in snapshot.sessions)
        if (session.isPlaying && session.trackKey != null) session.packageName: session,
    };

    // Paused, stopped, changed or gone: the countdown starts again next time.
    _pending.removeWhere((package, pending) {
      final keep = playing[package]?.trackKey == pending.key;
      if (!keep) pending.timer.cancel();
      return !keep;
    });

    for (final MapEntry(key: package, value: session) in playing.entries) {
      final key = session.trackKey!;
      if (_lastRecorded[package] == key || _pending.containsKey(package)) continue;
      _pending[package] = (key: key, timer: Timer(_threshold, () => _commit(package, key)));
    }
  }

  Future<void> _commit(String package, String key) async {
    _pending.remove(package);
    final session = _latest?.sessions
        .where((s) => s.packageName == package && s.trackKey == key && s.isPlaying)
        .firstOrNull;
    if (session == null) return;
    _lastRecorded[package] = key;
    await _history.record(RecentTrack.fromSession(session, _now()));
  }

  @disposeMethod
  Future<void> dispose() async {
    for (final pending in _pending.values) {
      pending.timer.cancel();
    }
    _pending.clear();
    await _subscription?.cancel();
    _subscription = null;
  }
}
