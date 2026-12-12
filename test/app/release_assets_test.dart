import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The supplied car images in `assets/cars/` are for development and the
/// mockups only (spec §6.6): never committed, never in a release build.
void main() {
  test('Android release builds leave out the supplied car images', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('"copyFlutterAssetsRelease"'));
    expect(gradle, contains('path.contains("flutter_assets/assets/cars/")) exclude()'));
  });

  test('no supplied car image is tracked by git', () {
    final result = Process.runSync('git', ['ls-files', 'assets/cars']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final tracked = (result.stdout as String).split('\n').where((l) => l.trim().isNotEmpty);
    expect(tracked, ['assets/cars/.gitkeep']);
  });
}
