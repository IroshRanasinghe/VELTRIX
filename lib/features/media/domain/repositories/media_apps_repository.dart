import '../../../../core/utils/result.dart';
import '../entities/media_app.dart';

/// Installed media apps and the system screens around audio.
abstract interface class MediaAppsRepository {
  /// Whether this platform can list and open other apps.
  bool get isSupported;

  Future<Result<MediaAppInventory>> installed();
  Future<bool> launch(String packageName);

  /// Opens the app's store page so the user can install it.
  Future<bool> openStore(String packageName);
  Future<bool> openBluetoothSettings();
}
