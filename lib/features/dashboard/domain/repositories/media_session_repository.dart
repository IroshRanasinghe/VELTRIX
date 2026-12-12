import '../entities/now_playing.dart';

/// The system's active media session (whatever app is playing).
abstract interface class MediaSessionRepository {
  /// The current session, or `null` when nothing is playing.
  Stream<NowPlaying?> watch();

  Future<void> togglePlayPause();
  Future<void> skipNext();
  Future<void> skipPrevious();
}
