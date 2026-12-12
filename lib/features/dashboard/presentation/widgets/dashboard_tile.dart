import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/models/dashboard_layout.dart';
import '../../domain/entities/dashboard_catalog.dart';
import 'dashboard_panel.dart';
import 'dashboard_widget_info.dart';

/// Wraps one dashboard card with entrance motion, long-press to customize,
/// and — in edit mode — drag-to-reorder plus resize/remove controls.
class DashboardTile extends StatelessWidget {
  const DashboardTile({
    required this.placement,
    required this.index,
    required this.editing,
    required this.child,
    required this.onEnterEditMode,
    required this.onDropped,
    required this.onResize,
    required this.onRemove,
    this.onEditFavorites,
    super.key,
  });

  final DashboardWidgetPlacement placement;

  /// Position in the layout; staggers the entrance animation.
  final int index;
  final bool editing;
  final Widget child;
  final VoidCallback onEnterEditMode;

  /// Another widget was dropped onto this one: move it to this position.
  final ValueChanged<DashboardWidgetKind> onDropped;
  final VoidCallback onResize;
  final VoidCallback onRemove;
  final VoidCallback? onEditFavorites;

  DashboardWidgetKind get kind => placement.kind!;

  @override
  Widget build(BuildContext context) {
    final content = RepaintBoundary(
      child: IgnorePointer(ignoring: editing, child: child),
    );
    final Widget tile;
    if (!editing) {
      tile = GestureDetector(
        onLongPress: () {
          HapticFeedback.mediumImpact();
          onEnterEditMode();
        },
        child: content,
      );
    } else {
      tile = LayoutBuilder(
        builder: (context, constraints) => DragTarget<DashboardWidgetKind>(
          onWillAcceptWithDetails: (details) => details.data != kind,
          onAcceptWithDetails: (details) {
            HapticFeedback.selectionClick();
            onDropped(details.data);
          },
          builder: (context, candidates, _) => LongPressDraggable<DashboardWidgetKind>(
            data: kind,
            delay: const Duration(milliseconds: 180),
            hapticFeedbackOnStart: true,
            feedback: _DragFeedback(kind: kind, size: constraints.biggest),
            childWhenDragging: const _DropPlaceholder(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                content,
                _EditOverlay(
                  placement: placement,
                  highlighted: candidates.isNotEmpty,
                  onResize: onResize,
                  onRemove: onRemove,
                  onEditFavorites: onEditFavorites,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return _Entrance(index: index, child: tile);
  }
}

class _EditOverlay extends StatelessWidget {
  const _EditOverlay({
    required this.placement,
    required this.highlighted,
    required this.onResize,
    required this.onRemove,
    this.onEditFavorites,
  });

  final DashboardWidgetPlacement placement;
  final bool highlighted;
  final VoidCallback onResize;
  final VoidCallback onRemove;
  final VoidCallback? onEditFavorites;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final kind = placement.kind!;
    final canResize = DashboardCatalog.sizesOf(kind).length > 1;
    final next = DashboardCatalog.nextSize(kind, placement.size);
    return AnimatedContainer(
      duration: AppDurations.fast,
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: highlighted ? 0.4 : 0.62),
        borderRadius: DashboardPanel.radius,
        border: Border.all(
          color: highlighted ? colors.primary : colors.primary.withValues(alpha: 0.5),
          width: highlighted ? 3 : 1.5,
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.drag_indicator_rounded, color: colors.onSurfaceVariant),
                  Text(kind.label, style: context.textStyles.titleSmall),
                  Text(placement.size.label, style: context.textStyles.labelSmall),
                ],
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (canResize)
                  _OverlayButton(
                    tooltip: 'Resize to ${next.label.toLowerCase()}',
                    icon: Icons.aspect_ratio_rounded,
                    onPressed: onResize,
                  ),
                if (onEditFavorites != null)
                  _OverlayButton(
                    tooltip: 'Choose favorites',
                    icon: Icons.edit_rounded,
                    onPressed: onEditFavorites!,
                  ),
                _OverlayButton(
                  tooltip: 'Remove ${kind.label}',
                  icon: Icons.close_rounded,
                  onPressed: onRemove,
                  destructive: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      child: IconButton.filledTonal(
        tooltip: tooltip,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        style: destructive
            ? IconButton.styleFrom(
                backgroundColor: colors.errorContainer,
                foregroundColor: colors.onErrorContainer,
              )
            : null,
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    );
  }
}

/// What follows the finger while dragging. The card itself is not used: it
/// depends on page-level state that the drag overlay cannot reach.
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.kind, required this.size});

  final DashboardWidgetKind kind;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      type: MaterialType.transparency,
      child: Transform.scale(
        scale: 1.04,
        child: Container(
          width: size.width,
          height: size.height,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.92),
            borderRadius: DashboardPanel.radius,
            border: Border.all(color: colors.primary, width: 2),
            boxShadow: [BoxShadow(color: colors.primary.withValues(alpha: 0.35), blurRadius: 32)],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(kind.icon, size: 36, color: colors.primary),
                    const SizedBox(height: AppSpacing.xs),
                    Text(kind.label, style: context.textStyles.titleMedium),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropPlaceholder extends StatelessWidget {
  const _DropPlaceholder();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: DashboardPanel.radius,
      border: Border.all(color: context.colors.outline, width: 1.5),
      color: context.colors.onSurface.withValues(alpha: 0.03),
    ),
  );
}

/// Fade-and-settle entrance, staggered by [index]. Skipped when the
/// platform asks for reduced motion.
class _Entrance extends StatefulWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance> with SingleTickerProviderStateMixin {
  static const _base = Duration(milliseconds: 420);
  static const _stagger = Duration(milliseconds: 45);

  late final AnimationController _controller;
  late final Animation<double> _curve;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    final delay = _stagger * math.min(widget.index, 10);
    final total = _base + delay;
    _controller = AnimationController(vsync: this, duration: total);
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(delay.inMilliseconds / total.inMilliseconds, 1, curve: Curves.easeOutCubic),
    );
    _scale = Tween(begin: 0.94, end: 1.0).animate(_curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: ScaleTransition(scale: _scale, child: widget.child),
  );
}
