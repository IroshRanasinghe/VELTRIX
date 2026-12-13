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

/// Surface every dashboard widget sits on (mockup `.panel`: s2 fill,
/// hairline border, 20 px corners), tappable as a whole.
class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.highlight = false,
    this.dashed = false,
    this.padding,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Accent-tinted surface for primary actions (e.g. Navigation).
  final bool highlight;

  /// Dashed border: a panel waiting for something to show (mockup 05's
  /// "Nothing playing").
  final bool dashed;
  final EdgeInsetsGeometry? padding;

  static const BorderRadius radius = AppRadius.panelAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderColor = highlight ? scheme.primary.withValues(alpha: 0.45) : scheme.outlineVariant;
    final panel = Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: BoxDecoration(
          color: highlight ? null : scheme.surfaceContainer,
          gradient: highlight
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      scheme.primary.withValues(alpha: 0.28),
                      scheme.surfaceContainerHigh,
                    ),
                    Color.alphaBlend(
                      scheme.primary.withValues(alpha: 0.08),
                      scheme.surfaceContainer,
                    ),
                  ],
                )
              : null,
          borderRadius: radius,
          border: dashed ? null : Border.all(color: borderColor),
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
    );
    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticLabel,
      child: dashed
          ? CustomPaint(
              foregroundPainter: _DashedBorderPainter(color: borderColor, radius: radius),
              child: panel,
            )
          : panel,
    );
  }
}

/// A 1 px dashed rounded-rectangle outline (CSS `border-style: dashed`).
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final BorderRadius radius;

  /// Dash and gap lengths, as browsers draw a 1 px dashed border.
  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()..addRRect(radius.toRRect(Offset.zero & size).deflate(0.5));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color || old.radius != radius;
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
