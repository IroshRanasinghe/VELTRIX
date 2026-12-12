import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../domain/entities/media_session.dart';
import '../bloc/media_library_cubit.dart';
import '../bloc/media_player_cubit.dart';
import '../bloc/volume_cubit.dart';
import '../formatting/media_format.dart';
import '../widgets/media_common.dart';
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

/// Landscape: player on the left, sources/history on the right. Nothing
/// scrolls except the right-hand list, so the controls never move.
class _SideBySideBody extends StatelessWidget {
  const _SideBySideBody();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final sideWidth = (box.maxWidth * 0.36).clamp(280.0, 440.0);
      // Very short screens move volume to the side panel to keep the
      // transport buttons large.
      final volumeInPlayer = box.maxHeight >= 340;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: NowPlayingPanel(stacked: false, showVolume: volumeInPlayer)),
          const SizedBox(width: AppSpacing.lg),
          SizedBox(
            width: sideWidth,
            child: _LibraryPanel(showVolume: !volumeInPlayer),
          ),
        ],
      );
    },
  );
}

enum _LibraryTab { sources, recent }

class _LibraryPanel extends StatefulWidget {
  const _LibraryPanel({required this.showVolume});

  final bool showVolume;

  @override
  State<_LibraryPanel> createState() => _LibraryPanelState();
}

class _LibraryPanelState extends State<_LibraryPanel> {
  _LibraryTab _tab = _LibraryTab.sources;

  @override
  Widget build(BuildContext context) => MediaSurface(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showVolume) ...[const VolumeBar(), const SizedBox(height: AppSpacing.sm)],
        SegmentedButton<_LibraryTab>(
          style: SegmentedButton.styleFrom(minimumSize: const Size(0, 48)),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: _LibraryTab.sources,
              icon: Icon(Icons.library_music_rounded),
              label: Text('Sources'),
            ),
            ButtonSegment(
              value: _LibraryTab.recent,
              icon: Icon(Icons.history_rounded),
              label: Text('Recent'),
            ),
          ],
          selected: {_tab},
          onSelectionChanged: (selection) => setState(() => _tab = selection.first),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: SingleChildScrollView(
            key: PageStorageKey(_tab),
            child: switch (_tab) {
              _LibraryTab.sources => const MediaSourcesSection(),
              _LibraryTab.recent => const RecentTracksSection(showHeader: false),
            },
          ),
        ),
      ],
    ),
  );
}

/// Portrait (and narrow screens): player first, then sources and history.
class _StackedBody extends StatelessWidget {
  const _StackedBody();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        NowPlayingPanel(stacked: true, maxArtwork: math.min(box.maxHeight * 0.38, 520)),
        const SizedBox(height: AppSpacing.xl),
        const _Heading('Sources'),
        const SizedBox(height: AppSpacing.sm),
        const MediaSourcesSection(),
        const SizedBox(height: AppSpacing.xl),
        const RecentTracksSection(),
      ],
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: Theme.of(context).textTheme.labelMedium?.copyWith(letterSpacing: 1.4),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final players = context.select((MediaPlayerCubit c) => c.state.switchable);
    final current = context.select((MediaPlayerCubit c) => c.state.current);
    final bluetooth = context.select((VolumeCubit c) => c.state.status?.bluetoothOutput);
    final text = Theme.of(context).textTheme;
    final wide = MediaQuery.sizeOf(context).width >= 600;
    // Phones have no room for the chip; the Bluetooth source tile shows it too.
    final showBluetooth = bluetooth != null && wide;
    final choosePlayer = players.length > 1 && current != null;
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
              style: compact ? text.titleLarge : text.headlineSmall,
            ),
          ),
          if (showBluetooth)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Tooltip(
                message: 'Audio is playing through $bluetooth',
                child: Chip(
                  avatar: const Icon(Icons.bluetooth_audio_rounded, size: 18),
                  label: Text(bluetooth, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
          if (choosePlayer) ...[
            const SizedBox(width: AppSpacing.sm),
            if (wide)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => _choosePlayer(context),
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(
                    '${current.appName} · ${players.length}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
            else
              IconButton.outlined(
                tooltip: 'Choose player (${players.length} active)',
                style: IconButton.styleFrom(minimumSize: const Size.square(48)),
                onPressed: () => _choosePlayer(context),
                icon: Badge(
                  label: Text('${players.length}'),
                  child: const Icon(Icons.swap_horiz_rounded),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _choosePlayer(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) =>
        BlocProvider.value(value: context.read<MediaPlayerCubit>(), child: const _PlayerSheet()),
  );
}

/// Every app with a media session; pick which one the player controls.
class _PlayerSheet extends StatelessWidget {
  const _PlayerSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MediaPlayerCubit>().state;
    final currentId = state.current?.id;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Text('Choose player', style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final session in state.switchable)
              ListTile(
                minTileHeight: 72,
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                leading: SizedBox.square(
                  dimension: 48,
                  child: MediaArtwork(session: session, borderRadius: AppRadius.smAll),
                ),
                title: Text(session.title ?? session.appName, maxLines: 1),
                subtitle: Text(
                  [
                    session.appName,
                    MediaFormat.statusLabel(session) ?? _playing(session),
                  ].nonNulls.join(' · '),
                  maxLines: 1,
                ),
                trailing: session.id == currentId
                    ? Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  context.read<MediaPlayerCubit>().select(session.id);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  String? _playing(MediaSession session) => session.isPlaying ? 'Playing' : null;
}
