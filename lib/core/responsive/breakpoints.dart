/// Width classes, aligned with Material 3 window size classes.
///
/// | Class        | Width (dp)  | Typical devices                                   |
/// |--------------|-------------|---------------------------------------------------|
/// | compact      | < 600       | phones (portrait), narrow POS                      |
/// | medium       | 600 – 839   | large phones landscape, small tablets, 7" units    |
/// | expanded     | 840 – 1199  | tablets, iPads, most 8–10" head units, laptops     |
/// | large        | 1200 – 1599 | iPad Pro landscape, wide head units, laptops       |
/// | extraLarge   | ≥ 1600      | desktop monitors (24"/32"), 1920 px head units     |
enum WindowSizeClass {
  compact,
  medium,
  expanded,
  large,
  extraLarge;

  bool operator >=(WindowSizeClass other) => index >= other.index;
  bool operator <(WindowSizeClass other) => index < other.index;
}

/// Height classes. Car head units are often very wide but short
/// (e.g. 1280×480, 1920×720), so layouts must consider height separately.
enum WindowHeightClass { compact, medium, expanded }

abstract final class Breakpoints {
  static const double medium = 600;
  static const double expanded = 840;
  static const double large = 1200;
  static const double extraLarge = 1600;

  static const double mediumHeight = 480;
  static const double expandedHeight = 900;

  static WindowSizeClass widthClassOf(double width) {
    if (width >= extraLarge) return WindowSizeClass.extraLarge;
    if (width >= large) return WindowSizeClass.large;
    if (width >= expanded) return WindowSizeClass.expanded;
    if (width >= medium) return WindowSizeClass.medium;
    return WindowSizeClass.compact;
  }

  static WindowHeightClass heightClassOf(double height) {
    if (height >= expandedHeight) return WindowHeightClass.expanded;
    if (height >= mediumHeight) return WindowHeightClass.medium;
    return WindowHeightClass.compact;
  }
}
