import 'package:flutter/widgets.dart';

import 'responsive_value.dart';
import 'screen_info.dart';

typedef ResponsiveWidgetBuilder = Widget Function(BuildContext context, ScreenInfo screen);

/// Rebuilds with a [ScreenInfo] derived from the *parent constraints*, so the
/// same widget adapts correctly inside split views, dialogs and side panes.
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({required this.builder, super.key});

  final ResponsiveWidgetBuilder builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final fallback = MediaQuery.sizeOf(context);
      final size = Size(
        constraints.hasBoundedWidth ? constraints.maxWidth : fallback.width,
        constraints.hasBoundedHeight ? constraints.maxHeight : fallback.height,
      );
      return builder(
        context,
        ScreenInfo(size: size, devicePixelRatio: MediaQuery.devicePixelRatioOf(context)),
      );
    },
  );
}

/// Picks a distinct layout per size class instead of stretching one layout.
/// Unset classes fall back to the next smaller one.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    required this.compact,
    this.medium,
    this.expanded,
    this.large,
    this.extraLarge,
    super.key,
  });

  final ResponsiveWidgetBuilder compact;
  final ResponsiveWidgetBuilder? medium;
  final ResponsiveWidgetBuilder? expanded;
  final ResponsiveWidgetBuilder? large;
  final ResponsiveWidgetBuilder? extraLarge;

  @override
  Widget build(BuildContext context) => ResponsiveBuilder(
    builder: (context, screen) {
      final builder = ResponsiveValue<ResponsiveWidgetBuilder>(
        compact: compact,
        medium: medium,
        expanded: expanded,
        large: large,
        extraLarge: extraLarge,
      ).resolve(screen.widthClass);
      return builder(context, screen);
    },
  );
}

/// Centres content, applies the adaptive page gutter and caps the width on
/// very large displays.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({required this.child, this.applyVerticalPadding = true, super.key});

  final Widget child;
  final bool applyVerticalPadding;

  @override
  Widget build(BuildContext context) => ResponsiveBuilder(
    builder: (context, screen) {
      final gutter = screen.pageGutter;
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: screen.maxContentWidth ?? double.infinity),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: gutter,
              vertical: applyVerticalPadding ? gutter / 2 : 0,
            ),
            child: child,
          ),
        ),
      );
    },
  );
}
