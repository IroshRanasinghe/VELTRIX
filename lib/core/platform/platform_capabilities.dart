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

  /// The platform's name for people ("Android", "macOS"…), as on About.
  String get displayName {
    if (isWeb) return 'Web';
    return switch (platform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
    };
  }

  /// Only Android can register as the system home/launcher app.
  bool get canBeSystemLauncher => isAndroid;

  /// Installed-app enumeration and launching (future `apps` feature).
  bool get canListInstalledApps => isAndroid;

  /// Reading and controlling other apps' media sessions, the media volume
  /// and launching media apps. Android exposes these through
  /// `MediaSessionManager` (with notification access); iOS and desktop
  /// platforms don't let an app see other apps' playback.
  bool get canControlMediaSessions => isAndroid;

  /// Reading the car's headlight / dash-illumination signal for day/night.
  /// There is no generic Android API for it (each head unit exposes it
  /// differently, if at all), so it is off everywhere; enable it per unit
  /// once a unit-specific source exists.
  bool get canReadCarIllumination => false;

  /// Per-satellite GNSS signal (`LocationManager.registerGnssStatusCallback`).
  /// iOS and desktop platforms don't share satellite data with apps.
  bool get canReadGnssStatus => isAndroid;

  /// The Bluetooth adapter's on/off state (`ACTION_STATE_CHANGED`). Other
  /// platforms have no plugin for it here.
  bool get canReadBluetoothState => isAndroid;

  /// Opening the system Bluetooth and Wi-Fi settings screens directly.
  bool get canOpenConnectivitySettings => isAndroid;

  /// Full screen can hide the status and navigation bars
  /// (`SystemChrome.setEnabledSystemUIMode`). Desktop windows have none.
  bool get canHideSystemBars => isMobile;

  /// Orientation locking is meaningful only on mobile/head-unit hardware.
  bool get supportsOrientationLock => isMobile;
}
