import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../media/domain/entities/media_session.dart';
import '../../../media/presentation/bloc/media_player_cubit.dart';
import '../../../media/presentation/bloc/volume_cubit.dart';
import '../../../media/presentation/formatting/media_format.dart';
import '../../../media/presentation/widgets/media_common.dart';
import 'dashboard_panel.dart';
import 'home_common.dart';

/// Always-visible now-playing panel for the device's active media session.
///
/// Everything shown comes from the platform session. Transport controls
/// appear only while there is a session to control; otherwise the panel
/// explains why nothing is shown and offers the one action that helps.
class HomeMediaPanel extends StatelessWidget {
  const HomeMediaPanel({required this.onOpenMedia, super.key});

  final VoidCallback onOpenMedia;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MediaPlayerCubit>().state;
    final session = state.current;
    return DashboardPanel(
      // Tapping outside the controls opens the full Media Center.
      onTap: onOpenMedia,
      semanticLabel: session == null
          ? 'Media'
          : 'Now playing ${session.title ?? session.appName}'
                '${session.artist == null ? '' : ' by ${session.artist}'}',
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(session: session, onOpenMedia: onOpenMedia),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: session == null || !session.hasTrack && !session.isPlaying
                  ? _EmptyState(access: state.access, onOpenMedia: onOpenMedia)
                  : _NowPlaying(session: session, height: constraints.maxHeight),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.session, required this.onOpenMedia});

  final MediaSession? session;
  final VoidCallback onOpenMedia;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.graphic_eq_rounded, size: 18, color: context.colors.primary),
      const SizedBox(width: AppSpacing.sm),
      // One run, so the source app is what gets cut short, not the label.
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'NOW PLAYING',
                style: context.textStyles.labelSmall?.copyWith(letterSpacing: 1.6),
              ),
              if (session case final playing?)
                TextSpan(text: '  ·  ${playing.appName}', style: context.textStyles.labelSmall),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      const DemoBadge(),
      SizedBox.square(
        dimension: 40,
        child: IconButton(
          tooltip: 'Open media',
          padding: EdgeInsets.zero,
          iconSize: 22,
          icon: const Icon(Icons.open_in_full_rounded),
          onPressed: onOpenMedia,
        ),
      ),
    ],
  );
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.session, required this.height});

  final MediaSession session;
  final double height;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final showProgress = !session.isLive && session.position != null;
      final controlsHeight = constraints.maxHeight >= 200 ? 80.0 : 64.0;
      // Bar plus one line of times, at the user's text size.
      final progressHeight = showProgress
          ? 14 +
                MediaQuery.textScalerOf(
                      context,
                    ).scale(context.textStyles.labelSmall?.fontSize ?? 12) *
                    1.4
          : 0.0;
      final infoHeight = constraints.maxHeight - controlsHeight - progressHeight;
      final art = math.min(infoHeight, constraints.maxWidth * 0.38);
      final stacked = infoHeight >= 220 && constraints.maxWidth >= 260;
      final text = context.textStyles;
      // Line budget at the user's text size, so large text drops the
      // second title line and then the artist instead of clipping.
      final scaler = MediaQuery.textScalerOf(context);
      final titleLine = scaler.scale(text.titleLarge?.fontSize ?? 22) * 1.35;
      final artistLine = scaler.scale(text.bodyMedium?.fontSize ?? 16) * 1.5;
      final titleLines = stacked || infoHeight >= titleLine * 2 + artistLine ? 2 : 1;
      final showArtist = infoHeight >= titleLine * titleLines + artistLine;
      final titles = Column(
        crossAxisAlignment: stacked ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            session.title ?? session.appName,
            maxLines: titleLines,
            overflow: TextOverflow.ellipsis,
            textAlign: stacked ? TextAlign.center : TextAlign.start,
            style: text.titleLarge,
          ),
          if (session.artist != null && showArtist)
            Text(
              session.artist!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
        ],
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: stacked
                ? Column(
                    children: [
                      Expanded(
                        child: Center(child: MediaArtwork(session: session)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      titles,
                    ],
                  )
                : Row(
                    children: [
                      if (art >= 48) ...[
                        SizedBox.square(
                          dimension: art,
                          child: MediaArtwork(session: session),
                        ),
                        const SizedBox(width: AppSpacing.md),
                      ],
                      Expanded(child: titles),
                    ],
                  ),
          ),
          if (showProgress)
            SizedBox(
              height: progressHeight,
              child: _Progress(session: session),
            ),
          SizedBox(
            height: controlsHeight,
            child: _Controls(session: session, large: controlsHeight >= 80),
          ),
        ],
      );
    },
  );
}

class _Progress extends StatelessWidget {
  const _Progress({required this.session});

  final MediaSession session;

  @override
  Widget build(BuildContext context) => PlaybackTicker(
    session: session,
    builder: (context, _) {
      final now = DateTime.now();
      final position = session.positionAt(now);
      final duration = session.duration;
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(value: session.progressAt(now) ?? 0, minHeight: 4),
          ),
          if (position != null && duration != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                Text(MediaFormat.playbackTime(position), style: context.textStyles.labelSmall),
                const Spacer(),
                Text(MediaFormat.playbackTime(duration), style: context.textStyles.labelSmall),
              ],
            ),
          ],
        ],
      );
    },
  );
}

class _Controls extends StatelessWidget {
  const _Controls({required this.session, required this.large});

  final MediaSession session;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MediaPlayerCubit>();
    final playing = session.isPlaying;
    final side = large ? 36.0 : 30.0;
    return FittedBox(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Previous',
            iconSize: side,
            icon: const Icon(Icons.skip_previous_rounded),
            onPressed: session.can(MediaControl.previous) ? cubit.skipPrevious : null,
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox.square(
            dimension: large ? 72 : 60,
            child: IconButton.filled(
              tooltip: playing ? 'Pause' : 'Play',
              iconSize: large ? 40 : 34,
              icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              onPressed: session.canTogglePlayback ? cubit.togglePlayPause : null,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          IconButton(
            tooltip: 'Next',
            iconSize: side,
            icon: const Icon(Icons.skip_next_rounded),
            onPressed: session.can(MediaControl.next) ? cubit.skipNext : null,
          ),
          const _VolumeButton(),
        ],
      ),
    );
  }
}

/// Media volume, only where the platform lets VELTRIX change it.
class _VolumeButton extends StatelessWidget {
  const _VolumeButton();

  @override
  Widget build(BuildContext context) {
    final volume = context.watch<VolumeCubit>();
    final status = volume.state.status;
    if (status == null || !status.adjustable) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.md),
      child: MenuAnchor(
        alignmentOffset: const Offset(-160, 0),
        menuChildren: [
          BlocBuilder<VolumeCubit, VolumeState>(
            bloc: volume,
            builder: (context, state) {
              final current = state.status;
              if (current == null) return const SizedBox.shrink();
              return SizedBox(
                width: 260,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: current.muted ? 'Unmute' : 'Mute',
                      icon: Icon(
                        current.muted ? Icons.volume_off_rounded : Icons.volume_down_rounded,
                      ),
                      onPressed: volume.toggleMute,
                    ),
                    Expanded(
                      child: Slider(
                        value: current.volume.toDouble().clamp(
                          current.minVolume.toDouble(),
                          current.maxVolume.toDouble(),
                        ),
                        min: current.minVolume.toDouble(),
                        max: math.max(current.maxVolume, current.minVolume + 1).toDouble(),
                        label: '${current.volume}',
                        onChanged: (value) => volume.setVolume(value.round()),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        builder: (context, controller, _) => IconButton(
          tooltip: 'Volume',
          iconSize: 28,
          icon: Icon(status.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.access, required this.onOpenMedia});

  final MediaAccess? access;
  final VoidCallback onOpenMedia;

  @override
  Widget build(BuildContext context) {
    final (icon, title, body, action, onAction) = switch (access) {
      null => (Icons.hourglass_empty_rounded, 'Checking media…', null, null, null),
      MediaAccess.needsPermission => (
        Icons.notifications_active_rounded,
        'Connect your music',
        'Allow notification access so VELTRIX can show and control what is playing.',
        'Allow access',
        context.read<MediaPlayerCubit>().openAccessSettings,
      ),
      MediaAccess.unsupported => (
        Icons.music_off_rounded,
        'Media control unavailable',
        'This device does not share other apps’ playback.',
        'Open Media',
        onOpenMedia,
      ),
      MediaAccess.granted => (
        Icons.music_note_rounded,
        'Nothing playing',
        'Start music in your player app.',
        'Open Media',
        onOpenMedia,
      ),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy = constraints.maxHeight >= 150;
        return Center(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (roomy) ...[
                  Icon(icon, size: 40, color: context.colors.onSurfaceVariant),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Text(title, textAlign: TextAlign.center, style: context.textStyles.titleMedium),
                if (body != null && roomy) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.bodySmall,
                  ),
                ],
                if (action != null && constraints.maxHeight >= 96) ...[
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.tonal(onPressed: () => onAction?.call(), child: Text(action)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
