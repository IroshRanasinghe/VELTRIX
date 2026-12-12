import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/media_session.dart';
import '../../domain/repositories/media_session_repository.dart';

final class MediaPlayerState extends Equatable {
  const MediaPlayerState({this.access, this.sessions = const [], this.selectedId});

  /// `null` until the platform has answered.
  final MediaAccess? access;
  final List<MediaSession> sessions;

  /// Session the user picked; `null` follows whatever plays.
  final String? selectedId;

  bool get loading => access == null;

  /// The session on screen: the user's pick, else the one playing.
  MediaSession? get current {
    if (selectedId != null) {
      for (final session in sessions) {
        if (session.id == selectedId) return session;
      }
    }
    return MediaSessionsSnapshot(access: access ?? MediaAccess.granted, sessions: sessions).primary;
  }

  /// Sessions worth offering in the source switcher.
  List<MediaSession> get switchable => [
    for (final session in sessions)
      if (session.hasTrack) session,
  ];

  MediaPlayerState copyWith({
    MediaAccess? access,
    List<MediaSession>? sessions,
    String? Function()? selectedId,
  }) => MediaPlayerState(
    access: access ?? this.access,
    sessions: sessions ?? this.sessions,
    selectedId: selectedId == null ? this.selectedId : selectedId(),
  );

  @override
  List<Object?> get props => [access, sessions, selectedId];
}

/// The device's media sessions and transport control of the one on screen.
///
/// State only ever comes from the platform: pressing Play sends the command
/// and the button changes when the app reports that it is playing.
@injectable
class MediaPlayerCubit extends Cubit<MediaPlayerState> {
  MediaPlayerCubit(this._repository) : super(const MediaPlayerState());

  final MediaSessionRepository _repository;
  StreamSubscription<MediaSessionsSnapshot>? _subscription;

  void start() => _subscription ??= _repository.watch().listen(
    _onSnapshot,
    // A broken channel reads as "nothing playing", never as stale state.
    onError: (Object _) => emit(state.copyWith(sessions: const [])),
  );

  void _onSnapshot(MediaSessionsSnapshot snapshot) {
    var selectedId = state.selectedId;
    if (selectedId != null) {
      final stillThere = snapshot.sessions.any((s) => s.id == selectedId);
      // Another app starting playback takes over the screen, like the
      // system media controls do.
      final takenOver = snapshot.sessions.any(
        (s) => s.id != selectedId && s.isPlaying && !_wasPlaying(s.id),
      );
      if (!stillThere || takenOver) selectedId = null;
    }
    emit(
      MediaPlayerState(
        access: snapshot.access,
        sessions: snapshot.sessions,
        selectedId: selectedId,
      ),
    );
  }

  bool _wasPlaying(String id) => state.sessions.any((s) => s.id == id && s.isPlaying);

  void select(String sessionId) => emit(state.copyWith(selectedId: () => sessionId));

  /// Artwork bytes for [MediaSession.artworkId] (cached by the repository).
  Future<Uint8List?> artwork(String artworkId) => _repository.artwork(artworkId);

  Future<void> refresh() => _repository.refresh();
  Future<bool> openAccessSettings() => _repository.openAccessSettings();

  Future<bool> togglePlayPause() {
    final session = state.current;
    if (session == null) return Future.value(false);
    return _send(session.isPlaying ? MediaCommand.pause : MediaCommand.play);
  }

  Future<bool> skipNext() => _send(MediaCommand.next);
  Future<bool> skipPrevious() => _send(MediaCommand.previous);

  Future<bool> seek(Duration position) => _send(MediaCommand.seek, position: position);

  /// Uses the app's own shuffle action; nothing happens if it has none.
  Future<bool> shuffle() {
    final session = state.current;
    final action = session?.shuffleAction;
    if (session == null || action == null) return Future.value(false);
    return _repository.sendCustomAction(session.id, action);
  }

  /// Likes (or un-likes) the track through the app's like action or rating.
  /// The heart changes only when the app reports the new state.
  Future<bool> toggleLike() {
    final session = state.current;
    if (session == null || !session.canLike) return Future.value(false);
    final action = session.likeAction;
    if (action != null) return _repository.sendCustomAction(session.id, action);
    return _repository.setLiked(session.id, liked: !session.isLiked);
  }

  /// Switches the player to the newest session of [packageName]. Returns
  /// false when that app has no session to show.
  bool showApp(String packageName) {
    for (final session in state.sessions) {
      if (session.packageName == packageName && (session.hasTrack || session.isPlaying)) {
        select(session.id);
        return true;
      }
    }
    return false;
  }

  Future<bool> _send(MediaCommand command, {Duration? position}) {
    final session = state.current;
    if (session == null) return Future.value(false);
    return _repository.send(session.id, command, position: position);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
