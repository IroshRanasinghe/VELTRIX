import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../errors/exceptions.dart';
import '../errors/failures.dart';
import 'key_value_store.dart';

@LazySingleton(as: KeyValueStore)
class SharedPreferencesKeyValueStore implements KeyValueStore {
  const SharedPreferencesKeyValueStore(this._prefs);

  final SharedPreferencesWithCache _prefs;

  @override
  String? readString(String key) => _prefs.getString(key);

  @override
  Future<void> writeString(String key, String value) => _prefs.setString(key, value);

  @override
  bool? readBool(String key) => _prefs.getBool(key);

  @override
  Future<void> writeBool(String key, {required bool value}) => _prefs.setBool(key, value);

  @override
  int? readInt(String key) => _prefs.getInt(key);

  @override
  Future<void> writeInt(String key, int value) => _prefs.setInt(key, value);

  @override
  double? readDouble(String key) => _prefs.getDouble(key);

  @override
  Future<void> writeDouble(String key, double value) => _prefs.setDouble(key, value);

  @override
  List<String>? readStringList(String key) => _prefs.getStringList(key);

  @override
  Future<void> writeStringList(String key, List<String> value) => _prefs.setStringList(key, value);

  @override
  Map<String, Object?>? readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) return decoded;
    } on FormatException catch (e) {
      throw AppException(StorageFailure('Corrupted value for "$key"'), cause: e);
    }
    throw AppException(StorageFailure('Value for "$key" is not a JSON object'));
  }

  @override
  Future<void> writeJson(String key, Map<String, Object?> value) =>
      _prefs.setString(key, jsonEncode(value));

  @override
  bool contains(String key) => _prefs.containsKey(key);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}
