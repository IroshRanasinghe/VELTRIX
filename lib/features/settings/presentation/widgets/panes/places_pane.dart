import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/utils/result.dart';
import '../../../../dashboard/domain/entities/location_fix.dart';
import '../../../../dashboard/presentation/bloc/telemetry_cubit.dart';
import '../../../../places/domain/entities/saved_place.dart';
import '../../../../places/presentation/bloc/places_cubit.dart';
import '../settings_rows.dart';

/// Settings › Places (spec §5.4, mockup 21), phase 2 subset: the Home and
/// Work cards. The weather place and extra quick places are not built yet.
///
/// Addresses are free text; "Use current location" saves the latest real
/// GPS fix as coordinates and is disabled while there is no fix. Editing is
/// available while moving (owner decision: Settings is never locked).
class PlacesPane extends StatelessWidget {
  const PlacesPane({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<TelemetryCubit>()..start(requestPermission: false),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsColumns(
          children: [
            _PlaceCard(slot: PlaceSlot.home, icon: Icons.home_outlined),
            _PlaceCard(slot: PlaceSlot.work, icon: Icons.business_rounded),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          "Addresses stay on this unit. They're sent to your maps app only when you start a route.",
          style: context.textStyles.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ],
    ),
  );
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.slot, required this.icon});

  final PlaceSlot slot;
  final IconData icon;

  String get _title => slot == PlaceSlot.home ? 'Home' : 'Work';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final place = context.select((PlacesCubit c) => c.state[slot]);
    // Only a live fix counts: with location lost, an old fix is not offered.
    final fix = context.select((TelemetryCubit c) => c.state.isAvailable ? c.state.fix : null);
    final cubit = context.read<PlacesCubit>();
    final isSet = place != null;
    return CustomPaint(
      foregroundPainter: isSet ? null : _DashedBorderPainter(colors.outlineVariant),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: AppRadius.lgAll,
          border: isSet ? Border.all(color: colors.outlineVariant) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Icon(icon, size: AppSpacing.xl, color: colors.primary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    _title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                StatusPill(
                  text: isSet ? 'SET' : 'NOT SET',
                  tone: isSet ? PillTone.ok : PillTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              place?.address ?? 'Add an address so “$_title” works in one tap.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            if (isSet)
              // One row as in the mockup; labels ellipsise before they wrap.
              Row(
                children: [
                  Flexible(
                    child: FilledButton.tonal(
                      style: _pill,
                      onPressed: () => _edit(context, cubit, place),
                      child: const Text('Change', maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    flex: 2,
                    child: FilledButton.tonal(
                      style: _pill,
                      onPressed: fix == null ? null : () => _useCurrent(context, cubit, fix),
                      child: const Text(
                        'Use current location',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              )
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton(
                  style: _pill,
                  onPressed: () => _edit(context, cubit, null),
                  child: const Text('Add address'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static final ButtonStyle _pill = FilledButton.styleFrom(
    minimumSize: const Size(0, AppSpacing.minTouchTarget),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    shape: const StadiumBorder(),
  );

  /// Maps apps resolve `lat, lng` text; no geocoding happens here.
  static String coordinates(LocationFix fix) =>
      '${fix.latitude.toStringAsFixed(5)}, ${fix.longitude.toStringAsFixed(5)}';

  Future<void> _useCurrent(BuildContext context, PlacesCubit cubit, LocationFix fix) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await cubit.save(slot, coordinates(fix));
    if (result case Failed(:final failure)) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _edit(BuildContext context, PlacesCubit cubit, SavedPlace? place) =>
      showDialog<void>(
        context: context,
        builder: (_) =>
            _AddressDialog(title: _title, slot: slot, cubit: cubit, initial: place?.address),
      );
}

class _AddressDialog extends StatefulWidget {
  const _AddressDialog({
    required this.title,
    required this.slot,
    required this.cubit,
    this.initial,
  });

  final String title;
  final PlaceSlot slot;
  final PlacesCubit cubit;
  final String? initial;

  @override
  State<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<_AddressDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final result = await widget.cubit.save(widget.slot, _controller.text);
    if (!mounted) return;
    switch (result) {
      case Success():
        Navigator.of(context).pop();
      case Failed(:final failure):
        setState(() => _error = failure is ValidationFailure ? failure.message : 'Could not save');
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('${widget.title} address'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(hintText: 'Street, town', errorText: _error),
    ),
    actions: [
      if (widget.initial != null)
        TextButton(
          onPressed: () async {
            final result = await widget.cubit.clear(widget.slot);
            if (!context.mounted) return;
            switch (result) {
              case Success():
                Navigator.of(context).pop();
              case Failed(:final failure):
                setState(() => _error = failure.message);
            }
          },
          child: const Text('Remove'),
        ),
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
      FilledButton(onPressed: _submit, child: const Text('Save')),
    ],
  );
}

/// The mockup's dashed outline for a place that is not set.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppRadius.lg)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}
