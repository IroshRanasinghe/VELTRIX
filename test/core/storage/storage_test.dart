import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/errors/exceptions.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/storage/secure_store.dart';
import 'package:veltrix/core/storage/shared_preferences_key_value_store.dart';

import '../../helpers/mocks.dart';

void main() {
  group('SharedPreferencesKeyValueStore', () {
    late SharedPreferencesKeyValueStore store;

    setUp(() async => store = SharedPreferencesKeyValueStore(await inMemoryPreferences()));

    test('round-trips primitive types', () async {
      await store.writeString('s', 'value');
      await store.writeBool('b', value: true);
      await store.writeInt('i', 7);
      await store.writeDouble('d', 1.5);
      await store.writeStringList('l', ['a', 'b']);

      expect(store.readString('s'), 'value');
      expect(store.readBool('b'), isTrue);
      expect(store.readInt('i'), 7);
      expect(store.readDouble('d'), 1.5);
      expect(store.readStringList('l'), ['a', 'b']);
    });

    test('round-trips JSON objects', () async {
      await store.writeJson('j', {'mode': 'dark', 'n': 2});
      expect(store.readJson('j'), {'mode': 'dark', 'n': 2});
    });

    test('returns null for missing keys', () {
      expect(store.readString('missing'), isNull);
      expect(store.readJson('missing'), isNull);
      expect(store.contains('missing'), isFalse);
    });

    test('remove deletes the key', () async {
      await store.writeString('k', 'v');
      expect(store.contains('k'), isTrue);
      await store.remove('k');
      expect(store.contains('k'), isFalse);
    });

    test('corrupted JSON throws a StorageFailure', () async {
      await store.writeString('j', '{not json');
      expect(
        () => store.readJson('j'),
        throwsA(isA<AppException>().having((e) => e.failure, 'failure', isA<StorageFailure>())),
      );
    });

    test('non-object JSON throws a StorageFailure', () async {
      await store.writeString('j', '[1,2]');
      expect(() => store.readJson('j'), throwsA(isA<AppException>()));
    });

    test('reads values persisted before startup', () async {
      final seeded = SharedPreferencesKeyValueStore(await inMemoryPreferences({'k': 'persisted'}));
      expect(seeded.readString('k'), 'persisted');
    });
  });

  group('FlutterSecureStore', () {
    late MockFlutterSecureStorage storage;
    late FlutterSecureStore store;

    setUp(() {
      storage = MockFlutterSecureStorage();
      store = FlutterSecureStore(storage);
    });

    test('delegates read/write/delete', () async {
      when(() => storage.read(key: 'token')).thenAnswer((_) async => 'abc');
      when(() => storage.write(key: 'token', value: 'abc')).thenAnswer((_) async {});
      when(() => storage.delete(key: 'token')).thenAnswer((_) async {});

      await store.write('token', 'abc');
      expect(await store.read('token'), 'abc');
      await store.delete('token');

      verify(() => storage.write(key: 'token', value: 'abc')).called(1);
      verify(() => storage.delete(key: 'token')).called(1);
    });

    test('maps PlatformException to StorageFailure', () async {
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenThrow(PlatformException(code: 'no-keychain'));

      await expectLater(
        store.read('token'),
        throwsA(isA<AppException>().having((e) => e.failure, 'failure', isA<StorageFailure>())),
      );
    });
  });
}
