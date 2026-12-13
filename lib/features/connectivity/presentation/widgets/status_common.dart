import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../dashboard/presentation/widgets/home_common.dart';

/// The Status and GPS screens' 64 dp bar (mockup `.sbar`): back, a 20 px
/// semi-bold title, an optional muted subtitle and a chip on the right.
class StatusHeader extends StatelessWidget {
  const StatusHeader({
    required this.title,
    required this.onBack,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onBack;

  static const double height = 64;
  static const double _titleSize = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final subtitle = this.subtitle;
    final trailing = this.trailing;
    return Container(
      constraints: const BoxConstraints(minHeight: height),
      padding: const EdgeInsets.only(left: AppSpacing.xs, right: AppSpacing.lg),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            IconButton(
              onPressed: onBack,
              tooltip: 'Back',
              icon: Icon(Icons.arrow_back_rounded, color: colors.onSurface),
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge?.copyWith(
                        fontSize: _titleSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(width: AppSpacing.lg),
                    Flexible(
                      flex: 2,
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const DemoBadge(),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              // The chip gives way before the title does.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.5),
                child: trailing,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Mockup `.chip` with a coloured dot: "● 4 of 6 sources available".
/// Informational, not a button.
class DotChip extends StatelessWidget {
  const DotChip({required this.text, required this.dotColor, super.key});

  final String text;
  final Color dotColor;

  /// Mockup `.chip`: 7 × 13 px padding, 13 px text, 6 px gap.
  static const double _labelSize = 13;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 1,
        vertical: AppSpacing.sm - 1,
      ),
      decoration: ShapeDecoration(
        color: colors.surfaceContainerHigh,
        shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSpacing.sm + AppSpacing.xxs,
            height: AppSpacing.sm + AppSpacing.xxs,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.bodySmall?.copyWith(
                color: colors.onSurface,
                fontSize: _labelSize,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rebuilds [builder] once a second with the current time, for ages such
/// as "Fix 3 s ago" (the state holds only the fix time).
class SecondTicker extends StatefulWidget {
  const SecondTicker({required this.builder, this.now = DateTime.now, super.key});

  final Widget Function(BuildContext context, DateTime now) builder;
  final DateTime Function() now;

  @override
  State<SecondTicker> createState() => _SecondTickerState();
}

class _SecondTickerState extends State<SecondTicker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, widget.now());
}

/// A rounded-rectangle dashed outline (mockup 11's OBD-II card,
/// `border-style: dashed`).
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final rect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5),
      Radius.circular(radius),
    );
    for (final metric in (Path()..addRRect(rect)).computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// Mockup `.label`: 11 px, uppercase, 0.16 em tracking, muted, regular
/// (the GPS page's tile and chart labels).
class StatusLabel extends StatelessWidget {
  const StatusLabel(this.text, {super.key});

  final String text;

  static const double _size = 11;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.textStyles.labelSmall?.copyWith(
      fontSize: _size,
      fontWeight: FontWeight.w400,
      letterSpacing: _size * 0.16,
      color: context.colors.onSurfaceVariant,
    ),
  );
}
