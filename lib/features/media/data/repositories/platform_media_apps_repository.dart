import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/media_app.dart';
import '../../domain/media_catalog.dart';
import '../../domain/repositories/media_apps_repository.dart';
import '../datasources/media_platform_channel.dart';

/// Installed media apps from Android's package manager.
@LazySingleton(as: MediaAppsRepository)
class PlatformMediaAppsRepository implements MediaAppsRepository {
  PlatformMediaAppsRepository(this._channel, PlatformCapabilities capabilities, this._logger)
    : isSupported = capabilities.canControlMediaSessions;

  final MediaPlatformChannel _channel;
  final AppLogger _logger;

  @override
  final bool isSupported;

  @override
  Future<Result<MediaAppInventory>> installed() async {
    if (!isSupported) return const Success(MediaAppInventory.empty);
    try {
      final raw = await _channel.mediaApps(MediaCatalog.candidates);
      return Success(MediaPlatformChannel.parseApps(raw));
    } on AppException catch (e) {
      _logger.warning('Media: could not list media apps', e);
      return Failed(e.failure);
    }
  }

  @override
  Future<bool> launch(String packageName) =>
      _guard('open $packageName', () => _channel.launchApp(packageName));

  @override
  Future<bool> openStore(String packageName) =>
      _guard('open the store page of $packageName', () => _channel.openStore(packageName));

  @override
  Future<bool> openBluetoothSettings() =>
      _guard('open Bluetooth settings', _channel.openBluetoothSettings);

  Future<bool> _guard(String action, Future<bool> Function() call) async {
    if (!isSupported) return false;
    try {
      return await call();
    } on AppException catch (e) {
      _logger.warning('Media: could not $action', e);
      return false;
    }
  }
}
