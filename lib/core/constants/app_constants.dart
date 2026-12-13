abstract final class AppConstants {
  static const appName = 'VELTRIX';

  /// Sent with map tile requests: the app and version only, no personal data.
  static const userAgent = '$appName/$appVersion (car launcher)';

  static const appTagline = 'Automotive Launcher';

  /// The release version and build number. Kept in step with `version:` in
  /// pubspec.yaml (a test compares them).
  static const appVersion = '1.0.0';
  static const buildNumber = 100;

  /// "1.0", for the Settings header ("VELTRIX 1.0").
  static String get shortVersion => appVersion.split('.').take(2).join('.');

  /// Shortest time the startup screen stays visible, so the transition never
  /// flickers on fast devices.
  static const minimumStartupDuration = Duration(milliseconds: 900);
}
