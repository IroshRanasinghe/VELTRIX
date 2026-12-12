import 'package:injectable/injectable.dart';

import '../constants/storage_keys.dart';
import '../storage/secure_store.dart';

/// Supplies credentials to the network layer. Ready for a future auth
/// feature to implement refresh / sign-out without touching Dio setup.
abstract interface class AuthTokenProvider {
  Future<String?> accessToken();

  /// Called when the server rejects the current credentials (HTTP 401).
  Future<void> onUnauthorized();
}

@LazySingleton(as: AuthTokenProvider)
class SecureStoreAuthTokenProvider implements AuthTokenProvider {
  const SecureStoreAuthTokenProvider(this._secureStore);

  final SecureStore _secureStore;

  @override
  Future<String?> accessToken() => _secureStore.read(StorageKeys.accessToken);

  @override
  Future<void> onUnauthorized() async {
    // No auth flow exists yet: drop stale credentials so the next request is
    // sent anonymously. Token refresh belongs here once an auth API exists.
    await _secureStore.delete(StorageKeys.accessToken);
    await _secureStore.delete(StorageKeys.refreshToken);
  }
}
