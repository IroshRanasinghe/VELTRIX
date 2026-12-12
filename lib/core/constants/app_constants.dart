abstract final class AppConstants {
  static const appName = 'VELTRIX';
  static const appTagline = 'Automotive Launcher';

  /// Shortest time the startup screen stays visible, so the transition never
  /// flickers on fast devices.
  static const minimumStartupDuration = Duration(milliseconds: 900);
}
