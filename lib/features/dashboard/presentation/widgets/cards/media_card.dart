import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../media/domain/entities/media_session.dart';
import '../../../../media/presentation/bloc/media_player_cubit.dart';
import '../../../../media/presentation/widgets/media_common.dart';
import '../dashboard_panel.dart';

/// Mini player for the device's active media session (any app). Transport
/// controls appear only while there is a session to control.
class MediaCard extends StatelessWidget {
  const MediaCard({required this.onOpen, super.key});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MediaPlayerCubit>().state;
    final session = state.current;
    final emptyCaption = state.access == MediaAccess.needsPermission
        ? 'Tap to connect your music'
        : 'Tap to open Media';
    return DashboardPanel(
      onTap: onOpen,
      semanticLabel: session == null
          ? 'Music. Nothing playing. Open media'
          : 'Now playing ${session.title ?? session.appName}'
                '${session.artist == null ? '' : ' by ${session.artist}'}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Budget height explicitly: controls and progress first, then the
          // body takes what is left and picks a layout that fits it.
          final showControls = session != null && constraints.maxHeight >= 120;
          final showProgress = session != null && !session.isLive && session.position != null;
          final reserved =
              (showControls ? _Controls.height + AppSpacing.xs : 0) +
              (showProgress ? 3 + AppSpacing.sm : 0);
          final bodyHeight = constraints.maxHeight - reserved;
          final stacked = bodyHeight >= 170 && constraints.maxWidth >= 150;
          final info = _TrackInfo(
            session: session,
            emptyCaption: emptyCaption,
            // Title + caption need ~46 px at 1x text; scale with the user's
            // text size so large text drops the caption instead of clipping.
            showCaption: bodyHeight >= MediaQuery.textScalerOf(context).scale(46),
          );
          final artwork = MediaArtwork(session: session);
          final body = stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Center(child: artwork)),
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
              if (showProgress) ...[
                const SizedBox(height: AppSpacing.sm),
                PlaybackTicker(
                  session: session,
                  builder: (context, _) => ClipRRect(
                    borderRadius: AppRadius.pillAll,
                    child: LinearProgressIndicator(
                      value: session.progressAt(DateTime.now()) ?? 0,
                      minHeight: 3,
                    ),
                  ),
                ),
              ],
              if (showControls) ...[
                const SizedBox(height: AppSpacing.xs),
                _Controls(session: session),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TrackInfo extends StatelessWidget {
  const _TrackInfo({required this.session, required this.emptyCaption, required this.showCaption});

  final MediaSession? session;
  final String emptyCaption;
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final playing = session;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          playing == null ? 'Nothing playing' : playing.title ?? playing.appName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (showCaption)
          TileCaption(
            playing == null ? emptyCaption : [playing.artist, playing.appName].nonNulls.join(' · '),
          ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.session});

  final MediaSession session;

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MediaPlayerCubit>();
    final playing = session.isPlaying;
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
              onPressed: session.can(MediaControl.previous) ? cubit.skipPrevious : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filled(
              tooltip: playing ? 'Pause' : 'Play',
              iconSize: 36,
              icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              onPressed: session.canTogglePlayback ? cubit.togglePlayPause : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              tooltip: 'Next',
              iconSize: 32,
              icon: const Icon(Icons.skip_next_rounded),
              onPressed: session.can(MediaControl.next) ? cubit.skipNext : null,
            ),
          ],
        ),
      ),
    );
  }
}
