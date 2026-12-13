/// Every persisted key in one place, to avoid collisions between features.
///
/// Keys are versioned (`.v1`) so a breaking schema change can migrate by
/// reading the old key and writing a new one.
abstract final class StorageKeys {
  // Preferences (SharedPreferences).
  static const themePreferences = 'settings.theme.v1';
  static const dashboardPreferences = 'settings.dashboard.v1';
  static const uiPreferences = 'settings.ui.v1';
  static const favoriteApps = 'settings.favorite_apps.v1';
  static const generalSettings = 'settings.general.v1';
  static const mediaPreferences = 'settings.media.v1';

  /// Home and Work addresses (one JSON map, slot name to address).
  static const places = 'places.v1';

  /// The Garage's saved vehicle. Not in [preferenceKeys]: a settings reset
  /// keeps it, and the Garage has its own Reset.
  static const vehicleProfile = 'settings.vehicle.v1';

  /// What Settings › About › Reset removes. Adding a key here? Return every
  /// app-wide cubit that reads it to its defaults in About's `_confirmReset`.
  static const preferenceKeys = {
    themePreferences,
    dashboardPreferences,
    uiPreferences,
    favoriteApps,
    generalSettings,
    mediaPreferences,
    places,
  };

  // Media Center listening history (not a setting: a settings reset keeps it).
  static const recentTracks = 'media.recent_tracks.v1';

  // Secure storage.
  static const accessToken = 'auth.access_token';
  static const refreshToken = 'auth.refresh_token';
}
