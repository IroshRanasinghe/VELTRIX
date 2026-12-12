import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/storage/key_value_store.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/result.dart';
import '../../domain/repositories/media_preferences_repository.dart';

/// Media preferences in local storage. Read on demand, so a settings reset
/// (which removes the key) takes effect without notifying this repository.
@LazySingleton(as: MediaPreferencesRepository)
class LocalMediaPreferencesRepository implements MediaPreferencesRepository {
  LocalMediaPreferencesRepository(this._store, this._logger);

  final KeyValueStore _store;
  final AppLogger _logger;

  static const _preferredPlayerKey = 'preferredPlayer';

  @override
  String? get preferredPlayer {
    try {
      final value = _store.readJson(StorageKeys.mediaPreferences)?[_preferredPlayerKey];
      return value is String && value.isNotEmpty ? value : null;
    } on Object catch (e, s) {
      _logger.warning('Discarding unreadable media preferences', e, s);
      return null;
    }
  }

  @override
  Future<Result<void>> setPreferredPlayer(String? packageName) async {
    try {
      await _store.writeJson(StorageKeys.mediaPreferences, {_preferredPlayerKey: ?packageName});
      return const Success(null);
    } on Object catch (e, s) {
      _logger.warning('Could not save media preferences', e, s);
      return const Failed(StorageFailure('Could not save the preferred player'));
    }
  }
}
