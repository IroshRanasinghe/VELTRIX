import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The supplied car images in `assets/cars/` are for development and the
/// mockups only (spec §6.6): never committed, never in a release or profile
/// build on any platform.
void main() {
  test('Android release and profile builds leave out the supplied car images', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('"copyFlutterAssetsRelease"'));
    expect(gradle, contains('"copyFlutterAssetsProfile"'));
    expect(gradle, contains('path.contains("flutter_assets/assets/cars/")) exclude()'));
  });

  test('iOS and macOS strip the car images before App.framework is embedded', () {
    final script = File('tool/strip_dev_car_assets.sh');
    expect(script.existsSync(), isTrue);
    expect(script.readAsStringSync(), contains('*/flutter_assets/assets/cars'));
    for (final (project, embedPhase) in [
      ('ios/Runner.xcodeproj/project.pbxproj', '9740EEB61CF901F6004384FC /* Run Script */'),
      ('macos/Runner.xcodeproj/project.pbxproj', '3399D490228B24CF009A79C7 /* ShellScript */'),
    ]) {
      final pbx = File(project).readAsStringSync();
      expect(pbx, contains(r'tool/strip_dev_car_assets.sh\" \"$BUILT_PRODUCTS_DIR/App.framework'));
      // The Runner target's phase list: on iOS the strip runs right after
      // Flutter's build phase; on macOS right before its embed phase.
      final phases = pbx.substring(pbx.indexOf('/* Runner */ = {\n\t\t\tisa = PBXNativeTarget;'));
      final strip = phases.indexOf('/* Strip development car images */,');
      final flutter = phases.indexOf('$embedPhase,');
      expect(strip, isNonNegative, reason: project);
      expect(flutter, isNonNegative, reason: project);
      expect(
        project.startsWith('ios') ? strip > flutter : strip < flutter,
        isTrue,
        reason: project,
      );
    }
  });

  test('Windows and Linux installs drop the car images outside Debug', () {
    for (final cmake in ['linux/CMakeLists.txt', 'windows/CMakeLists.txt']) {
      final text = File(cmake).readAsStringSync();
      expect(text, contains(r'if(NOT \"\${CMAKE_INSTALL_CONFIG_NAME}\" STREQUAL \"Debug\")'));
      expect(text, contains(r'${FLUTTER_ASSET_DIR_NAME}/assets/cars'));
    }
  });

  test('no supplied car image is tracked by git', () {
    final result = Process.runSync('git', ['ls-files', 'assets/cars']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final tracked = (result.stdout as String).split('\n').where((l) => l.trim().isNotEmpty);
    expect(tracked, ['assets/cars/.gitkeep']);
  });
}
