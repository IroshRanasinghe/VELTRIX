import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../domain/entities/now_playing.dart';
import '../../bloc/media_cubit.dart';
import '../dashboard_panel.dart';

/// Mini player for the active media session. Transport controls appear only
/// when something is actually playing.
class MediaCard extends StatelessWidget {
  const MediaCard({required this.onOpen, super.key});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final nowPlaying = context.watch<MediaCubit>().state;
    return DashboardPanel(
      onTap: onOpen,
      semanticLabel: nowPlaying == null
          ? 'Music. Nothing playing. Open media'
          : 'Now playing ${nowPlaying.title}${nowPlaying.artist == null ? '' : ' by ${nowPlaying.artist}'}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Budget height explicitly: controls and progress first, then the
          // body takes what is left and picks a layout that fits it.
          final showControls = nowPlaying != null && constraints.maxHeight >= 120;
          final progress = nowPlaying?.progress;
          final reserved =
              (showControls ? _Controls.height + AppSpacing.xs : 0) +
              (progress != null ? 3 + AppSpacing.sm : 0);
          final bodyHeight = constraints.maxHeight - reserved;
          final stacked = bodyHeight >= 170 && constraints.maxWidth >= 150;
          final info = _TrackInfo(
            nowPlaying: nowPlaying,
            // Title + caption need ~46 px at 1x text; scale with the user's
            // text size so large text drops the caption instead of clipping.
            showCaption: bodyHeight >= MediaQuery.textScalerOf(context).scale(46),
          );
          final artwork = _Artwork(playing: nowPlaying?.isPlaying ?? false);
          final body = stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: artwork),
                    const SizedBox(height: AppSpacing.md),
                    info,
                  ],
                )
              : Row(
                  children: [
                    if (constraints.maxWidth >= 200) ...[
                      // Square art bounded by the body height and a share
                      // of the width, so the text keeps its room.
                      SizedBox.square(
                        dimension: math.min(bodyHeight, constraints.maxWidth * 0.4),
                        child: artwork,
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(child: info),
                  ],
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: body),
              if (progress != null) ...[
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: AppRadius.pillAll,
                  child: LinearProgressIndicator(value: progress, minHeight: 3),
                ),
              ],
              if (showControls) ...[
                const SizedBox(height: AppSpacing.xs),
                _Controls(isPlaying: nowPlaying.isPlaying),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.playing});

  final bool playing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.lgAll,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.primary.withValues(alpha: 0.55),
              colors.primary.withValues(alpha: 0.12),
            ],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, box) => Icon(
            playing ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
            size: box.maxWidth * 0.45,
            color: colors.onPrimary.withValues(alpha: 0.9),
          ),
        ),
      ),
    );
  }
}

class _TrackInfo extends StatelessWidget {
  const _TrackInfo({required this.nowPlaying, required this.showCaption});

  final NowPlaying? nowPlaying;
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final playing = nowPlaying;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          playing?.title ?? 'Nothing playing',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.titleMedium,
        ),
        if (showCaption)
          TileCaption(
            playing == null
                ? 'Tap to open Media'
                : [playing.artist, playing.source].nonNulls.join(' · '),
          ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.isPlaying});

  final bool isPlaying;

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MediaCubit>();
    return SizedBox(
      height: height,
      child: FittedBox(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Previous',
              iconSize: 32,
              icon: const Icon(Icons.skip_previous_rounded),
              onPressed: cubit.skipPrevious,
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filled(
              tooltip: isPlaying ? 'Pause' : 'Play',
              iconSize: 36,
              icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
              onPressed: cubit.togglePlayPause,
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              tooltip: 'Next',
              iconSize: 32,
              icon: const Icon(Icons.skip_next_rounded),
              onPressed: cubit.skipNext,
            ),
          ],
        ),
      ),
    );
  }
}
