/// Non-sensitive key/value persistence (preferences, UI state, settings).
///
/// Reads are synchronous (served from an in-memory cache), writes are async.
/// Never store tokens or credentials here; use [SecureStore] instead.
abstract interface class KeyValueStore {
  String? readString(String key);
  Future<void> writeString(String key, String value);

  bool? readBool(String key);
  Future<void> writeBool(String key, {required bool value});

  int? readInt(String key);
  Future<void> writeInt(String key, int value);

  double? readDouble(String key);
  Future<void> writeDouble(String key, double value);

  List<String>? readStringList(String key);
  Future<void> writeStringList(String key, List<String> value);

  /// Returns the decoded JSON object stored at [key], or `null` when absent.
  ///
  /// Throws an `AppException` with a `StorageFailure` when the stored value
  /// is not a valid JSON object.
  Map<String, Object?>? readJson(String key);
  Future<void> writeJson(String key, Map<String, Object?> value);

  bool contains(String key);
  Future<void> remove(String key);
}
