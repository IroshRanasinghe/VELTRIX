import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../bloc/media_library_cubit.dart';
import '../bloc/media_player_cubit.dart';
import '../bloc/volume_cubit.dart';
import '../widgets/media_library_sections.dart';
import '../widgets/now_playing_panel.dart';
import '../widgets/player_controls.dart';

/// The Media Center: controls whatever plays on the device, plus sources,
/// volume and listening history.
class MediaCenterPage extends StatelessWidget {
  const MediaCenterPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<MediaPlayerCubit>()..start()),
      BlocProvider(create: (_) => getIt<VolumeCubit>()..start()),
      BlocProvider(create: (_) => getIt<MediaLibraryCubit>()..start()),
    ],
    child: const MediaCenterView(),
  );
}

class MediaCenterView extends StatefulWidget {
  const MediaCenterView({super.key});

  /// Narrower than this, landscape uses the stacked (portrait) layout.
  static const double sideBySideMinWidth = 640;

  @override
  State<MediaCenterView> createState() => _MediaCenterViewState();
}

class _MediaCenterViewState extends State<MediaCenterView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back from Settings (notification access, Bluetooth) or from the Play
    // Store: re-read access and installed apps.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(context.read<MediaPlayerCubit>().refresh());
        unawaited(context.read<MediaLibraryCubit>().refreshApps());
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ResponsiveBuilder(
        builder: (context, screen) {
          final sideBySide =
              screen.isLandscape && screen.width >= MediaCenterView.sideBySideMinWidth;
          final compact = screen.height < 520;
          return ResponsiveContent(
            child: Column(
              children: [
                _TopBar(compact: compact),
                SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
                Expanded(child: sideBySide ? const _SideBySideBody() : const _StackedBody()),
              ],
            ),
          );
        },
      ),
    ),
  );
}

/// Landscape, as in the spec: the hero player, and a 400dp column (300dp
/// on smaller units) with Sources over Recently played. Only the history
/// list scrolls, so the controls never move.
class _SideBySideBody extends StatelessWidget {
  const _SideBySideBody();

  static const double columnWidth = 400;
  static const double compactColumnWidth = 300;
  static const double gap = 14;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final roomy = box.maxWidth >= 1100;
      final sideWidth = roomy
          ? columnWidth
          : (box.maxWidth * 0.34).clamp(260.0, compactColumnWidth);
      // Very short screens move volume to the side column to keep the
      // player's text and buttons large.
      final volumeInPlayer = box.maxHeight >= 340;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: NowPlayingPanel(stacked: false, showVolume: volumeInPlayer)),
          const SizedBox(width: AppSpacing.lg),
          SizedBox(
            width: sideWidth,
            // Too short to give history its own scrolling panel: scroll the
            // whole column instead.
            child: box.maxHeight >= 360
                ? const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MediaSourcesPanel(),
                      SizedBox(height: gap),
                      Expanded(child: RecentTracksPanel()),
                    ],
                  )
                : ListView(
                    children: [
                      MediaSourcesPanel(
                        header: volumeInPlayer
                            ? null
                            : const Padding(
                                padding: EdgeInsets.only(bottom: AppSpacing.sm),
                                child: VolumeBar(),
                              ),
                      ),
                      const SizedBox(height: gap),
                      const RecentTracksPanel(scrollable: false),
                    ],
                  ),
          ),
        ],
      );
    },
  );
}

/// Portrait (and narrow screens): the same panels, stacked and scrolling.
class _StackedBody extends StatelessWidget {
  const _StackedBody();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        NowPlayingPanel(stacked: true, maxArtwork: math.min(box.maxHeight * 0.38, 520)),
        const SizedBox(height: _SideBySideBody.gap),
        const MediaSourcesPanel(),
        const SizedBox(height: _SideBySideBody.gap),
        const RecentTracksPanel(scrollable: false),
      ],
    ),
  );
}

/// Back and the screen title; everything else lives in the panels.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: compact ? 48 : AppSpacing.minTouchTarget,
      child: Row(
        children: [
          BackButton(
            onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Media',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (compact ? text.titleLarge : text.headlineSmall)?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
