import 'package:flutter/material.dart';

/// Paths of foundation routes.
abstract final class AppRoutes {
  static const startup = '/startup';

  /// Application entry route: the Home Dashboard.
  static const home = '/';
  static const settings = '/settings';

  /// The GPS page, opened from the Status screen's GPS card.
  static const gpsStatus = '/connectivity/gps';
}

/// Every planned launcher module and its route.
///
/// Until a module is implemented, its route renders a placeholder. When a
/// module ships, remove its placeholder route in `app_router.dart` and add
/// the module's own routes.
enum FeatureDestination {
  media('/media', 'Media', Icons.music_note_rounded, 'Music, radio and podcasts'),
  navigation(
    '/navigation',
    'Navigation',
    Icons.navigation_rounded,
    'Maps and turn-by-turn guidance',
  ),
  connectivity(
    '/connectivity',
    'Connectivity',
    Icons.bluetooth_rounded,
    'Bluetooth, Wi-Fi and phone link',
  ),
  vehicle(
    '/vehicle',
    'My Vehicle',
    Icons.directions_car_filled_rounded,
    'Choose your vehicle and its colour',
  ),
  apps('/apps', 'Apps', Icons.apps_rounded, 'Installed and favorite applications'),
  voiceAssistant('/voice-assistant', 'Voice', Icons.mic_rounded, 'Hands-free voice assistant'),
  drivingMode(
    '/driving-mode',
    'Driving Mode',
    Icons.speed_rounded,
    'Distraction-free driving view',
  ),
  screenSaver('/screen-saver', 'Screen Saver', Icons.nightlight_round, 'Idle and ambient display'),
  phone('/phone', 'Phone', Icons.phone_rounded, 'Calls and contacts from your phone'),
  radio('/radio', 'Radio', Icons.radio_rounded, 'FM and internet radio');

  const FeatureDestination(this.path, this.label, this.icon, this.description);

  final String path;
  final String label;
  final IconData icon;
  final String description;
}
