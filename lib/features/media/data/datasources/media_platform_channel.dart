import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/audio_status.dart';
import '../../domain/entities/media_app.dart';
import '../../domain/entities/media_session.dart';

/// Talks to `MediaCenterPlugin` (Android, Kotlin). Channel names and payload
/// keys must match `android/.../media/MediaCenterPlugin.kt`.
///
/// Throws [AppException] when a call fails. Only call this where
/// `PlatformCapabilities.canControlMediaSessions` is true.
@lazySingleton
class MediaPlatformChannel {
  const MediaPlatformChannel();

  static const channelName = 'com.iroshana.veltrix/media';
  static const methods = MethodChannel(channelName);
  static const sessionEvents = EventChannel('$channelName/sessions');
  static const audioEvents = EventChannel('$channelName/audio');

  /// Raw session snapshots; parse with [parseSnapshot]. Each call opens the
  /// native stream, so share it (see `SharedLatestStream`).
  Stream<Object?> sessions() => sessionEvents.receiveBroadcastStream();

  /// Raw audio status events; parse with [parseAudio].
  Stream<Object?> audio() => audioEvents.receiveBroadcastStream();

  Future<void> refresh() => _invoke<void>('refresh');

  Future<bool> openNotificationAccessSettings() async =>
      await _invoke<bool>('openNotificationAccessSettings') ?? false;

  Future<bool> command(
    String sessionId,
    String action, {
    int? positionMs,
    String? customAction,
    bool? liked,
  }) async =>
      await _invoke<bool>('command', {
        'sessionId': sessionId,
        'action': action,
        'positionMs': ?positionMs,
        'customAction': ?customAction,
        'liked': ?liked,
      }) ??
      false;

  Future<Uint8List?> artwork(String artworkId) =>
      _invoke<Uint8List>('artwork', {'artworkId': artworkId});

  /// Returns `requested`, `opened` or `unavailable`.
  Future<String?> playRecent({
    required String packageName,
    required String title,
    String? artist,
    String? mediaId,
  }) => _invoke<String>('playRecent', {
    'package': packageName,
    'title': title,
    'artist': ?artist,
    'mediaId': ?mediaId,
  });

  Future<bool> setVolume(int volume) async =>
      await _invoke<bool>('setVolume', {'volume': volume}) ?? false;

  Future<bool> setMuted({required bool muted}) async =>
      await _invoke<bool>('setMuted', {'muted': muted}) ?? false;

  Future<Object?> mediaApps(List<String> candidates) =>
      _invoke<Object?>('mediaApps', {'candidates': candidates});

  Future<bool> launchApp(String packageName) async =>
      await _invoke<bool>('launchApp', {'package': packageName}) ?? false;

  Future<bool> openStore(String packageName) async =>
      await _invoke<bool>('openStore', {'package': packageName}) ?? false;

  Future<bool> openBluetoothSettings() async =>
      await _invoke<bool>('openBluetoothSettings') ?? false;

  Future<T?> _invoke<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await methods.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      throw AppException(UnexpectedFailure(e.message ?? e.code), cause: e);
    } on MissingPluginException catch (e) {
      throw AppException(const UnexpectedFailure('Media integration unavailable'), cause: e);
    }
  }

  // region Parsing (static and pure, so it is unit-tested without a device)

  /// Parses a sessions event. [receivedAt] anchors position extrapolation.
  static MediaSessionsSnapshot parseSnapshot(Object? event, DateTime receivedAt) {
    final map = _map(event);
    if (map['access'] != 'granted') {
      return const MediaSessionsSnapshot(access: MediaAccess.needsPermission);
    }
    final sessions = [for (final raw in _list(map['sessions'])) ?parseSession(raw, receivedAt)];
    return MediaSessionsSnapshot(access: MediaAccess.granted, sessions: sessions);
  }

  /// `null` for malformed entries and for idle sessions with nothing to show
  /// (apps often keep a session open after playback has ended).
  static MediaSession? parseSession(Object? raw, DateTime receivedAt) {
    final map = _map(raw);
    final id = _string(map['id']);
    final packageName = _string(map['package']);
    if (id == null || packageName == null) return null;

    final status = MediaPlaybackStatus.parse(_string(map['status']));
    final title = _string(map['title']);
    if (title == null &&
        (status == MediaPlaybackStatus.none || status == MediaPlaybackStatus.stopped)) {
      return null;
    }

    final positionMs = _int(map['positionMs']);
    final durationMs = _int(map['durationMs']);
    final controls = <MediaControl>{
      for (final name in _list(map['actions'])) ?MediaControl.values.asNameMap()[name],
    };
    return MediaSession(
      id: id,
      packageName: packageName,
      appName: _string(map['appName']) ?? packageName,
      status: status,
      title: title,
      artist: _string(map['artist']),
      album: _string(map['album']),
      mediaId: _string(map['mediaId']),
      duration: durationMs != null && durationMs > 0 ? Duration(milliseconds: durationMs) : null,
      position: positionMs == null
          ? null
          : PlaybackPosition(
              position: Duration(milliseconds: positionMs),
              capturedAt: receivedAt,
              speed: _double(map['speed']) ?? 1,
              advancing: status == MediaPlaybackStatus.playing,
            ),
      controls: controls,
      artworkId: _string(map['artworkId']),
      artworkUrl: _string(map['artworkUrl']),
      errorMessage: _string(map['error']),
      customActions: [
        for (final raw in _list(map['customActions']))
          if (_string(_map(raw)['action']) case final action?)
            MediaCustomAction(action: action, name: _string(_map(raw)['name']) ?? ''),
      ],
      ratingType: MediaRatingType.parse(_string(map['ratingType'])),
      liked: map['liked'] is bool ? map['liked']! as bool : null,
    );
  }

  static AudioStatus parseAudio(Object? event) {
    final map = _map(event);
    return AudioStatus(
      volume: _int(map['volume']) ?? 0,
      minVolume: _int(map['minVolume']) ?? 0,
      maxVolume: _int(map['maxVolume']) ?? 0,
      muted: map['muted'] == true,
      fixed: map['fixed'] == true,
      bluetoothOutputs: [for (final name in _list(map['bluetooth'])) ?_string(name)],
    );
  }

  static MediaAppInventory parseApps(Object? result) => MediaAppInventory([
    for (final raw in _list(result))
      if (_map(raw) case final map when _string(map['package']) != null)
        MediaApp(
          packageName: _string(map['package'])!,
          label: _string(map['label']) ?? _string(map['package'])!,
          icon: map['icon'] is Uint8List ? map['icon']! as Uint8List : null,
          launchable: map['launchable'] != false,
        ),
  ]);

  static Map<Object?, Object?> _map(Object? value) =>
      value is Map<Object?, Object?> ? value : const {};

  static List<Object?> _list(Object? value) => value is List<Object?> ? value : const [];

  static String? _string(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static int? _int(Object? value) => value is num ? value.toInt() : null;

  static double? _double(Object? value) => value is num ? value.toDouble() : null;

  // endregion
}
