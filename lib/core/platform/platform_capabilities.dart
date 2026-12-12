import 'package:flutter/foundation.dart';

/// The only place that inspects the host platform.
///
/// Uses [defaultTargetPlatform] (not `dart:io`) so it compiles on every
/// target. Features query capabilities instead of platform names, and gate
/// platform-only code behind them, so an unsupported feature degrades
/// gracefully instead of breaking another platform's build.
@immutable
class PlatformCapabilities {
  const PlatformCapabilities({required this.platform, this.isWeb = false});

  factory PlatformCapabilities.current() =>
      PlatformCapabilities(platform: defaultTargetPlatform, isWeb: kIsWeb);

  final TargetPlatform platform;
  final bool isWeb;

  bool get isAndroid => !isWeb && platform == TargetPlatform.android;
  bool get isIOS => !isWeb && platform == TargetPlatform.iOS;
  bool get isMobile => isAndroid || isIOS;
  bool get isDesktop =>
      !isWeb &&
      (platform == TargetPlatform.macOS ||
          platform == TargetPlatform.windows ||
          platform == TargetPlatform.linux);

  /// Only Android can register as the system home/launcher app.
  bool get canBeSystemLauncher => isAndroid;

  /// Installed-app enumeration and launching (future `apps` feature).
  bool get canListInstalledApps => isAndroid;

  /// Orientation locking is meaningful only on mobile/head-unit hardware.
  bool get supportsOrientationLock => isMobile;
}
