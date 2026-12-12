import 'package:equatable/equatable.dart';

import '../media_catalog.dart';

/// Playback state as reported by the app that owns the session.
enum MediaPlaybackStatus {
  none,
  stopped,
  paused,
  playing,
  buffering,
  connecting,
  skipping,
  error;

  static MediaPlaybackStatus parse(String? name) => values.asNameMap()[name] ?? none;

  /// Audio is playing or about to: the primary button should offer Pause.
  bool get isActive => switch (this) {
    playing || buffering || connecting || skipping => true,
    none || stopped || paused || error => false,
  };
}

/// What the owning app says it accepts. Controls it does not list are shown
/// disabled rather than sent and silently ignored.
enum MediaControl {
  play,
  pause,
  next,
  previous,
  seek,
  stop,
  playFromMediaId,
  playFromSearch,

  /// The app accepts a user rating (see [MediaSession.ratingType]).
  setRating,
}

/// How an app lets the user rate the current track.
enum MediaRatingType {
  none,
  heart,
  thumb;

  static MediaRatingType parse(String? name) => values.asNameMap()[name] ?? none;
}

/// An app-specific action the session advertises (shuffle, like, ...).
final class MediaCustomAction extends Equatable {
  const MediaCustomAction({required this.action, required this.name});

  /// Opaque id the app expects back.
  final String action;

  /// The app's own label, e.g. "Shuffle" or "Remove from Liked songs".
  final String name;

  bool _matches(RegExp pattern) => pattern.hasMatch(action) || pattern.hasMatch(name);

  @override
  List<Object?> get props => [action, name];
}

/// Transport commands the Media Center can send to a session.
enum MediaCommand { play, pause, next, previous, seek, stop }

/// A playback position reported by the platform at [capturedAt]. While
/// playing, the current position is extrapolated from it instead of polling.
final class PlaybackPosition extends Equatable {
  const PlaybackPosition({
    required this.position,
    required this.capturedAt,
    this.speed = 1,
    this.advancing = false,
  });

  final Duration position;
  final DateTime capturedAt;
  final double speed;

  /// Whether the position moves with time (the session is playing).
  final bool advancing;

  /// Position at [now], clamped to `0..duration`.
  Duration at(DateTime now, {Duration? duration}) {
    var value = position;
    if (advancing && speed != 0) {
      final elapsed = now.difference(capturedAt);
      if (elapsed > Duration.zero) value += elapsed * speed;
    }
    if (value < Duration.zero) return Duration.zero;
    if (duration != null && value > duration) return duration;
    return value;
  }

  @override
  List<Object?> get props => [position, capturedAt, speed, advancing];
}

/// One app's media session: what it plays, its state and what it accepts.
final class MediaSession extends Equatable {
  const MediaSession({
    required this.id,
    required this.packageName,
    required this.appName,
    required this.status,
    this.title,
    this.artist,
    this.album,
    this.mediaId,
    this.duration,
    this.position,
    this.controls = const {},
    this.artworkId,
    this.artworkUrl,
    this.errorMessage,
    this.customActions = const [],
    this.ratingType = MediaRatingType.none,
    this.liked,
  });

  /// Platform session id; stable while the session lives.
  final String id;
  final String packageName;
  final String appName;
  final MediaPlaybackStatus status;
  final String? title;
  final String? artist;
  final String? album;

  /// The app's own id for the item, used to replay it from history.
  final String? mediaId;

  /// `null` for live streams and radio, which have no length.
  final Duration? duration;
  final PlaybackPosition? position;
  final Set<MediaControl> controls;

  /// Key for artwork bytes held by the platform (see `MediaSessionRepository.artwork`).
  final String? artworkId;

  /// Remote artwork, when the app only provides a web URL.
  final String? artworkUrl;
  final String? errorMessage;

  /// App-specific actions, in the app's order.
  final List<MediaCustomAction> customActions;
  final MediaRatingType ratingType;

  /// The user's rating of the track, when the app publishes it.
  final bool? liked;

  MediaSourceKind get sourceKind => MediaCatalog.kindOf(packageName);
  bool get isPlaying => status.isActive;
  bool get hasTrack => title != null;
  bool get isLive => duration == null;
  bool get hasArtwork => artworkId != null || artworkUrl != null;

  bool can(MediaControl control) => controls.contains(control);

  /// The primary button's action (Pause while playing, otherwise Play) is accepted.
  bool get canTogglePlayback => isPlaying ? can(MediaControl.pause) : can(MediaControl.play);

  bool get canSeek => can(MediaControl.seek) && duration != null && position != null;

  static final _shufflePattern = RegExp('shuffle', caseSensitive: false);
  static final _likePattern = RegExp(r'like|thumb.?up|favou?rite|heart|love', caseSensitive: false);
  static final _dislikePattern = RegExp(r'dislike|thumb.?down', caseSensitive: false);
  static final _undoPattern = RegExp(r'unlike|remove|undo|liked', caseSensitive: false);

  /// The app's own shuffle action, if it offers one.
  MediaCustomAction? get shuffleAction {
    for (final action in customActions) {
      if (action._matches(_shufflePattern)) return action;
    }
    return null;
  }

  /// The app's own "like" action, if it offers one (never "dislike").
  MediaCustomAction? get likeAction {
    for (final action in customActions) {
      if (action._matches(_likePattern) && !action._matches(_dislikePattern)) return action;
    }
    return null;
  }

  /// Like goes through the app's custom action first, else its rating.
  bool get canLike =>
      likeAction != null || (can(MediaControl.setRating) && ratingType != MediaRatingType.none);

  /// Whether the track reads as liked: the published rating, else an action
  /// labelled as undoing a like ("Remove from Liked songs").
  bool get isLiked => liked ?? (likeAction?._matches(_undoPattern) ?? false);

  Duration? positionAt(DateTime now) => position?.at(now, duration: duration);

  /// 0–1, or `null` when the length or position is unknown.
  double? progressAt(DateTime now) {
    final total = duration?.inMilliseconds ?? 0;
    final current = positionAt(now)?.inMilliseconds;
    if (total <= 0 || current == null) return null;
    return (current / total).clamp(0.0, 1.0);
  }

  /// Identifies the track (not the session) for listening history.
  String? get trackKey => title == null ? null : '$packageName|$title|${artist ?? ''}';

  @override
  List<Object?> get props => [
    id,
    packageName,
    appName,
    status,
    title,
    artist,
    album,
    mediaId,
    duration,
    position,
    controls,
    artworkId,
    artworkUrl,
    errorMessage,
    customActions,
    ratingType,
    liked,
  ];
}

/// Whether VELTRIX may read other apps' media sessions.
enum MediaAccess {
  granted,

  /// Android needs notification access before it shares media sessions.
  needsPermission,

  /// The platform does not let apps read other apps' playback (iOS, desktop).
  unsupported,
}

/// Every active session, in the platform's priority order.
final class MediaSessionsSnapshot extends Equatable {
  const MediaSessionsSnapshot({required this.access, this.sessions = const []});

  static const unsupported = MediaSessionsSnapshot(access: MediaAccess.unsupported);

  final MediaAccess access;
  final List<MediaSession> sessions;

  /// The session to show by default: the first one playing, else the most
  /// recently active one that has a track.
  MediaSession? get primary {
    for (final session in sessions) {
      if (session.isPlaying) return session;
    }
    for (final session in sessions) {
      if (session.hasTrack) return session;
    }
    return sessions.isEmpty ? null : sessions.first;
  }

  @override
  List<Object?> get props => [access, sessions];
}
