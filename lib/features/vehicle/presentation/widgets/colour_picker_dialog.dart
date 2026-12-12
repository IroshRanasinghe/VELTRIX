import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/components/moving_lock.dart';
import '../../domain/entities/vehicle_profile.dart';

/// "Custom colour": pick any colour (saturation/brightness square and a
/// hue bar). Returns `null` when cancelled.
Future<Color?> showColourPicker(BuildContext context, {required Color initial}) =>
    showDialog<Color>(
      context: context,
      builder: (_) => PopWhenMoving(child: _ColourPickerDialog(initial: initial)),
    );

class _ColourPickerDialog extends StatefulWidget {
  const _ColourPickerDialog({required this.initial});

  final Color initial;

  @override
  State<_ColourPickerDialog> createState() => _ColourPickerDialogState();
}

class _ColourPickerDialogState extends State<_ColourPickerDialog> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial.withValues(alpha: 1));

  /// Square and bar sizes.
  static const double _square = 260;
  static const double _bar = 32;

  @override
  Widget build(BuildContext context) {
    final colour = _hsv.toColor();
    final colors = context.colors;
    return AlertDialog(
      title: const Text('Custom colour'),
      content: SizedBox(
        width: _square,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: 'Saturation and brightness',
              child: _Area(
                size: const Size(_square, _square * 0.72),
                onPick: (dx, dy) =>
                    setState(() => _hsv = _hsv.withSaturation(dx).withValue(1 - dy)),
                painter: _SaturationValuePainter(hue: _hsv.hue, hsv: _hsv),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              label: 'Hue',
              child: _Area(
                size: const Size(_square, _bar),
                onPick: (dx, _) => setState(() => _hsv = _hsv.withHue(dx * 359.9)),
                painter: _HuePainter(hue: _hsv.hue),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colour,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.outlineVariant, width: 2),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    customColourName(colour.toARGB32()),
                    style: context.textStyles.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Preview colour is approximate — not an exact factory paint match.',
              style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(colour),
          child: const Text('Use colour'),
        ),
      ],
    );
  }
}

/// A draggable, tappable area reporting the touch as fractions 0…1.
class _Area extends StatelessWidget {
  const _Area({required this.size, required this.onPick, required this.painter});

  final Size size;
  final void Function(double dx, double dy) onPick;
  final CustomPainter painter;

  void _report(Offset local) =>
      onPick((local.dx / size.width).clamp(0.0, 1.0), (local.dy / size.height).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => GestureDetector(
    onPanDown: (d) => _report(d.localPosition),
    onPanUpdate: (d) => _report(d.localPosition),
    child: ClipRRect(
      borderRadius: AppRadius.mdAll,
      child: CustomPaint(size: size, painter: painter),
    ),
  );
}

class _SaturationValuePainter extends CustomPainter {
  const _SaturationValuePainter({required this.hue, required this.hsv});

  final double hue;
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.white, HSVColor.fromAHSV(1, hue, 1, 1).toColor()],
          ).createShader(rect),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.black],
          ).createShader(rect),
      );
    final thumb = Offset(hsv.saturation * size.width, (1 - hsv.value) * size.height);
    canvas
      ..drawCircle(
        thumb,
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white,
      )
      ..drawCircle(
        thumb,
        10.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.black54,
      );
  }

  @override
  bool shouldRepaint(_SaturationValuePainter old) => old.hue != hue || old.hsv != hsv;
}

class _HuePainter extends CustomPainter {
  const _HuePainter({required this.hue});

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h % 360, 1, 1).toColor(),
          ],
        ).createShader(rect),
    );
    final x = hue / 360 * size.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, size.height / 2), width: 8, height: size.height - 4),
        const Radius.circular(4),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_HuePainter old) => old.hue != hue;
}
