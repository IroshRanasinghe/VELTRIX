import 'package:equatable/equatable.dart';

/// The active media session, as shown by the dashboard mini player.
final class NowPlaying extends Equatable {
  const NowPlaying({
    required this.title,
    required this.isPlaying,
    this.artist,
    this.source,
    this.position,
    this.duration,
  });

  final String title;
  final String? artist;

  /// Player app or source name, e.g. "Spotify" or "FM 98.1".
  final String? source;
  final bool isPlaying;
  final Duration? position;
  final Duration? duration;

  /// Playback progress 0–1, or `null` for live/unknown-length media.
  double? get progress {
    final total = duration?.inMilliseconds ?? 0;
    final current = position?.inMilliseconds;
    if (total <= 0 || current == null) return null;
    return (current / total).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [title, artist, source, isPlaying, position, duration];
}
