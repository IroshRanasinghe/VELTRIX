import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../formatting/dashboard_format.dart';
import 'home_common.dart';

/// Home's one-line top strip where there is no status bar: the greeting
/// at the left, the clock at the right (tap to switch between 12 and 24
/// hour).
///
/// - Short landscape (mockup 25): "Good evening · Sat 12 Dec" in small
///   muted text and a small clock.
/// - Phones (mockup 26, [phone]): the greeting alone, larger, and a larger
///   clock.
///
/// [speed], when given, sits centred between the greeting and the clock
/// (Atlas on short screens, whose content has no speed card).
class HomeTopStrip extends StatelessWidget {
  const HomeTopStrip({
    required this.use24Hour,
    required this.onToggleClock,
    this.phone = false,
    this.speed,
    super.key,
  });

  final bool use24Hour;
  final VoidCallback onToggleClock;
  final bool phone;
  final Widget? speed;

  static const Key clockKey = ValueKey('home-top-strip-clock');

  /// Mockup 25 (×1.2 for 1280×480): 13 px muted text, an 18 px clock.
  /// Mockup 26 (×1.3 for 390 dp): a 16 px greeting, a 28 px clock.
  static const double _shortText = 15;
  static const double _shortClock = 22;
  static const double _phoneText = 20;
  static const double _phoneClock = 36;

  @override
  Widget build(BuildContext context) => NowBuilder(
    builder: (context, now) {
      final colors = context.colors;
      final greeting = phone
          ? greetingFor(now)
          : '${greetingFor(now)} · ${DashboardFormat.date(now, short: true)}';
      final clock = _Clock(
        now: now,
        use24Hour: use24Hour,
        onTap: onToggleClock,
        fontSize: phone ? _phoneClock : _shortClock,
      );
      return Row(
        children: [
          Expanded(
            child: Text(
              greeting,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.bodyMedium?.copyWith(
                fontSize: phone ? _phoneText : _shortText,
                fontWeight: phone ? FontWeight.w500 : FontWeight.w400,
                color: phone ? colors.onSurface : colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          if (speed case final speed?) ...[
            speed,
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: clock),
            ),
          ] else
            clock,
        ],
      );
    },
  );
}

class _Clock extends StatelessWidget {
  const _Clock({
    required this.now,
    required this.use24Hour,
    required this.onTap,
    required this.fontSize,
  });

  final DateTime now;
  final bool use24Hour;
  final VoidCallback onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final time = DashboardFormat.time(now, use24Hour: use24Hour);
    final period = use24Hour ? null : DashboardFormat.dayPeriod(now);
    return Semantics(
      key: HomeTopStrip.clockKey,
      button: true,
      label:
          'Clock $time${period == null ? '' : ' $period'}. '
          'Tap to switch between 12 and 24 hour',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        // The digits stay small; the target keeps its touch size.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Center(
              widthFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    time,
                    maxLines: 1,
                    style: AppTypography.numeral(fontSize: fontSize, color: colors.onSurface),
                  ),
                  if (period != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      period,
                      maxLines: 1,
                      style: AppTypography.numeral(
                        fontSize: fontSize * 0.5,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
