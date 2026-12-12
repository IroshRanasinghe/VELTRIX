import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_info.dart';
import '../../../../shared/components/moving_lock.dart';
import '../../../dashboard/presentation/bloc/dashboard_cubit.dart';
import '../../../dashboard/presentation/widgets/dashboard_actions.dart';
import '../../../dashboard/presentation/widgets/launcher_navigation.dart';
import '../bloc/garage_cubit.dart';
import '../layout/garage_layout.dart';
import '../widgets/garage_sections.dart';

/// My Vehicle (the Garage), built to the approved `garage-v3` mockup
/// (spec §5.2): the car on the VELTRIX stage, a model selector, paint
/// medallions with a finish switch, and photo / save actions.
class GaragePage extends StatelessWidget {
  const GaragePage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<GarageCubit>()..load()),
      // The rail shows the user's pinned modules.
      BlocProvider(create: (_) => getIt<DashboardCubit>()..load()),
    ],
    child: const GarageView(),
  );
}

class GarageView extends StatelessWidget {
  const GarageView({super.key});

  @override
  Widget build(BuildContext context) {
    final dirty = context.select((GarageCubit c) => c.state.isDirty && c.state.preview != null);
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave(context) && context.mounted) _leave(context);
      },
      child: BlocListener<GarageCubit, GarageState>(
        listenWhen: (previous, current) => previous.noticeId != current.noticeId,
        listener: _showNotice,
        child: ResponsiveBuilder(
          builder: (context, screen) {
            final layout = GarageLayout.of(screen);
            final status = context.select((GarageCubit c) => c.state.status);
            return Scaffold(
              body: SafeArea(
                child: ResponsiveBuilder(
                  builder: (context, safe) => switch (status) {
                    GarageStatus.loading => const Center(child: CircularProgressIndicator()),
                    GarageStatus.unavailable => const Column(
                      children: [
                        _PortraitTopBar(),
                        Expanded(child: GarageUnavailable()),
                      ],
                    ),
                    GarageStatus.ready => switch (layout) {
                      GarageLayout.wide => _LandscapeLayout(screen: safe),
                      GarageLayout.compactLandscape => _LandscapeLayout(
                        screen: safe,
                        compact: true,
                      ),
                      GarageLayout.desktop => _LandscapeLayout(screen: safe, desktop: true),
                      GarageLayout.tablet => _PortraitLayout(screen: safe, tablet: true),
                      GarageLayout.phone => _PortraitLayout(screen: safe),
                    },
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static void _showNotice(BuildContext context, GarageState state) {
    final message = switch (state.notice) {
      GarageNotice.saved => 'Vehicle saved. It now appears on Home.',
      GarageNotice.saveFailed => "Couldn't save your vehicle. Try again.",
      GarageNotice.reset => 'Vehicle reset. Your garage is empty.',
      GarageNotice.resetFailed => "Couldn't reset your vehicle. Try again.",
      GarageNotice.photoFailed => "That photo couldn't be used. Try another one.",
      GarageNotice.photoUnsupported => 'Photos are not available on this device.',
      null => null,
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }
}

void _leave(BuildContext context) => context.canPop() ? context.pop() : context.go(AppRoutes.home);

/// Runs [navigate] after confirming when there are unsaved changes.
Future<void> _guarded(BuildContext context, VoidCallback navigate) async {
  final cubit = context.read<GarageCubit>();
  final dirty = cubit.state.isDirty && cubit.state.preview != null;
  if (dirty && !await _confirmLeave(context)) return;
  if (context.mounted) navigate();
}

Future<bool> _confirmLeave(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your vehicle changes have not been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard and leave'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> _confirmReset(BuildContext context) async {
  final cubit = context.read<GarageCubit>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.restart_alt_rounded),
      title: const Text('Reset vehicle?'),
      content: const Text(
        'This removes your saved vehicle, its paint and any photo you added. '
        'Home goes back to the generic illustration.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Reset')),
      ],
    ),
  );
  if (confirmed ?? false) await cubit.reset();
}

/// Rail │ [stage │ picker] — wide head units, POS, desktops, and (compact)
/// short head units such as 1280×480.
class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout({required this.screen, this.compact = false, this.desktop = false});

  final ScreenInfo screen;
  final bool compact;
  final bool desktop;

  /// garage-v3's rail: 76 px, icons only.
  static const double _rail = 76;

  /// Desktop picker; compact picker is a share of the width.
  static const double _desktopPicker = 540;

  @override
  Widget build(BuildContext context) {
    final dock = context.select((DashboardCubit c) => c.state.dock);
    final pickerWidth = desktop
        ? _desktopPicker
        : compact
        ? (screen.width * 0.42).clamp(320.0, 440.0)
        : (screen.width * 0.4).clamp(400.0, GarageMetrics.pickerWidth);
    // garage-v3: edge to edge — flat icon rail │ stage │ picker.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LauncherRail(
          dock: resolveDock(dock),
          labelled: false,
          flat: true,
          width: _rail,
          current: FeatureDestination.vehicle,
          onOpenHome: () => _guarded(context, () => context.go(AppRoutes.home)),
          onOpen: (destination) {
            if (destination == FeatureDestination.vehicle) return;
            unawaited(_guarded(context, () => context.go(destination.path)));
          },
          onOpenSettings: () => unawaited(_guarded(context, () => context.go(AppRoutes.settings))),
          onCustomize: () => unawaited(editDock(context)),
        ),
        Expanded(
          child: GarageStage(compact: compact, onReset: () => unawaited(_confirmReset(context))),
        ),
        SizedBox(
          width: pickerWidth,
          child: MovingLock(
            reason: 'Vehicle changes unlock when the car stops.',
            child: GaragePickerPanel(
              compact: compact,
              medallion: desktop ? GarageMetrics.medallionLarge : GarageMetrics.medallion,
            ),
          ),
        ),
      ],
    );
  }
}

/// Phones and portrait tablets: back bar, then one scrolling column —
/// the stage, the model selector, the medallion grid, then the actions.
class _PortraitLayout extends StatelessWidget {
  const _PortraitLayout({required this.screen, this.tablet = false});

  final ScreenInfo screen;
  final bool tablet;

  @override
  Widget build(BuildContext context) {
    final gutter = screen.pageGutter;
    final colors = Theme.of(context).colorScheme;
    final stageHeight = tablet
        ? (screen.height * 0.45).clamp(360.0, 620.0)
        : (screen.height * 0.42).clamp(280.0, 400.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PortraitTopBar(),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: stageHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.xlAll,
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: ClipRRect(
                      borderRadius: AppRadius.xlAll,
                      child: GarageStage(compact: !tablet),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                MovingLock(
                  reason: 'Vehicle changes unlock when the car stops.',
                  child: GaragePickerPanel(
                    scrolls: false,
                    medallion: tablet ? GarageMetrics.medallionLarge : GarageMetrics.medallion,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PortraitTopBar extends StatelessWidget {
  const _PortraitTopBar();

  @override
  Widget build(BuildContext context) {
    final saved = context.select((GarageCubit c) => c.state.saved != null);
    return SizedBox(
      height: AppSpacing.minTouchTarget,
      child: Row(
        children: [
          BackButton(onPressed: () => unawaited(_guarded(context, () => _leave(context)))),
          Expanded(
            child: Text(
              'My vehicle',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (saved)
            IconButton(
              tooltip: 'Reset vehicle',
              onPressed: () => unawaited(_confirmReset(context)),
              icon: const Icon(Icons.restart_alt_rounded),
            ),
        ],
      ),
    );
  }
}
