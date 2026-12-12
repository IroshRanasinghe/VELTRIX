import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/media_session.dart';
import '../bloc/media_player_cubit.dart';
import 'media_common.dart';
import 'player_controls.dart';

/// The player: artwork, track, seek bar, transport and (optionally) volume.
///
/// [stacked] lays it out top-to-bottom at its natural height (portrait,
/// inside a scroll view). Otherwise it fills a fixed box side by side and
/// scales its controls to the box height (landscape head units).
class NowPlayingPanel extends StatelessWidget {
  const NowPlayingPanel({
    required this.stacked,
    this.showVolume = true,
    this.maxArtwork,
    super.key,
  });

  final bool stacked;
  final bool showVolume;

  /// Upper bound for the artwork edge in the stacked layout.
  final double? maxArtwork;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MediaPlayerCubit>().state;
    final session = state.current;
    final Widget content;
    if (state.loading) {
      content = const _Loading();
    } else if (state.access == MediaAccess.unsupported) {
      content = const MediaNotice(
        icon: Icons.phonelink_off_rounded,
        title: 'Media control needs Android',
        message:
            "This device doesn't let VELTRIX see or control music playing in other apps. "
            'Run VELTRIX on an Android phone, tablet or head unit to use the Media Center.',
      );
    } else if (state.access == MediaAccess.needsPermission) {
      content = MediaNotice(
        icon: Icons.music_note_rounded,
        title: 'Connect your music',
        message:
            'To show and control what plays in Spotify, YouTube Music, radio and Bluetooth '
            'audio, Android needs you to give VELTRIX notification access. VELTRIX uses it '
            "only for media controls and doesn't read your notifications.",
        footnote:
            'If the switch is greyed out (Android 13+), open App info for VELTRIX, '
            'tap ⋮ › Allow restricted settings, then try again.',
        action: FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, AppSpacing.minTouchTarget)),
          onPressed: () => _openAccess(context),
          icon: const Icon(Icons.lock_open_rounded),
          label: const Text('Allow access'),
        ),
      );
    } else if (session == null) {
      content = const MediaNotice(
        icon: Icons.music_off_rounded,
        title: 'Nothing playing',
        message:
            'Start music in Spotify, YouTube Music or the radio, or play from your phone over '
            'Bluetooth. It will show up here.',
      );
    } else {
      content = stacked
          ? _StackedPlayer(session: session, maxArtwork: maxArtwork)
          : _SidePlayer(session: session);
    }

    final volume = showVolume && !state.loading;
    return MediaSurface(
      backdrop: ArtworkBackdrop(session: session),
      padding: EdgeInsets.all(stacked ? AppSpacing.lg : AppSpacing.lg),
      child: stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                content,
                if (volume) ...[const SizedBox(height: AppSpacing.sm), const VolumeBar()],
              ],
            )
          : Column(
              children: [
                Expanded(child: content),
                if (volume) ...[const SizedBox(height: AppSpacing.sm), const VolumeBar()],
              ],
            ),
    );
  }

  Future<void> _openAccess(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await context.read<MediaPlayerCubit>().openAccessSettings();
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Open Settings › Notifications › Notification access, then allow VELTRIX'),
        ),
      );
    }
  }
}

/// Artwork and text side by side over the controls; everything scales with
/// the height of the box so short head units (480 px) still fit.
class _SidePlayer extends StatelessWidget {
  const _SidePlayer({required this.session});

  final MediaSession session;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight;
      final buttonSize = h >= 420
          ? 96.0
          : h >= 320
          ? 80.0
          : 64.0;
      final gap = h >= 320 ? AppSpacing.md : AppSpacing.sm;
      final seekHeight = SeekBar.heightFor(context);
      final trackHeight = h - seekHeight - buttonSize - gap * 2;
      final showArtwork = trackHeight >= 72 && box.maxWidth >= 360;
      final artwork = math.min(trackHeight, box.maxWidth * 0.42);
      return Column(
        children: [
          if (trackHeight > 0)
            Expanded(
              child: Row(
                children: [
                  if (showArtwork) ...[
                    SizedBox.square(
                      dimension: artwork,
                      child: MediaArtwork(session: session),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                  ],
                  Expanded(
                    child: TrackInfo(session: session, large: trackHeight >= 180),
                  ),
                ],
              ),
            ),
          SizedBox(height: gap),
          SeekBar(session: session),
          SizedBox(height: gap),
          TransportControls(session: session, size: buttonSize),
        ],
      );
    },
  );
}

class _StackedPlayer extends StatelessWidget {
  const _StackedPlayer({required this.session, this.maxArtwork});

  final MediaSession session;
  final double? maxArtwork;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final artwork = math.min(box.maxWidth, maxArtwork ?? box.maxWidth);
      final infoHeight = MediaQuery.textScalerOf(context).scale(112);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: artwork,
            child: MediaArtwork(session: session, borderRadius: AppRadius.xlAll),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: infoHeight,
            child: TrackInfo(session: session, centered: true, large: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          SeekBar(session: session),
          const SizedBox(height: AppSpacing.md),
          TransportControls(session: session, size: box.maxWidth >= 360 ? 96 : 80),
        ],
      );
    },
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
}

/// Icon, title, message and an optional action, centred. Scrolls instead of
/// overflowing when its box is short.
class MediaNotice extends StatelessWidget {
  const MediaNotice({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.footnote,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) {
        final short = box.maxHeight.isFinite && box.maxHeight < 260;
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!short) ...[
                    Icon(icon, size: 56, color: scheme.primary),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Text(title, textAlign: TextAlign.center, style: text.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (action != null) ...[const SizedBox(height: AppSpacing.lg), action!],
                  if (footnote != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      footnote!,
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
