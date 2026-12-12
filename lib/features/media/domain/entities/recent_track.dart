import 'package:equatable/equatable.dart';

import '../media_catalog.dart';
import 'media_session.dart';

/// A track the user actually listened to, recorded from a real session.
final class RecentTrack extends Equatable {
  const RecentTrack({
    required this.title,
    required this.packageName,
    required this.appName,
    required this.playedAt,
    this.artist,
    this.album,
    this.mediaId,
  });

  factory RecentTrack.fromSession(MediaSession session, DateTime playedAt) => RecentTrack(
    title: session.title!,
    artist: session.artist,
    album: session.album,
    packageName: session.packageName,
    appName: session.appName,
    mediaId: session.mediaId,
    playedAt: playedAt,
  );

  /// Throws [FormatException] when a required field is missing.
  factory RecentTrack.fromJson(Map<String, Object?> json) {
    final title = json['title'];
    final packageName = json['package'];
    final playedAt = DateTime.tryParse(json['playedAt'] as String? ?? '');
    if (title is! String || packageName is! String || playedAt == null) {
      throw const FormatException('Incomplete recent track');
    }
    return RecentTrack(
      title: title,
      packageName: packageName,
      appName: json['appName'] as String? ?? packageName,
      artist: json['artist'] as String?,
      album: json['album'] as String?,
      mediaId: json['mediaId'] as String?,
      playedAt: playedAt,
    );
  }

  final String title;
  final String? artist;
  final String? album;
  final String packageName;
  final String appName;

  /// The source app's id for the item; lets the app replay it exactly.
  final String? mediaId;
  final DateTime playedAt;

  MediaSourceKind get sourceKind => MediaCatalog.kindOf(packageName);

  /// Same identity as [MediaSession.trackKey].
  String get trackKey => '$packageName|$title|${artist ?? ''}';

  Map<String, Object?> toJson() => {
    'title': title,
    'artist': ?artist,
    'album': ?album,
    'package': packageName,
    'appName': appName,
    'mediaId': ?mediaId,
    'playedAt': playedAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [title, artist, album, packageName, appName, mediaId, playedAt];
}
