abstract final class AppConstants {
  static const appName = 'VELTRIX';

  /// Marketing version, as in `pubspec.yaml` (a test keeps the two equal).
  static const appVersion = '1.0.0';

  /// Sent with map tile requests: the app and version only, no personal data.
  static const userAgent = '$appName/$appVersion (car launcher)';

  static const appTagline = 'Automotive Launcher';

  /// Shortest time the startup screen stays visible, so the transition never
  /// flickers on fast devices.
  static const minimumStartupDuration = Duration(milliseconds: 900);
}
