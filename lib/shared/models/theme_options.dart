/// Theme choices persisted by settings and consumed by the theme system.
///
/// Kept free of Flutter imports so domain entities can reference them.
enum AppThemeMode {
  /// High-contrast, near-black theme tuned for in-vehicle use. Default.
  automotive('Automotive'),
  dark('Dark'),
  light('Light');

  const AppThemeMode(this.label);
  final String label;
}

/// Selectable accent colors, stored as ARGB so the domain stays UI-agnostic.
enum AccentColorOption {
  cyan('Cyan', 0xFF00D1FF),
  electricBlue('Electric Blue', 0xFF2F7BFF),
  teal('Teal', 0xFF14C8A8),
  green('Green', 0xFF3DDC84),
  amber('Amber', 0xFFFFB300),
  orange('Orange', 0xFFFF6D2E),
  red('Red', 0xFFFF3B47),
  purple('Purple', 0xFF9D6BFF);

  const AccentColorOption(this.label, this.argb);
  final String label;
  final int argb;
}
