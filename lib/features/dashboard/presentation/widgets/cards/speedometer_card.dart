import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../dashboard_panel.dart';
import '../location_status.dart';

/// GPS speed: an arc gauge with a large digital readout, or the readout
/// alone when the tile is small.
class SpeedometerCard extends StatelessWidget {
  const SpeedometerCard({required this.units, this.onOpen, super.key});

  final UnitSystem units;

  /// Opens a fuller driving view when location is working.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final state = telemetry.state;
    final problem = locationProblem(state);
    final speed = state.speedMps == null ? null : DashboardFormat.speed(state.speedMps!, units);
    final unit = DashboardFormat.speedUnit(units);
    return DashboardPanel(
      onTap: state.isAvailable ? onOpen : telemetry.resolve,
      semanticLabel: speed == null
          ? 'Speed unavailable. ${problem ?? ''}'
          : 'Speed ${speed.round()} $unit',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showGauge = constraints.maxWidth >= 150 && constraints.maxHeight >= 150;
          // Animate the number and arc together so they never disagree.
          return TweenAnimationBuilder<double>(
            tween: Tween(end: speed ?? 0),
            duration: AppDurations.slow,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => showGauge
                ? _GaugeLayout(
                    value: value,
                    hasValue: speed != null,
                    scale: DashboardFormat.speedScale(units),
                    unit: unit,
                    caption: problem,
                  )
                : _CompactLayout(
                    value: value,
                    hasValue: speed != null,
                    scale: DashboardFormat.speedScale(units),
                    unit: unit,
                    caption: problem,
                  ),
          );
        },
      ),
    );
  }
}

TextStyle? _numberStyle(BuildContext context) => Theme.of(context).textTheme.displayLarge?.copyWith(
  fontSize: 160,
  fontWeight: FontWeight.w300,
  letterSpacing: -4,
  height: 1,
);

class _GaugeLayout extends StatelessWidget {
  const _GaugeLayout({
    required this.value,
    required this.hasValue,
    required this.scale,
    required this.unit,
    required this.caption,
  });

  final double value;
  final bool hasValue;
  final double scale;
  final String unit;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(
          painter: SpeedGaugePainter(
            fraction: hasValue ? value / scale : 0,
            track: scheme.onSurface.withValues(alpha: 0.08),
            tick: scheme.onSurfaceVariant.withValues(alpha: 0.5),
            accent: scheme.primary,
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final inset = box.maxWidth * 0.2;
              return Padding(
                padding: EdgeInsets.fromLTRB(inset, inset * 1.05, inset, inset * 0.55),
                child: Column(
                  children: [
                    Expanded(
                      flex: 5,
                      child: FittedValue(
                        hasValue ? '${value.round()}' : '--',
                        alignment: Alignment.center,
                        style: _numberStyle(context),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: FittedValue(
                        caption ?? unit.toUpperCase(),
                        alignment: Alignment.topCenter,
                        style: (caption == null ? text.labelLarge : text.bodyMedium)?.copyWith(
                          color: caption == null ? scheme.primary : scheme.onSurfaceVariant,
                          letterSpacing: caption == null ? 2 : 0,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CompactLayout extends StatelessWidget {
  const _CompactLayout({
    required this.value,
    required this.hasValue,
    required this.scale,
    required this.unit,
    required this.caption,
  });

  final double value;
  final bool hasValue;
  final double scale;
  final String unit;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedValue(
                  hasValue ? '${value.round()}' : '--',
                  style: _numberStyle(context),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  unit,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.primary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (caption != null)
          TileCaption(caption!)
        else
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: (value / scale).clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: scheme.onSurface.withValues(alpha: 0.08),
            ),
          ),
      ],
    );
  }
}

/// 270° arc gauge: track, graduated ticks, and a glowing value arc.
class SpeedGaugePainter extends CustomPainter {
  const SpeedGaugePainter({
    required this.fraction,
    required this.track,
    required this.tick,
    required this.accent,
  });

  final double fraction;
  final Color track;
  final Color tick;
  final Color accent;

  static const double _start = math.pi * 0.75; // 135°, lower-left
  static const double _sweep = math.pi * 1.5; // 270°
  static const int _ticks = 44;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final stroke = side * 0.055;
    final center = size.center(Offset.zero);
    final radius = side / 2 - stroke;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final value = fraction.clamp(0.0, 1.0);

    canvas.drawArc(
      rect,
      _start,
      _sweep,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    // Graduations inside the track; every fourth is a major tick.
    final tickPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..color = tick;
    for (var i = 0; i <= _ticks; i++) {
      final major = i % 4 == 0;
      final angle = _start + _sweep * i / _ticks;
      final outer = radius - stroke * 1.1;
      final inner = outer - (major ? stroke * 0.9 : stroke * 0.45);
      final direction = Offset(math.cos(angle), math.sin(angle));
      tickPaint
        ..strokeWidth = major ? stroke * 0.16 : stroke * 0.09
        ..color = i / _ticks <= value ? accent.withValues(alpha: 0.9) : tick;
      canvas.drawLine(center + direction * inner, center + direction * outer, tickPaint);
    }

    if (value <= 0) return;
    final sweep = _sweep * value;
    // Angles past 2π would clamp, so sweep from 0 and rotate into place.
    final gradient = SweepGradient(
      endAngle: _sweep,
      colors: [accent.withValues(alpha: 0.35), accent],
      transform: const GradientRotation(_start),
    ).createShader(rect);
    // Glow beneath, crisp arc on top.
    canvas
      ..drawArc(
        rect,
        _start,
        sweep,
        false,
        Paint()
          ..color = accent.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 1.6
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 0.8),
      )
      ..drawArc(
        rect,
        _start,
        sweep,
        false,
        Paint()
          ..shader = gradient
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(SpeedGaugePainter old) =>
      old.fraction != fraction || old.track != track || old.tick != tick || old.accent != accent;
}
