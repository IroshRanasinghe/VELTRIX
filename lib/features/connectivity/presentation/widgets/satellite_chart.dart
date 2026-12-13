import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../domain/entities/satellite_signal.dart';
import '../formatting/status_format.dart';

/// Mockup 12's per-satellite bars: the signal (dB-Hz) above each bar, the
/// satellite's label below. Used satellites in an Ion gradient, heard-only
/// ones muted. Scrolls sideways when there are too many to fit.
class SatelliteChart extends StatelessWidget {
  const SatelliteChart({required this.satellites, super.key});

  /// In chart order (used first, strongest first).
  final List<SatelliteSignal> satellites;

  /// Signal at full bar height. The mockup draws 6 px per dB-Hz in a
  /// ~515 px bar area at 1280 × 720, leaving headroom above the strongest
  /// bar.
  static const double fullScaleDbHz = 85;

  /// Mockup: 7 px gaps, 10 px labels, 4 px between label and bar.
  static const double _gap = 7;
  static const double _labelSize = 10;
  static const double _labelGap = AppSpacing.xs;
  static const double _minBarWidth = 16;

  static const ValueKey<String> usedBarKey = ValueKey('satellite-bar-used');
  static const ValueKey<String> heardBarKey = ValueKey('satellite-bar-heard');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final labelStyle = context.textStyles.labelSmall?.copyWith(
      fontSize: _labelSize,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: colors.onSurfaceVariant,
    );
    final usedTop = colors.primary;
    // Mockup gradient #00D1FF → #0077A8: the accent at two-thirds of its
    // lightness at the bottom.
    final hsl = HSLColor.fromColor(colors.primary);
    final usedBottom = hsl.withLightness(hsl.lightness * 0.66).toColor();
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = satellites.length;
        final natural = (constraints.maxWidth - _gap * (count - 1)) / count;
        final scrolls = natural < _minBarWidth;
        final barWidth = scrolls ? _minBarWidth : natural;
        final labelHeight = MediaQuery.textScalerOf(context).scale(_labelSize) * 1.4;
        final barArea = (constraints.maxHeight - 2 * (labelHeight + _labelGap)).clamp(
          0.0,
          double.infinity,
        );
        final bars = Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, s) in satellites.indexed) ...[
              if (i > 0) const SizedBox(width: _gap),
              SizedBox(
                width: barWidth,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _label('${s.cn0.round()}', labelStyle, labelHeight),
                    const SizedBox(height: _labelGap),
                    Container(
                      key: s.usedInFix ? usedBarKey : heardBarKey,
                      height: (s.cn0 / fullScaleDbHz).clamp(0.0, 1.0) * barArea,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                          bottom: Radius.circular(2),
                        ),
                        color: s.usedInFix ? null : colors.outlineVariant,
                        gradient: s.usedInFix
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [usedTop, usedBottom],
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: _labelGap),
                    _label(
                      StatusFormat.satelliteLabel(s.constellation, s.svid),
                      labelStyle,
                      labelHeight,
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
        final chart = Semantics(
          label:
              '${satellites.where((s) => s.usedInFix).length} satellites used, '
              '${satellites.length} heard',
          child: ExcludeSemantics(child: bars),
        );
        if (!scrolls) return chart;
        return SingleChildScrollView(scrollDirection: Axis.horizontal, child: chart);
      },
    );
  }

  static Widget _label(String text, TextStyle? style, double height) => SizedBox(
    height: height,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, style: style),
    ),
  );
}

/// The chart's legend (mockup: "■ used for position   ■ heard").
class SatelliteLegend extends StatelessWidget {
  const SatelliteLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.textStyles.labelSmall?.copyWith(
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: colors.onSurfaceVariant,
    );
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ),
      ],
    );
    return Wrap(
      spacing: AppSpacing.md + AppSpacing.xxs,
      runSpacing: AppSpacing.xxs,
      children: [item(colors.primary, 'used for position'), item(colors.outline, 'heard')],
    );
  }
}
