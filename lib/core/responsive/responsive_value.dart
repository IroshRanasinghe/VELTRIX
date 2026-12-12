import 'package:flutter/foundation.dart';

import 'breakpoints.dart';

/// A value that varies by [WindowSizeClass].
///
/// Only [compact] is required; an unset class falls back to the nearest
/// smaller class that is set (mobile-first cascade).
@immutable
class ResponsiveValue<T> {
  const ResponsiveValue({
    required this.compact,
    this.medium,
    this.expanded,
    this.large,
    this.extraLarge,
  });

  final T compact;
  final T? medium;
  final T? expanded;
  final T? large;
  final T? extraLarge;

  T resolve(WindowSizeClass sizeClass) {
    final ordered = <T?>[compact, medium, expanded, large, extraLarge];
    for (var i = sizeClass.index; i >= 0; i--) {
      final value = ordered[i];
      if (value != null) return value;
    }
    return compact;
  }
}
