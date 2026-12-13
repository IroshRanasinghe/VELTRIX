import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../formatting/dashboard_format.dart';
import 'acceleration_tone.dart';

/// The Cockpit speedometer (mockup 04): a thick 270 degree arc with the gap at
/// the bottom, scale labels and dots inside it, the true speed centred in the
/// numeral face, the unit and source under it, and the heading as a pill.
///
/// Pure: it renders what it is given. The needle clamps at the scale maximum
/// but the number is the real speed. With no speed source the arc rests empty
/// in the muted colour and the number is a dash. Only the [CustomPaint]
/// repaints when the speed changes; see [TelemetrySpeedGauge] for the wiring.
class SpeedGauge extends StatelessWidget {
  const SpeedGauge({
    required this.speedKmh,
    required this.units,
    required this.coloured,
    required this.tone,
    this.maxKmh = 200,
    this.sourceLabel = 'GPS',
    this.headingDegrees,
    super.key,
  });

  /// Speed from the real source in km/h (converted for mph), or `null` for none.
  final double? speedKmh;
  final UnitSystem units;

  /// The "speed-coloured gauge" setting: amber while accelerating.
  final bool coloured;
  final GaugeTone tone;

  /// Metric scale maximum. The mph scale always tops at [imperialMax].
  final double maxKmh;

  /// Where the speed comes from, shown after the unit ("GPS").
  final String sourceLabel;

  /// Heading in degrees, or `null` to hide the pill (never invented).
  final double? headingDegrees;

  static const double imperialMax = 110;
  static const double _kmPerMile = 1.609344;

  /// Below this the car is parked: GPS jitter reads 0 (as `MovingDetector`).
  static const double parkedKmh = 3;

  bool get _metric => units == UnitSystem.metric;

  /// The speed in the shown unit, with parked jitter zeroed.
  double? get _shown {
    final kmh = speedKmh;
    if (kmh == null) return null;
    if (kmh < parkedKmh) return 0;
    return _metric ? kmh : kmh / _kmPerMile;
  }

  double get _scaleMax => _metric ? maxKmh : imperialMax;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shown = _shown;
    final unit = DashboardFormat.speedUnit(units);
    final heading = headingDegrees;
    final amber = coloured && tone == GaugeTone.accelerating;
    final fill = shown == null
        ? colors.onSurfaceVariant.withValues(alpha: 0.5)
        : (amber ? context.semanticColors.warning : colors.primary);
    final step = _metric ? 40 : 20;

    return Semantics(
      label: shown == null ? 'Speed unavailable' : 'Speed ${shown.round()} $unit',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.biggest.shortestSide;
            final labelStyle = AppTypography.numeral(
              fontSize: side * 0.04,
              fontWeight: FontWeight.w400,
              color: colors.onSurfaceVariant,
            );
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: SpeedGaugePainter(
                      fraction: shown == null ? 0 : (shown / _scaleMax).clamp(0.0, 1.0),
                      scaleMax: _scaleMax,
                      labelStep: step,
                      minorStep: step / 2,
                      fillColor: fill,
                      trackColor: colors.outlineVariant,
                      dotColor: colors.onSurfaceVariant.withValues(alpha: 0.35),
                      fadeColor: colors.surface,
                      labelStyle: labelStyle,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(side * 0.2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          shown == null ? '—' : '${shown.round()}',
                          maxLines: 1,
                          style: AppTypography.numeral(
                            fontSize: side * 0.43,
                            fontWeight: FontWeight.w500,
                            color: shown == null
                                ? colors.onSurfaceVariant.withValues(alpha: 0.6)
                                : colors.onSurface,
                          ).copyWith(letterSpacing: side * -0.03),
                        ),
                        SizedBox(height: side * 0.03),
                        Text(
                          '${unit.toUpperCase()} · ${sourceLabel.toUpperCase()}',
                          maxLines: 1,
                          style: context.textStyles.labelSmall?.copyWith(
                            fontSize: side * 0.03,
                            letterSpacing: side * 0.006,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (heading != null) ...[
                          SizedBox(height: side * 0.03),
                          _HeadingPill(degrees: heading, side: side),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeadingPill extends StatelessWidget {
  const _HeadingPill({required this.degrees, required this.side});

  final double degrees;
  final double side;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = '${DashboardFormat.cardinal(degrees)} ${degrees.round() % 360}°';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side * 0.035, vertical: side * 0.015),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.adjust_rounded, size: side * 0.04, color: colors.primary),
            SizedBox(width: side * 0.015),
            Text(
              text,
              maxLines: 1,
              style: AppTypography.numeral(
                fontSize: side * 0.042,
                fontWeight: FontWeight.w500,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws the arc, the dots and the scale labels. [fraction] is the clamped
/// needle position from 0 to 1 along the 270 degree sweep.
class SpeedGaugePainter extends CustomPainter {
  const SpeedGaugePainter({
    required this.fraction,
    required this.scaleMax,
    required this.labelStep,
    required this.minorStep,
    required this.fillColor,
    required this.trackColor,
    required this.dotColor,
    required this.fadeColor,
    required this.labelStyle,
  });

  final double fraction;
  final double scaleMax;
  final int labelStep;
  final double minorStep;
  final Color fillColor;
  final Color trackColor;
  final Color dotColor;

  /// The surface the fill gradient darkens towards along the arc.
  final Color fadeColor;
  final TextStyle labelStyle;

  static const double _start = 3 * math.pi / 4;
  static const double _sweep = 3 * math.pi / 2;
  static const double _capLead = 0.2;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final stroke = side * 0.055;
    final radius = side / 2 - stroke / 2 - side * 0.01;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawArc(rect, _start, _sweep, false, track);

    if (fraction > 0) {
      final fill = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          // Starts a little before the arc so the round cap is not wrapped
          // round to the far end of the gradient.
          startAngle: 0,
          endAngle: _sweep * fraction + _capLead,
          colors: [fillColor, fillColor, Color.lerp(fillColor, fadeColor, 0.45)!],
          stops: [0, _capLead / (_sweep * fraction + _capLead), 1],
          transform: const GradientRotation(_start - _capLead),
        ).createShader(rect);
      canvas.drawArc(rect, _start, _sweep * fraction, false, fill);
    } else {
      // At rest: just the round cap at the start of the arc.
      final cap = center + Offset.fromDirection(_start, radius);
      canvas.drawCircle(cap, stroke / 2, Paint()..color = fillColor);
    }

    final ringRadius = radius - stroke / 2 - side * 0.025;
    final dot = Paint()..color = dotColor;
    // Fine dots every sixteenth of a label step; the minor ticks are larger.
    final dotStep = labelStep / 16;
    for (var v = 0.0; v <= scaleMax + 0.001; v += dotStep) {
      final isLabel = (v % labelStep).abs() < 0.001 && v > 0;
      final isMinor = (v % minorStep).abs() < 0.001;
      final angle = _start + _sweep * (v / scaleMax);
      final at = center + Offset.fromDirection(angle, ringRadius);
      if (isLabel) {
        final painter = TextPainter(
          text: TextSpan(text: v.round().toString(), style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
        painter.dispose();
      } else if (v > 0) {
        canvas.drawCircle(at, side * (isMinor ? 0.003 : 0.002), dot);
      }
    }
  }

  @override
  bool shouldRepaint(SpeedGaugePainter old) =>
      fraction != old.fraction ||
      scaleMax != old.scaleMax ||
      fillColor != old.fillColor ||
      trackColor != old.trackColor ||
      dotColor != old.dotColor ||
      fadeColor != old.fadeColor ||
      labelStyle != old.labelStyle;
}

/// The [SpeedGauge] wired to [TelemetryCubit]. Only a NEW speed reading feeds
/// the acceleration tone, and the tone falls back to steady when readings stop
/// for longer than the window (a stalled GPS never leaves the gauge amber).
class TelemetrySpeedGauge extends StatefulWidget {
  const TelemetrySpeedGauge({
    required this.units,
    required this.coloured,
    this.maxKmh = 200,
    this.now = DateTime.now,
    super.key,
  });

  final UnitSystem units;
  final bool coloured;
  final double maxKmh;

  /// The clock readings are stamped with; a seam for tests.
  final DateTime Function() now;

  @override
  State<TelemetrySpeedGauge> createState() => _TelemetrySpeedGaugeState();
}

typedef _Reading = ({double? speedMps, double? heading});

class _TelemetrySpeedGaugeState extends State<TelemetrySpeedGauge> {
  final _tone = AccelerationTone();
  GaugeTone _current = GaugeTone.steady;
  late _Reading _reading;
  Timer? _stale;

  static _Reading _select(TelemetryState state) {
    final live = state.isAvailable && state.fix != null;
    return (speedMps: live ? state.speedMps : null, heading: live ? state.headingDegrees : null);
  }

  @override
  void initState() {
    super.initState();
    _reading = _select(context.read<TelemetryCubit>().state);
    _current = _tone.update(_reading.speedMps, widget.now());
    _armStale();
  }

  void _onReading(_Reading reading) {
    setState(() {
      _reading = reading;
      _current = _tone.update(reading.speedMps, widget.now());
    });
    _armStale();
  }

  void _armStale() {
    _stale?.cancel();
    _stale = _isLive ? Timer(_tone.window, _onStale) : null;
  }

  bool get _isLive => _reading.speedMps != null;

  void _onStale() {
    if (!mounted) return;
    setState(() => _current = GaugeTone.steady);
  }

  @override
  void dispose() {
    _stale?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TelemetryCubit, TelemetryState>(
      listenWhen: (a, b) => _select(a) != _select(b),
      listener: (context, state) => _onReading(_select(state)),
      child: Builder(
        builder: (context) {
          final mps = _reading.speedMps;
          return SpeedGauge(
            speedKmh: mps == null ? null : mps * 3.6,
            units: widget.units,
            coloured: widget.coloured,
            tone: _current,
            maxKmh: widget.maxKmh,
            headingDegrees: _reading.heading,
          );
        },
      ),
    );
  }
}
