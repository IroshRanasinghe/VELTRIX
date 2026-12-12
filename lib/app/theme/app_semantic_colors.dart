import 'package:flutter/material.dart';

/// Colors Material's [ColorScheme] has no slot for. Read with
/// `Theme.of(context).extension<AppSemanticColors>()!` or `context.semanticColors`.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.accentGlow,
  });

  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  /// Translucent accent for glows and selection halos.
  final Color accentGlow;

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? accentGlow,
  }) => AppSemanticColors(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    info: info ?? this.info,
    accentGlow: accentGlow ?? this.accentGlow,
  );

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      accentGlow: Color.lerp(accentGlow, other.accentGlow, t)!,
    );
  }
}
