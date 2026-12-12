import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';

/// Size category of a tile's actual pixel box. Cards adapt to this rather
/// than to their grid size, so they also fit when the grid row height
/// shrinks on short head units.
enum TileDensity {
  /// Very little room: show the single most important value.
  compact,
  regular,

  /// Room for secondary details.
  roomy;

  static TileDensity of(BoxConstraints c) {
    if (c.maxHeight < 132 || c.maxWidth < 150) return compact;
    if (c.maxHeight >= 240 && c.maxWidth >= 240) return roomy;
    return regular;
  }

  bool get isCompact => this == compact;
  bool get isRoomy => this == roomy;
}

/// Surface every dashboard widget sits on: layered gradient, hairline
/// border and large radius, tappable as a whole.
class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.highlight = false,
    this.padding,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Accent-tinted surface for primary actions (e.g. Navigation).
  final bool highlight;
  final EdgeInsetsGeometry? padding;

  static const BorderRadius radius = AppRadius.xlAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final gradient = highlight
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(scheme.primary.withValues(alpha: 0.28), scheme.surfaceContainerHigh),
              Color.alphaBlend(scheme.primary.withValues(alpha: 0.08), scheme.surfaceContainer),
            ],
          )
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.surfaceContainerHigh, scheme.surfaceContainer],
          );
    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: radius,
            border: Border.all(
              color: highlight ? scheme.primary.withValues(alpha: 0.45) : scheme.outlineVariant,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            // Tighter padding on small tiles (short head units) leaves room
            // for content instead of empty margin.
            child: LayoutBuilder(
              builder: (context, constraints) => Padding(
                padding:
                    padding ??
                    EdgeInsets.all(
                      constraints.maxHeight < 110 || constraints.maxWidth < 140
                          ? AppSpacing.md
                          : AppSpacing.lg,
                    ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase caption with an icon, at the top of a tile.
class TileHeader extends StatelessWidget {
  const TileHeader({required this.icon, required this.label, this.trailing, super.key});

  final IconData icon;
  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.4);
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.primary),
        const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
        Expanded(
          child: Text(
            label.toUpperCase(),
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// One-line muted status, e.g. "Searching GPS".
class TileCaption extends StatelessWidget {
  const TileCaption(this.text, {this.color, this.textAlign, super.key});

  final String text;
  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    textAlign: textAlign,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
  );
}

/// A large numeral that shrinks to fit its box, never overflows.
class FittedValue extends StatelessWidget {
  const FittedValue(
    this.text, {
    required this.style,
    this.alignment = Alignment.centerLeft,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(text, style: style, maxLines: 1),
  );
}
