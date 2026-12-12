import '../entities/audio_status.dart';

/// Media volume and Bluetooth audio outputs.
abstract interface class AudioRepository {
  /// Live status, or a single `null` where the platform has no media volume
  /// VELTRIX may control.
  Stream<AudioStatus?> watch();

  /// Returns false when the platform refused (fixed volume, Do Not Disturb).
  Future<bool> setVolume(int volume);
  Future<bool> setMuted({required bool muted});
}
