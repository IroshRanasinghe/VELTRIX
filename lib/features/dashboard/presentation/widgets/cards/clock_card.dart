import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../formatting/dashboard_format.dart';
import '../dashboard_panel.dart';

/// Digital clock and date from the system clock.
class ClockCard extends StatefulWidget {
  const ClockCard({required this.use24Hour, this.showSeconds = false, this.onTap, super.key});

  final bool use24Hour;
  final bool showSeconds;

  /// Tapping toggles 12/24-hour format.
  final VoidCallback? onTap;

  @override
  State<ClockCard> createState() => _ClockCardState();
}

class _ClockCardState extends State<ClockCard> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(ClockCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showSeconds != widget.showSeconds) _schedule();
  }

  /// Wakes exactly at the next visible change (second or minute boundary)
  /// instead of polling, so the display never lags and idles cheaply.
  void _schedule() {
    _timer?.cancel();
    final now = DateTime.now();
    final untilNext = widget.showSeconds
        ? Duration(milliseconds: 1000 - now.millisecond)
        : Duration(seconds: 60 - now.second, milliseconds: -now.millisecond);
    _timer = Timer(untilNext, () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final time = DashboardFormat.time(
      _now,
      use24Hour: widget.use24Hour,
      seconds: widget.showSeconds,
    );
    return DashboardPanel(
      onTap: widget.onTap,
      semanticLabel: 'Clock, $time, ${DashboardFormat.date(_now)}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final density = TileDensity.of(constraints);
          final timeStyle = text.displayLarge?.copyWith(
            fontSize: 200, // scaled down by FittedValue to the available box
            fontWeight: FontWeight.w200,
            letterSpacing: -4,
            height: 1,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(child: FittedValue(time, style: timeStyle)),
                    if (!widget.use24Hour) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        DashboardFormat.dayPeriod(_now),
                        style: text.titleMedium?.copyWith(color: scheme.primary),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: density.isCompact ? AppSpacing.xxs : AppSpacing.sm),
              Text(
                DashboardFormat.date(_now, short: constraints.maxWidth < 260),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (density.isCompact ? text.bodyMedium : text.titleMedium)?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
