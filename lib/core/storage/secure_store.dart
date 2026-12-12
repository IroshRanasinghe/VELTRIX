import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

import '../errors/exceptions.dart';
import '../errors/failures.dart';

/// Encrypted persistence for sensitive values only (tokens, credentials,
/// pairing keys). Backed by Keychain / Android Keystore / libsecret /
/// Windows Credential Manager.
abstract interface class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

@LazySingleton(as: SecureStore)
class FlutterSecureStore implements SecureStore {
  const FlutterSecureStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _guard(() => _storage.read(key: key));

  @override
  Future<void> write(String key, String value) =>
      _guard(() => _storage.write(key: key, value: value));

  @override
  Future<void> delete(String key) => _guard(() => _storage.delete(key: key));

  @override
  Future<void> deleteAll() => _guard(_storage.deleteAll);

  /// Converts platform errors (e.g. missing keychain entitlement, no
  /// libsecret on Linux) into a typed [StorageFailure].
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (e) {
      throw AppException(
        StorageFailure('Secure storage unavailable: ${e.message ?? e.code}'),
        cause: e,
      );
    }
  }
}
