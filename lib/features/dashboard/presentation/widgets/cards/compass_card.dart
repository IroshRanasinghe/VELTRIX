import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../dashboard_panel.dart';
import '../location_status.dart';

/// Direction of travel from GPS. A magnetometer is unreliable inside a car
/// (steel body, electronics), so GPS course is used; it needs movement.
class CompassCard extends StatelessWidget {
  const CompassCard({super.key});

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final state = telemetry.state;
    final heading = state.headingDegrees;
    final caption = locationProblem(state) ?? (heading == null ? 'Drive to show heading' : null);
    return DashboardPanel(
      onTap: state.isAvailable ? null : telemetry.resolve,
      semanticLabel: heading == null
          ? 'Compass. ${caption ?? ''}'
          : 'Heading ${DashboardFormat.heading(heading)} ${DashboardFormat.cardinal(heading)}',
      padding: const EdgeInsets.all(AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showCaption = caption != null && constraints.maxHeight >= 150;
          return Column(
            children: [
              Expanded(
                child: Center(child: _Dial(heading: heading)),
              ),
              if (showCaption) ...[
                const SizedBox(height: AppSpacing.xs),
                TileCaption(caption, textAlign: TextAlign.center),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Dial extends StatefulWidget {
  const _Dial({required this.heading});

  final double? heading;

  @override
  State<_Dial> createState() => _DialState();
}

class _DialState extends State<_Dial> {
  /// Unwrapped rotation in turns, so 350° → 10° rotates 20°, not 340°.
  double _turns = 0;

  @override
  void initState() {
    super.initState();
    _turns = -(widget.heading ?? 0) / 360;
  }

  @override
  void didUpdateWidget(_Dial oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.heading;
    if (next == null || next == oldWidget.heading) return;
    final current = (-_turns * 360) % 360;
    final delta = ((next - current + 540) % 360) - 180;
    _turns -= delta / 360;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final heading = widget.heading;
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedRotation(
            turns: _turns,
            duration: AppDurations.slow,
            curve: Curves.easeOutCubic,
            child: CustomPaint(
              painter: CompassDialPainter(
                ring: scheme.onSurface.withValues(alpha: heading == null ? 0.05 : 0.08),
                tick: scheme.onSurfaceVariant.withValues(alpha: heading == null ? 0.35 : 0.6),
                north: scheme.error,
                label: heading == null ? scheme.onSurfaceVariant : scheme.onSurface,
              ),
            ),
          ),
          CustomPaint(painter: _LubberLinePainter(color: scheme.primary)),
          FractionallySizedBox(
            widthFactor: 0.46,
            heightFactor: 0.4,
            child: Column(
              children: [
                Expanded(
                  flex: 3,
                  child: FittedValue(
                    heading == null ? '—' : DashboardFormat.heading(heading),
                    alignment: Alignment.bottomCenter,
                    style: text.displaySmall?.copyWith(fontWeight: FontWeight.w300),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: FittedValue(
                    heading == null ? '' : DashboardFormat.cardinal(heading),
                    alignment: Alignment.topCenter,
                    style: text.titleMedium?.copyWith(color: scheme.primary, letterSpacing: 2),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rotating compass rose: degree ticks and cardinal letters.
class CompassDialPainter extends CustomPainter {
  const CompassDialPainter({
    required this.ring,
    required this.tick,
    required this.north,
    required this.label,
  });

  final Color ring;
  final Color tick;
  final Color north;
  final Color label;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final center = size.center(Offset.zero);
    final radius = side / 2 * 0.92;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.1,
    );

    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var deg = 0; deg < 360; deg += 10) {
      final major = deg % 90 == 0;
      final angle = (deg - 90) * math.pi / 180;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final outer = radius + side * 0.04;
      final inner = outer - (major ? side * 0.08 : side * 0.045);
      paint
        ..color = deg == 0 ? north : tick
        ..strokeWidth = major ? side * 0.014 : side * 0.008;
      canvas.drawLine(center + direction * inner, center + direction * outer, paint);
    }

    const letters = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    for (final MapEntry(key: deg, value: letter) in letters.entries) {
      final angle = (deg - 90) * math.pi / 180;
      final position = center + Offset(math.cos(angle), math.sin(angle)) * (radius - side * 0.15);
      final painter = TextPainter(
        text: TextSpan(
          text: letter,
          style: TextStyle(
            color: deg == 0 ? north : label,
            fontSize: side * 0.09,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(deg * math.pi / 180) // letters face outward, like a real card
        ..translate(-painter.width / 2, -painter.height / 2);
      painter.paint(canvas, Offset.zero);
      canvas.restore();
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(CompassDialPainter old) =>
      old.ring != ring || old.tick != tick || old.north != north || old.label != label;
}

/// Fixed marker at the top showing the direction of travel.
class _LubberLinePainter extends CustomPainter {
  const _LubberLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final top = size.center(Offset.zero).dy - side / 2;
    final cx = size.width / 2;
    final w = side * 0.045;
    final path = Path()
      ..moveTo(cx, top + side * 0.1)
      ..lineTo(cx - w, top)
      ..lineTo(cx + w, top)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LubberLinePainter old) => old.color != color;
}
