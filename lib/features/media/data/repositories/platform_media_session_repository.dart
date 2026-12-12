import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/shared_latest_stream.dart';
import '../../domain/entities/media_session.dart';
import '../../domain/entities/recent_track.dart';
import '../../domain/repositories/media_session_repository.dart';
import '../datasources/media_platform_channel.dart';

/// Media sessions from Android's `MediaSessionManager`, through
/// [MediaPlatformChannel]. Elsewhere it reports [MediaAccess.unsupported]:
/// iOS and desktop don't let an app read or control other apps' playback.
@LazySingleton(as: MediaSessionRepository)
class PlatformMediaSessionRepository implements MediaSessionRepository {
  PlatformMediaSessionRepository(this._channel, PlatformCapabilities capabilities, this._logger)
    : _supported = capabilities.canControlMediaSessions;

  final MediaPlatformChannel _channel;
  final AppLogger _logger;
  final bool _supported;

  late final SharedLatestStream<MediaSessionsSnapshot> _sessions = SharedLatestStream(
    () => _channel.sessions().map(
      (event) => MediaPlatformChannel.parseSnapshot(event, DateTime.now()),
    ),
  );

  /// Recently shown artwork; the platform keeps a larger cache behind it.
  final _artwork = <String, Uint8List>{}; // insertion-ordered: LRU
  final _artworkRequests = <String, Future<Uint8List?>>{};
  static const _artworkCacheSize = 12;

  @override
  Stream<MediaSessionsSnapshot> watch() =>
      _supported ? _sessions.stream() : Stream.value(MediaSessionsSnapshot.unsupported);

  @override
  Future<void> refresh() async {
    if (!_supported) return;
    await _guard('refresh', _channel.refresh, null);
  }

  @override
  Future<bool> openAccessSettings() async =>
      _supported &&
      await _guard('open access settings', _channel.openNotificationAccessSettings, false);

  @override
  Future<bool> send(String sessionId, MediaCommand command, {Duration? position}) async {
    if (!_supported) return false;
    if (command == MediaCommand.seek && position == null) {
      throw ArgumentError.notNull('position');
    }
    return _guard(
      'send ${command.name}',
      () => _channel.command(sessionId, command.name, positionMs: position?.inMilliseconds),
      false,
    );
  }

  @override
  Future<bool> sendCustomAction(String sessionId, MediaCustomAction action) async {
    if (!_supported) return false;
    return _guard(
      'send custom action',
      () => _channel.command(sessionId, 'custom', customAction: action.action),
      false,
    );
  }

  @override
  Future<bool> setLiked(String sessionId, {required bool liked}) async {
    if (!_supported) return false;
    return _guard('rate', () => _channel.command(sessionId, 'rate', liked: liked), false);
  }

  @override
  Future<Uint8List?> artwork(String artworkId) {
    final cached = _artwork.remove(artworkId);
    if (cached != null) {
      _artwork[artworkId] = cached; // most recently used goes last
      // Already complete, so cached art paints in the first frame.
      return SynchronousFuture(cached);
    }
    if (!_supported) return Future.value();
    return _artworkRequests[artworkId] ??=
        _guard<Uint8List?>('load artwork', () => _channel.artwork(artworkId), null).then((bytes) {
          _artworkRequests.remove(artworkId);
          if (bytes != null && bytes.isNotEmpty) {
            _artwork[artworkId] = bytes;
            while (_artwork.length > _artworkCacheSize) {
              _artwork.remove(_artwork.keys.first);
            }
          }
          return bytes;
        });
  }

  @override
  Future<ReplayOutcome> replay(RecentTrack track) async {
    if (!_supported) return ReplayOutcome.unavailable;
    final outcome = await _guard(
      'replay',
      () => _channel.playRecent(
        packageName: track.packageName,
        title: track.title,
        artist: track.artist,
        mediaId: track.mediaId,
      ),
      null,
    );
    return ReplayOutcome.values.asNameMap()[outcome] ?? ReplayOutcome.unavailable;
  }

  Future<T> _guard<T>(String action, Future<T> Function() call, T fallback) async {
    try {
      return await call();
    } on AppException catch (e) {
      _logger.warning('Media: could not $action', e);
      return fallback;
    }
  }
}
