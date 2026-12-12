import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/models/theme_options.dart';

/// One Home layout choice in Settings › Appearance (mockup 17 `.lay`): a
/// drawn miniature of the arrangement over its name and a short hint. The
/// selected card gets the accent border.
class LayoutStyleCard extends StatelessWidget {
  const LayoutStyleCard({
    required this.style,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final HomeStyle style;
  final bool selected;
  final VoidCallback onTap;

  /// Card width (mockup 17).
  static const double width = 210;

  /// Miniature height (mockup 17: card about 155 tall).
  static const double _thumbHeight = 108;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    return Semantics(
      button: true,
      selected: selected,
      label: '${style.label} layout, ${style.hint}',
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: Material(
          color: colors.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: AppRadius.mdAll,
                    child: SizedBox(
                      height: _thumbHeight,
                      child: CustomPaint(
                        painter: _MiniaturePainter(style: style, accent: colors.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            style.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w400),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            style.hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the Home arrangement as blocks on the night surface (mockup 17).
/// The miniature always depicts the Midnight palette, whatever the active
/// theme, as in the mockup.
class _MiniaturePainter extends CustomPainter {
  const _MiniaturePainter({required this.style, required this.accent});

  final HomeStyle style;
  final Color accent;

  static const _palette = AppColors.automotive;
  static const double _pad = 6;
  static const double _gap = 4;
  static const double _radius = 4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _palette.containerLowest);
    final area = Rect.fromLTWH(_pad, _pad, size.width - 2 * _pad, size.height - 2 * _pad);
    final block = Paint()..color = _palette.containerHigh;
    final outline = Paint()
      ..color = accent.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    void fill(Rect r, [Paint? paint]) => canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(_radius)),
      paint ?? block,
    );

    switch (style) {
      case HomeStyle.hero:
        // A big car panel beside two stacked panels.
        final main = area.width * 0.62;
        final hero = Rect.fromLTWH(area.left, area.top, main, area.height);
        fill(hero);
        canvas.drawRRect(RRect.fromRectAndRadius(hero, const Radius.circular(_radius)), outline);
        final sideLeft = hero.right + _gap;
        final sideWidth = area.right - sideLeft;
        final half = (area.height - _gap) / 2;
        fill(Rect.fromLTWH(sideLeft, area.top, sideWidth, half));
        fill(Rect.fromLTWH(sideLeft, area.top + half + _gap, sideWidth, half));
      case HomeStyle.atlas:
        // Tall panel, wide map, tall panel.
        final side = area.width * 0.26;
        final mapWidth = area.width - 2 * side - 2 * _gap;
        fill(Rect.fromLTWH(area.left, area.top, side, area.height));
        fill(Rect.fromLTWH(area.left + side + _gap, area.top, mapWidth, area.height));
        fill(Rect.fromLTWH(area.right - side, area.top, side, area.height));
      case HomeStyle.cockpit:
        // A gauge ring, a status panel and a strip of tiles underneath.
        final strip = area.height * 0.2;
        final top = area.height - strip - _gap;
        final ringRadius = top * 0.5;
        final centre = Offset(area.left + ringRadius, area.top + ringRadius);
        canvas.drawCircle(
          centre,
          ringRadius - 2,
          Paint()
            ..color = accent.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        final panelLeft = area.left + 2 * ringRadius + _gap * 2;
        fill(Rect.fromLTRB(panelLeft, area.top + top * 0.15, area.right, area.top + top * 0.65));
        fill(Rect.fromLTWH(area.left, area.bottom - strip, area.width, strip));
    }
  }

  @override
  bool shouldRepaint(_MiniaturePainter old) => old.style != style || old.accent != accent;
}
