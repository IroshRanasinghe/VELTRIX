import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../settings/presentation/widgets/settings_rows.dart';
import '../../domain/entities/source_status.dart';
import '../formatting/status_format.dart';
import 'status_common.dart';

/// One source on the Status screen (mockup 11 `.panel`): icon and title,
/// the state pill, the reading, a muted line and an optional action.
///
/// With [fill] the card takes the height it is given and pins [action] to
/// the bottom (the 3 × 2 grid on head units); without, it hugs its content
/// (scrolling layouts).
class StatusCard extends StatelessWidget {
  const StatusCard({
    required this.status,
    required this.fill,
    this.extraLine,
    this.action,
    super.key,
  });

  final SourceStatus status;
  final bool fill;

  /// A muted line that changes on its own (the GPS fix age).
  final Widget? extraLine;

  /// The bottom pill ("GPS details ›").
  final Widget? action;

  /// Mockup: 18 px padding, 8 px gaps, 20 px corners.
  static const double _padding = AppSpacing.lg + AppSpacing.xxs;
  static const double _gap = AppSpacing.sm;
  static const double radius = 20;

  /// Mockup sizes: 18 px title, 40 px numeral with an 18 px suffix, 20 px
  /// phrase.
  static const double _titleSize = 18;
  static const double _numeralSize = 40;
  static const double _unitSize = 18;
  static const double _phraseSize = 20;

  static ValueKey<String> keyOf(StatusSource source) => ValueKey('status-card-${source.name}');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final text = context.textStyles;
    final muted = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final mutedLine = [?status.reason, ?status.detail].join(' ');
    final dashed = status.state == SourceState.notSetUp;
    final border = status.state == SourceState.offline
        ? semantic.warning.withValues(alpha: 0.4)
        : colors.outlineVariant;

    final headline = status.numeric
        ? Text.rich(
            TextSpan(
              text: status.headline,
              children: [
                if (status.unit case final unit?)
                  TextSpan(
                    text: ' $unit',
                    style: AppTypography.numeral(
                      fontSize: _unitSize,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.numeral(
              fontSize: _numeralSize,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          )
        : Text(
            status.headline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(fontSize: _phraseSize, color: colors.onSurface),
          );

    final lines = <Widget>[
      if (mutedLine.isNotEmpty)
        Text(mutedLine, maxLines: 3, overflow: TextOverflow.ellipsis, style: muted),
      ?extraLine,
    ];

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
      children: [
        // Title left, pill pinned right; on a narrow card both ellipsize
        // (title first gets the larger share).
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              flex: 3,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_iconOf(status.source), size: _titleSize, color: _iconColor(context)),
                  const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
                  Flexible(
                    child: Text(
                      StatusFormat.title(status.source),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                        fontSize: _titleSize,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              flex: 2,
              child: StatusPill(text: StatusFormat.pill(status.state), tone: _toneOf(status.state)),
            ),
          ],
        ),
        const SizedBox(height: _gap),
        headline,
        if (lines.isNotEmpty) const SizedBox(height: _gap),
        if (fill)
          // The grid only fills when the cards fit (see StatusPage); this
          // clips, rather than overflows, a line that still doesn't.
          Expanded(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines),
            ),
          )
        else
          ...lines,
        if (action case final action?) ...[const SizedBox(height: _gap), action],
      ],
    );

    final panel = Container(
      key: keyOf(status.source),
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: const BorderRadius.all(Radius.circular(radius)),
        border: dashed ? null : Border.all(color: border),
        boxShadow: [
          BoxShadow(color: semantic.panelShadow, blurRadius: 20, offset: const Offset(0, 6)),
        ],
      ),
      child: content,
    );
    if (!dashed) return panel;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(color: colors.outlineVariant, radius: radius),
      child: panel,
    );
  }

  Color _iconColor(BuildContext context) => status.source == StatusSource.power
      ? context.semanticColors.warning
      : context.colors.onSurface;

  static IconData _iconOf(StatusSource source) => switch (source) {
    StatusSource.gps => Icons.radio_button_checked_rounded,
    StatusSource.compass => Icons.explore_outlined,
    StatusSource.bluetooth => Icons.bluetooth_rounded,
    StatusSource.network => Icons.wifi_rounded,
    StatusSource.obd => Icons.settings_rounded,
    StatusSource.power => Icons.bolt_rounded,
  };

  static PillTone _toneOf(SourceState state) => switch (state) {
    SourceState.live => PillTone.ok,
    SourceState.degraded || SourceState.offline => PillTone.warn,
    SourceState.denied => PillTone.error,
    SourceState.notSetUp || SourceState.unavailable => PillTone.neutral,
  };
}
