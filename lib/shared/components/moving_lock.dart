import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme/app_tokens.dart';
import '../../core/driving/driving_state_cubit.dart';

/// Locks [child] while the car is moving (spec §8): dimmed, with a lock
/// icon, and (unless [viewOnly]) blocking touches. [reason] is announced to
/// screen readers. Reads the app-wide [DrivingStateCubit].
class MovingLock extends StatelessWidget {
  const MovingLock({required this.child, required this.reason, this.viewOnly = false, super.key});

  final Widget child;
  final String reason;

  /// Content can still be read and scrolled, so touches are not absorbed.
  final bool viewOnly;

  @override
  Widget build(BuildContext context) {
    final moving = context.select((DrivingStateCubit c) => c.state.moving);
    if (!moving) return child;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: 'Locked while driving. $reason',
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Opacity(
            opacity: 0.45,
            child: AbsorbPointer(
              absorbing: !viewOnly,
              child: ExcludeSemantics(excluding: !viewOnly, child: child),
            ),
          ),
          Positioned(
            top: AppSpacing.md,
            right: AppSpacing.md,
            child: IgnorePointer(
              child: Icon(Icons.lock_rounded, color: colors.primary, size: AppSpacing.xl),
            ),
          ),
        ],
      ),
    );
  }
}
