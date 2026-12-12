import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/media_app.dart';
import '../../domain/entities/media_session.dart';
import '../bloc/media_library_cubit.dart';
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
    final volume = showVolume && !state.loading;
    const volumeRow = [SizedBox(height: AppSpacing.sm), VolumeBar()];

    final Widget body;
    if (session != null && state.access == MediaAccess.granted) {
      body = stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StackedPlayer(session: session, maxArtwork: maxArtwork),
                if (volume) ...volumeRow,
              ],
            )
          // Side by side, the volume row sits in the info column.
          : _SidePlayer(session: session, showVolume: volume);
    } else {
      final notice = _notice(context, state);
      body = stacked
          ? Column(mainAxisSize: MainAxisSize.min, children: [notice, if (volume) ...volumeRow])
          : Column(
              children: [
                Expanded(child: notice),
                if (volume) ...volumeRow,
              ],
            );
    }

    return MediaSurface(
      hero: true,
      padding: stacked
          ? const EdgeInsets.all(AppSpacing.lg)
          : const EdgeInsets.symmetric(horizontal: 28, vertical: AppSpacing.xl),
      child: body,
    );
  }

  /// What the panel says when there is no session to control.
  Widget _notice(BuildContext context, MediaPlayerState state) {
    if (state.loading) return const _Loading();
    return switch (state.access) {
      MediaAccess.unsupported => const MediaNotice(
        icon: Icons.phonelink_off_rounded,
        title: 'Media control needs Android',
        message:
            "This device doesn't let VELTRIX see or control music playing in other apps. "
            'Run VELTRIX on an Android phone, tablet or head unit to use the Media Center.',
      ),
      MediaAccess.needsPermission => MediaNotice(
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
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          ),
          onPressed: () => _openAccess(context),
          icon: const Icon(Icons.lock_open_rounded),
          label: const Text('Allow access'),
        ),
      ),
      _ => const _NothingPlaying(),
    };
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

/// The spec's hero layout: 300dp artwork on the left; source line, title,
/// "Artist · Album", progress, transport and volume on the right. Shrinks
/// for short head units (480 px) but keeps Play at 72dp or more.
class _SidePlayer extends StatelessWidget {
  const _SidePlayer({required this.session, required this.showVolume});

  final MediaSession session;
  final bool showVolume;

  static const double maxArtwork = 300;
  static const double artworkGap = 30;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final h = box.maxHeight;
      final play = h >= 420
          ? 92.0
          : h >= 340
          ? 80.0
          : TransportControls.minPlaySize;
      final gap = h >= 380 ? AppSpacing.lg : AppSpacing.sm;
      final artwork = math.min(maxArtwork, math.min(h, box.maxWidth * 0.4));
      final showArtwork = artwork >= 140 && box.maxWidth >= 560;
      final infoWidth = box.maxWidth - (showArtwork ? artwork + artworkGap : 0);
      final titleSize = infoWidth >= 480
          ? 38.0
          : infoWidth >= 360
          ? 32.0
          : 26.0;
      return Row(
        children: [
          if (showArtwork) ...[
            HeroArtwork(session: session, size: artwork),
            const SizedBox(width: artworkGap),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: TrackInfo(session: session, titleSize: titleSize),
                ),
                SizedBox(height: gap),
                SeekBar(session: session),
                SizedBox(height: gap),
                TransportControls(session: session, playSize: play),
                if (showVolume) ...[SizedBox(height: gap * 0.5), const VolumeBar()],
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Portrait: artwork, text, progress and controls, centred.
class _StackedPlayer extends StatelessWidget {
  const _StackedPlayer({required this.session, this.maxArtwork});

  final MediaSession session;
  final double? maxArtwork;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final artwork = math.min(box.maxWidth, maxArtwork ?? box.maxWidth);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeroArtwork(session: session, size: artwork),
          const SizedBox(height: AppSpacing.xl),
          TrackInfo(session: session, centered: true, titleSize: box.maxWidth >= 420 ? 32 : 26),
          const SizedBox(height: AppSpacing.md),
          SeekBar(session: session),
          const SizedBox(height: AppSpacing.md),
          TransportControls(session: session, centered: true),
        ],
      );
    },
  );
}

/// Artwork as the spec draws it: 20dp corners and a deep drop shadow.
class HeroArtwork extends StatelessWidget {
  const HeroArtwork({required this.session, required this.size, super.key});

  final MediaSession session;
  final double size;

  static const BorderRadius radius = BorderRadius.all(Radius.circular(20));

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      borderRadius: radius,
      boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 40, offset: Offset(0, 20))],
    ),
    child: MediaArtwork(session: session, borderRadius: radius),
  );
}

/// No session: say so, and offer the preferred (or first installed) player
/// instead of fake controls.
class _NothingPlaying extends StatelessWidget {
  const _NothingPlaying();

  @override
  Widget build(BuildContext context) {
    final library = context.watch<MediaLibraryCubit>().state;
    final player = library.supported ? library.defaultPlayer : null;
    return MediaNotice(
      icon: Icons.music_off_rounded,
      title: 'Nothing playing',
      message:
          'Start music in Spotify, YouTube Music or the radio, or play from your phone over '
          'Bluetooth. It will show up here.',
      action: player == null
          ? null
          : FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
              ),
              onPressed: () => _open(context, player),
              icon: AppIconImage(icon: player.icon, fallback: Icons.play_arrow_rounded, size: 24),
              label: Text('Open ${player.label}'),
            ),
    );
  }

  Future<void> _open(BuildContext context, MediaApp app) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await context.read<MediaLibraryCubit>().open(app.packageName)) {
      messenger.showSnackBar(SnackBar(content: Text("Couldn't open ${app.label}")));
    }
  }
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
