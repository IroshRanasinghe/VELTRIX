import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/demo/demo_data.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Amber "DEMO DATA" pill, shown only while simulated data sources are in
/// use (see `AppConfig.useDemoData`). Put it on every panel they feed.
class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});

  @override
  Widget build(BuildContext context) {
    if (!DemoDataScope.of(context)) return const SizedBox.shrink();
    final color = context.semanticColors.warning;
    return Semantics(
      label: 'Demo data, not live',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: ExcludeSemantics(
          child: Text(
            'DEMO DATA',
            style: context.textStyles.labelSmall?.copyWith(
              color: color,
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase eyebrow label, e.g. "SPEED · GPS" (mockup `.label`:
/// 11 px, regular weight, 0.16 em letter-spacing, muted).
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {this.color, super.key});

  final String text;

  /// Defaults to the muted text colour.
  final Color? color;

  static const double fontSize = 11;

  /// 0.16 em at [fontSize].
  static const double letterSpacing = 1.76;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.textStyles.labelSmall?.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      letterSpacing: letterSpacing,
      color: color ?? context.colors.onSurfaceVariant,
    ),
  );
}

/// Pill with an icon and a one-line message. Tappable chips (with
/// [onTap]) explain a problem and fix it, e.g. "Tap to allow location".
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.icon,
    required this.label,
    this.onTap,
    this.color,
    this.dense = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.colors.onSurfaceVariant;
    return Material(
      color: context.colors.surfaceContainerHigh,
      shape: StadiumBorder(side: BorderSide(color: tint.withValues(alpha: 0.35))),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          // Tappable chips keep a touch-sized height.
          constraints: BoxConstraints(minHeight: onTap == null || dense ? 32 : 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: tint),
                const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.labelMedium?.copyWith(color: tint),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rebuilds exactly when the visible time changes (each minute, or each
/// second with [seconds]) instead of polling.
class NowBuilder extends StatefulWidget {
  const NowBuilder({required this.builder, this.seconds = false, super.key});

  final Widget Function(BuildContext context, DateTime now) builder;
  final bool seconds;

  @override
  State<NowBuilder> createState() => _NowBuilderState();
}

class _NowBuilderState extends State<NowBuilder> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(NowBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seconds != widget.seconds) _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final now = DateTime.now();
    final untilNext = widget.seconds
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
  Widget build(BuildContext context) => widget.builder(context, _now);
}

/// "Good morning" / "Good afternoon" / "Good evening" for [time].
String greetingFor(DateTime time) => switch (time.hour) {
  >= 5 && < 12 => 'Good morning',
  >= 12 && < 17 => 'Good afternoon',
  _ => 'Good evening',
};
