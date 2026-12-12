import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/result.dart';
import '../../domain/repositories/vehicle_repositories.dart';

/// Picks a vehicle photo from the gallery (Android photo picker, iOS
/// library, desktop file dialog) and keeps a copy in app support storage.
@LazySingleton(as: VehiclePhotoRepository)
class DeviceVehiclePhotoRepository implements VehiclePhotoRepository {
  DeviceVehiclePhotoRepository(this._platform, this._logger, this._picker);

  final PlatformCapabilities _platform;
  final AppLogger _logger;
  final ImagePicker _picker;

  static const _folder = 'vehicle_photos';

  /// Long edge of the stored copy: sharp on a 1920 px head unit without
  /// keeping a 50 MP original around.
  static const double _maxEdge = 2400;

  @override
  bool get isSupported => !_platform.isWeb;

  @override
  Future<Result<String?>> pick() async {
    if (!isSupported) {
      return const Failed(UnexpectedFailure('Choosing a photo is not available on this device'));
    }
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxEdge,
        maxHeight: _maxEdge,
        imageQuality: 90,
      );
      if (picked == null) return const Success(null);
      final folder = await _photoFolder();
      final extension = _extensionOf(picked.name);
      final target = File(
        '${folder.path}${Platform.pathSeparator}vehicle_${DateTime.now().millisecondsSinceEpoch}$extension',
      );
      await target.writeAsBytes(await picked.readAsBytes(), flush: true);
      return Success(target.path);
    } on Object catch (e, s) {
      _logger.warning('Could not pick a vehicle photo', e, s);
      return const Failed(StorageFailure('That photo could not be used'));
    }
  }

  @override
  Future<bool> exists(String path) async {
    try {
      return await File(path).exists();
    } on Object {
      return false;
    }
  }

  @override
  Future<void> discard(String path) async {
    try {
      final folder = await _photoFolder();
      // Only ever delete our own copies.
      if (!File(path).absolute.path.startsWith(folder.absolute.path)) return;
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on Object catch (e, s) {
      _logger.warning('Could not delete an old vehicle photo', e, s);
    }
  }

  Future<Directory> _photoFolder() async {
    final base = await getApplicationSupportDirectory();
    final folder = Directory('${base.path}${Platform.pathSeparator}$_folder');
    if (!await folder.exists()) await folder.create(recursive: true);
    return folder;
  }

  static String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || name.length - dot > 6) return '.jpg';
    return name.substring(dot).toLowerCase();
  }
}
