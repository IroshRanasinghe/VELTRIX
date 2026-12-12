import 'dart:typed_data';

import '../entities/media_session.dart';
import '../entities/recent_track.dart';

/// What happened when the user asked to replay a track from history.
enum ReplayOutcome {
  /// The source app was asked to play it. The app decides; the result shows
  /// up as real session state.
  requested,

  /// The app can't be asked for a specific track, so it was opened instead.
  opened,

  /// The app is not installed (or can't be opened).
  unavailable,
}

/// Every app's media session on the device (Android `MediaSessionManager`).
abstract interface class MediaSessionRepository {
  /// Current sessions. New listeners get the latest snapshot first.
  Stream<MediaSessionsSnapshot> watch();

  /// Re-checks access and re-reads sessions (e.g. after returning from Settings).
  Future<void> refresh();

  /// Opens the system screen that grants notification access.
  Future<bool> openAccessSettings();

  /// Sends [command] to the app owning [sessionId]. [position] is required
  /// for [MediaCommand.seek]. Returns false when the session is gone.
  Future<bool> send(String sessionId, MediaCommand command, {Duration? position});

  /// Triggers one of the session's [MediaSession.customActions].
  Future<bool> sendCustomAction(String sessionId, MediaCustomAction action);

  /// Sets the track's rating (heart or thumb up) through the app.
  Future<bool> setLiked(String sessionId, {required bool liked});

  /// Artwork bytes for [MediaSession.artworkId], or `null` when evicted.
  Future<Uint8List?> artwork(String artworkId);

  /// Asks the track's source app to play it again.
  Future<ReplayOutcome> replay(RecentTrack track);
}
