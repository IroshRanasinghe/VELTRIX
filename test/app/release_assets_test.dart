import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('supplied car renders are never bundled', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('assets/cars/'), isFalse);
  });

  test('the vehicle catalogue references no supplied car render', () {
    final catalogue = File('assets/vehicles/catalogue.json').readAsStringSync();
    expect(catalogue.contains('assets/cars/'), isFalse);
  });
}
