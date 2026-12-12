/// Theme choices persisted by settings and consumed by the theme system.
///
/// Kept free of Flutter imports so domain entities can reference them.
enum AppThemeMode {
  // Stored by name: the VELTRIX display names can change freely.

  /// Midnight-navy night theme tuned for in-vehicle use. Default.
  automotive('Midnight'),

  /// Neutral graphite night theme.
  dark('Graphite'),

  /// Day theme. Chosen by the day/night setting, no longer a stored night style.
  light('Daylight');

  const AppThemeMode(this.label);
  final String label;
}

/// Selectable accent colors, stored as ARGB so the domain stays UI-agnostic.
///
/// Stored by name; the labels are the VELTRIX palette names. Ion is the
/// signature accent and the default.
enum AccentColorOption {
  cyan('Ion', 0xFF00D1FF),
  electricBlue('Cobalt', 0xFF2F7BFF),
  teal('Lagoon', 0xFF14C8A8),
  green('Volt', 0xFF3DDC84),
  amber('Solar', 0xFFFFB300),
  orange('Ember', 0xFFFF6D2E),
  red('Signal', 0xFFFF3B47),
  purple('Aurora', 0xFF9D6BFF);

  const AccentColorOption(this.label, this.argb);
  final String label;
  final int argb;
}

/// When the app shows its day theme instead of the night style.
enum DayNightMode {
  auto('Auto'),
  followCar('Follow car'),
  alwaysDay('Always day'),
  alwaysNight('Always night');

  const DayNightMode(this.label);
  final String label;
}

enum MotionLevel {
  full('Full'),
  reduced('Reduced'),
  off('Off');

  const MotionLevel(this.label);
  final String label;
}

enum DisplayDensity {
  comfort('Comfort'),
  compact('Compact');

  const DisplayDensity(this.label);
  final String label;
}

/// Where the moving/speed decision reads its speed from.
enum SpeedSource {
  auto('Auto'),
  gps('GPS'),
  carComputer('Car computer');

  const SpeedSource(this.label);
  final String label;
}

/// The Home screen's arrangement on wide and short landscape screens
/// (Settings › Appearance). Stored by name; portrait layouts always show
/// [hero].
enum HomeStyle {
  hero('Hero', 'car first'),
  atlas('Atlas', 'map first'),
  cockpit('Cockpit', 'gauge first');

  const HomeStyle(this.label, this.hint);
  final String label;
  final String hint;
}
