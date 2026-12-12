import 'dart:math' as math;

/// The accent for "Match my car": the paint colour itself, or `null` when
/// the paint is too neutral (greys, whites, blacks) to read as an accent, so
/// the caller falls back to Ion.
int? vehicleAccentArgb(int paintArgb) {
  final r = ((paintArgb >> 16) & 0xFF) / 255;
  final g = ((paintArgb >> 8) & 0xFF) / 255;
  final b = (paintArgb & 0xFF) / 255;
  final max = math.max(r, math.max(g, b));
  final min = math.min(r, math.min(g, b));
  final lightness = (max + min) / 2;
  final delta = max - min;
  final saturation = delta == 0 ? 0.0 : delta / (1 - (2 * lightness - 1).abs());
  if (saturation < 0.25 || lightness > 0.85 || lightness < 0.15) return null;
  return paintArgb;
}
