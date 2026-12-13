import '../../../../core/responsive/screen_info.dart';

/// The Home screen's composition for a given space. Each is a deliberate
/// arrangement, not a stretched version of another.
///
/// | Layout             | When                                  | Examples                         |
/// |--------------------|---------------------------------------|----------------------------------|
/// | [phone]            | portrait, narrower than 600 dp         | phones                           |
/// | [tabletPortrait]   | portrait, 600 dp and wider             | tablets, portrait POS            |
/// | [compactLandscape] | landscape, shorter than 520 dp         | 1280×480 / 800×480 head units, phones on their side |
/// | [wide]             | other landscape spaces                 | 1920×720 / 1024×600 head units, tablets, POS, laptops, desktops |
enum HomeLayout {
  /// Bottom bar; greeting and clock, hero card, a "Where to?" card filling
  /// the space and the media card (mockup 26).
  phone,

  /// Bottom bar; a full-width hero over media and tiles side by side.
  tabletPortrait,

  /// No status bar: a greeting-and-clock strip; full-height icon rail
  /// with the mark; hero beside a narrow media panel; tiles become a chip
  /// strip (mockup 25).
  compactLandscape,

  /// Status bar; labelled rail; chamfered hero on the left; media,
  /// weather and map cards in a capped right column (mockup 02).
  wide;

  static HomeLayout of(ScreenInfo screen) {
    if (screen.isPortrait) return screen.width >= 600 ? tabletPortrait : phone;
    if (screen.height < compactHeight) return compactLandscape;
    return wide;
  }

  /// Landscape spaces shorter than this use [compactLandscape]. Above the
  /// 480 dp height class boundary on purpose: a "480 dp" head unit loses
  /// some height to system bars.
  static const double compactHeight = 520;

  bool get usesRail => this == compactLandscape || this == wide;
}

/// Pixel decisions for [HomeLayout.wide] and [HomeLayout.compactLandscape].
abstract final class HomeMetrics {
  /// Whether rail items carry labels: wide layouts with room for them.
  static bool railLabelled(HomeLayout layout, ScreenInfo screen) =>
      layout == HomeLayout.wide && screen.width >= 1000 && screen.height >= 600;

  /// Right column (media, weather, map) on wide screens. Stays capped so
  /// extra width goes to the hero. Mockup 02: 380 px beside the rail at
  /// 1280×720.
  static double sideColumnWidth(double width) {
    if (width < 900) return 280;
    if (width < 1100) return 320;
    if (width < 1600) return 380;
    return 460;
  }

  /// The media panel's share of the right column (mockup 02: 226 of
  /// 624 px), within limits that keep its controls and the map usable.
  /// With nothing playing it is shorter (mockup 05: 193 of 624 px), as it
  /// holds only a message and one button.
  static double mediaHeight(double column, {bool empty = false}) =>
      empty ? (column * 0.31).clamp(170.0, 260.0) : (column * 0.36).clamp(210.0, 300.0);

  /// Media panel width on short landscape screens.
  static double compactMediaWidth(double width) => width < 1000 ? 260 : 300;

  /// Mockup 25's gap on short landscape screens.
  static const double compactGap = 10;

  /// Gap between panels and around the page.
  static double gap(ScreenInfo screen) => switch (HomeLayout.of(screen)) {
    HomeLayout.compactLandscape => compactGap,
    HomeLayout.phone => 14,
    _ => screen.width >= 1600 ? 24 : 16,
  };
}
