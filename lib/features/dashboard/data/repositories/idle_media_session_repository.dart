import 'package:injectable/injectable.dart';

import '../../domain/entities/now_playing.dart';
import '../../domain/repositories/media_session_repository.dart';

/// Reports no active session. Reading other apps' playback needs native
/// integration (Android `MediaSessionManager` with notification access),
/// which arrives with the `media` module; it replaces this binding.
@LazySingleton(as: MediaSessionRepository)
class IdleMediaSessionRepository implements MediaSessionRepository {
  const IdleMediaSessionRepository();

  @override
  Stream<NowPlaying?> watch() => Stream.value(null);

  @override
  Future<void> togglePlayPause() async {}

  @override
  Future<void> skipNext() async {}

  @override
  Future<void> skipPrevious() async {}
}
