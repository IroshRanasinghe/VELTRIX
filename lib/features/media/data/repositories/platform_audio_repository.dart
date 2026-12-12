import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/shared_latest_stream.dart';
import '../../domain/entities/audio_status.dart';
import '../../domain/repositories/audio_repository.dart';
import '../datasources/media_platform_channel.dart';

/// Android media-stream volume and Bluetooth outputs (`AudioManager`).
@LazySingleton(as: AudioRepository)
class PlatformAudioRepository implements AudioRepository {
  PlatformAudioRepository(this._channel, PlatformCapabilities capabilities, this._logger)
    : _supported = capabilities.canControlMediaSessions;

  final MediaPlatformChannel _channel;
  final AppLogger _logger;
  final bool _supported;

  late final SharedLatestStream<AudioStatus> _status = SharedLatestStream(
    () => _channel.audio().map(MediaPlatformChannel.parseAudio),
  );

  @override
  Stream<AudioStatus?> watch() => _supported ? _status.stream() : Stream.value(null);

  @override
  Future<bool> setVolume(int volume) => _guard('set volume', () => _channel.setVolume(volume));

  @override
  Future<bool> setMuted({required bool muted}) =>
      _guard('set mute', () => _channel.setMuted(muted: muted));

  Future<bool> _guard(String action, Future<bool> Function() call) async {
    if (!_supported) return false;
    try {
      return await call();
    } on AppException catch (e) {
      _logger.warning('Audio: could not $action', e);
      return false;
    }
  }
}
