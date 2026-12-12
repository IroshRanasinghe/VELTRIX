import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/responsive/screen_info.dart';

/// Which Garage composition a screen gets. Each is a separate layout, not a
/// stretched copy of another.
enum GarageLayout {
  /// Wide landscape head units, landscape tablets and POS terminals: stage
  /// on the left, one picker column on the right.
  wide,

  /// Short or narrow landscape (800×480, 1280×480, phones on their side):
  /// compact header, smaller stage, scrolling picker column.
  compactLandscape,

  /// Portrait tablets: as phones, with a taller stage and larger medallions.
  tablet,

  /// Portrait phones: one scrolling column — stage, model selector, a
  /// four-wide medallion grid, then Save.
  phone,

  /// Desktop monitors and large POS displays: vehicle choices │ stage │
  /// colours and actions.
  desktop;

  static GarageLayout of(ScreenInfo screen) {
    if (screen.isPortrait) {
      return screen.width >= Breakpoints.medium ? GarageLayout.tablet : GarageLayout.phone;
    }
    if (screen.height < 520 || screen.width < 900) return GarageLayout.compactLandscape;
    // Ultra-wide head units (≥ 2:1) keep the two-pane layout; tall, wide
    // monitors have room for three panes.
    if (screen.width >= 1500 && screen.height >= 800 && !screen.isUltraWide) {
      return GarageLayout.desktop;
    }
    return GarageLayout.wide;
  }
}
