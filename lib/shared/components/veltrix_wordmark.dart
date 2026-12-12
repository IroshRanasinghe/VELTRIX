import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

/// Brand wordmark. Scales via [fontSize]; accent color follows the theme.
class VeltrixWordmark extends StatelessWidget {
  const VeltrixWordmark({this.fontSize = 40, this.showTagline = false, super.key});

  final double fontSize;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppConstants.appName,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: fontSize * 0.28,
            color: scheme.onSurface,
            shadows: [
              Shadow(color: scheme.primary.withValues(alpha: 0.6), blurRadius: fontSize * 0.6),
            ],
          ),
        ),
        if (showTagline)
          Text(
            AppConstants.appTagline.toUpperCase(),
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: scheme.primary, letterSpacing: 4),
          ),
      ],
    );
  }
}
