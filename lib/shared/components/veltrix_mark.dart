import 'package:flutter/material.dart';

import '../../app/theme/app_semantic_colors.dart';
import '../../core/constants/app_constants.dart';

/// The VELTRIX "V" mark (mockups 23 and the status bar): a chevron
/// with a smaller one inside it, drawn in code. The outer chevron is the
/// brand Ion; the inner one follows the theme's text colour.
class VeltrixMark extends StatelessWidget {
  const VeltrixMark({this.size = 64, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: '${AppConstants.appName} logo',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(
          // The brand chevron is bright Ion in every theme (mockup `#mark`).
          outer: Theme.of(context).extension<AppSemanticColors>()?.brandMark ?? colors.primary,
          inner: colors.onSurface.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

/// Mockup symbol `#mark` on a 40-unit grid: `M6 8 L20 32 L34 8` (stroke 4)
/// and `M13 8 L20 20 L27 8` (stroke 2.5).
class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.outer, required this.inner});

  final Color outer;
  final Color inner;

  static const double _grid = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / _grid;
    Offset at(double x, double y) => Offset(x * unit, y * unit);
    Path chevron(double left, double bottom, double right) => Path()
      ..moveTo(at(left, 8).dx, at(left, 8).dy)
      ..lineTo(at(20, bottom).dx, at(20, bottom).dy)
      ..lineTo(at(right, 8).dx, at(right, 8).dy);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * unit;
    canvas
      ..drawPath(chevron(6, 32, 34), stroke(outer, 4))
      ..drawPath(chevron(13, 20, 27), stroke(inner, 2.5));
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) =>
      oldDelegate.outer != outer || oldDelegate.inner != inner;
}
