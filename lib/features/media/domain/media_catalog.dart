/// Where a media session's audio comes from.
enum MediaSourceKind {
  /// An ordinary media app (Spotify, YouTube Music, podcasts, ...).
  app,

  /// A phone streaming to this device over Bluetooth (A2DP sink / AVRCP).
  bluetooth,

  /// An FM/AM/DAB tuner app.
  radio,
}

/// Packages the Media Center knows by name. Anything else that plays media
/// is still shown and controllable; these only power the shortcuts and the
/// source icons.
abstract final class MediaCatalog {
  static const spotify = 'com.spotify.music';
  static const youtubeMusic = 'com.google.android.apps.youtube.music';

  /// The system Bluetooth stack owns the session when a phone streams to
  /// this device (head units in A2DP-sink mode).
  static const bluetoothPackages = {'com.android.bluetooth', 'com.google.android.bluetooth'};

  /// Tuner apps by vendor, most specific first. There is no standard "FM
  /// radio" intent on Android, so the shortcut opens the first one installed.
  /// Add a head unit's radio package here if it is missing.
  static const fmRadioPackages = [
    'com.android.car.radio', // Android Automotive OS
    'com.microntek.radio', // MTCD/MTCE head units
    'com.syu.radio', // FYT head units
    'com.android.fmradio', // AOSP / MediaTek
    'com.caf.fmradio', // Qualcomm
    'com.sec.android.app.fm', // Samsung
    'com.miui.fm', // Xiaomi
    'com.huawei.android.FMRadio', // Huawei
    'com.motorola.fmplayer', // Motorola
  ];

  /// Packages the platform is asked about when listing media apps.
  static const candidates = [spotify, youtubeMusic, ...fmRadioPackages];

  static MediaSourceKind kindOf(String packageName) {
    if (bluetoothPackages.contains(packageName)) return MediaSourceKind.bluetooth;
    if (fmRadioPackages.contains(packageName)) return MediaSourceKind.radio;
    return MediaSourceKind.app;
  }
}
