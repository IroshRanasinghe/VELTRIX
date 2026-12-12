import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../media_catalog.dart';

/// An installed app that plays media.
final class MediaApp extends Equatable {
  const MediaApp({
    required this.packageName,
    required this.label,
    this.icon,
    this.launchable = true,
  });

  final String packageName;
  final String label;

  /// PNG bytes of the app icon, when the platform provides one.
  final Uint8List? icon;

  /// Has an activity the user can open.
  final bool launchable;

  // Icon bytes are derived from the package; leaving them out keeps equality cheap.
  @override
  List<Object?> get props => [packageName, label, launchable];
}

/// The media apps installed on this device, grouped for the shortcuts.
final class MediaAppInventory extends Equatable {
  const MediaAppInventory(this.apps);

  static const empty = MediaAppInventory([]);

  final List<MediaApp> apps;

  MediaApp? find(String packageName) {
    for (final app in apps) {
      if (app.packageName == packageName) return app;
    }
    return null;
  }

  MediaApp? get spotify => find(MediaCatalog.spotify);
  MediaApp? get youtubeMusic => find(MediaCatalog.youtubeMusic);

  /// The first tuner app installed, in [MediaCatalog.fmRadioPackages] order.
  MediaApp? get fmRadio {
    for (final package in MediaCatalog.fmRadioPackages) {
      final app = find(package);
      if (app != null && app.launchable) return app;
    }
    return null;
  }

  /// Apps that play music on demand: Spotify, YouTube Music, then the
  /// others alphabetically (tuners and Bluetooth are not "players").
  List<MediaApp> get players => [?spotify, ?youtubeMusic, ...others];

  /// Every other launchable media app, alphabetically.
  List<MediaApp> get others {
    final known = {
      MediaCatalog.spotify,
      MediaCatalog.youtubeMusic,
      ...MediaCatalog.fmRadioPackages,
    };
    return [
      for (final app in apps)
        if (app.launchable && !known.contains(app.packageName)) app,
    ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
  }

  @override
  List<Object?> get props => [apps];
}
