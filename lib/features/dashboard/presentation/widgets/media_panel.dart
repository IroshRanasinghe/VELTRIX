import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../media/domain/entities/media_app.dart';
import '../../../media/domain/entities/media_session.dart';
import '../../../media/domain/media_catalog.dart';
import '../../../media/presentation/bloc/media_library_cubit.dart';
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
  const HomeMediaPanel({required this.onOpenMedia, this.banner = false, super.key});

  final VoidCallback onOpenMedia;

  /// Atlas's tall column (mockup 03): the source as the eyebrow, wide
  /// banner art above a left-aligned title, progress without times, and
  /// previous / play / next only. Falls back to the standard row layout
  /// where the panel is too short for the banner. Hero keeps `false`
  /// (mockup 02: art beside the title).
  final bool banner;

  /// The banner variant's artwork.
  static const Key bannerArtKey = Key('home-media-banner-art');

  /// Nothing to show or control: the empty state, without controls.
  static bool isEmpty(MediaSession? session) =>
      session == null || !session.hasTrack && !session.isPlaying;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MediaPlayerCubit>().state;
    final session = state.current;
    final empty = session == null || isEmpty(session);
    return DashboardPanel(
      // Tapping outside the controls opens the full Media Center.
      onTap: onOpenMedia,
      // Waiting for a player: a dashed outline (mockup 05).
      dashed: empty,
      semanticLabel: empty
          ? 'Media. Open Media'
          : 'Now playing ${session.title ?? session.appName}'
                '${session.artist == null ? '' : ' by ${session.artist}'}. Open Media',
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Decided here, so the eyebrow matches what is drawn: the source
          // alone over the banner, "NOW PLAYING · app" in the row fallback.
          final showBanner =
              banner &&
              !empty &&
              _BannerNowPlaying.fits(
                context,
                session,
                Size(
                  constraints.maxWidth,
                  constraints.maxHeight - _Header.maxHeight(context) - AppSpacing.md,
                ),
              );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(session: empty ? null : session, sourceLabel: showBanner),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: empty
                    ? _EmptyState(access: state.access, onOpenMedia: onOpenMedia)
                    : showBanner
                    ? _BannerNowPlaying(session: session)
                    : _NowPlaying(session: session, height: constraints.maxHeight),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "LIVE RADIO" for a tuner, "NOW PLAYING · app" otherwise, "MEDIA" with
/// nothing to show (mockups 02 and 05). With [sourceLabel] (mockup 03's
/// "INTERNET RADIO") a non-tuner session is labelled by its source app alone.
class _Header extends StatelessWidget {
  const _Header({required this.session, this.sourceLabel = false});

  final MediaSession? session;
  final bool sourceLabel;

  /// The most the header can take: its label line, or the playing glyph or
  /// the DEMO DATA badge where those are taller. Generous on purpose, so a
  /// banner chosen with it always has its room.
  static double maxHeight(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final line = scaler.scale(context.textStyles.labelSmall?.fontSize ?? 12) * 1.5;
    final badge = scaler.scale(10) * 1.5 + AppSpacing.xs + 2;
    return math.max(math.max(line, badge), 18);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = this.session;
    final label = context.textStyles.labelSmall?.copyWith(letterSpacing: 1.8);
    return Row(
      children: [
        // One run, so the source app is what gets cut short, not the label.
        Expanded(
          child: Text.rich(
            TextSpan(
              children: switch (session) {
                null => [TextSpan(text: 'MEDIA', style: label)],
                _ when session.sourceKind == MediaSourceKind.radio => [
                  TextSpan(
                    text: 'LIVE RADIO',
                    style: label?.copyWith(color: colors.primary),
                  ),
                ],
                _ when sourceLabel => [
                  TextSpan(
                    text: session.appName.toUpperCase(),
                    style: label?.copyWith(color: colors.primary),
                  ),
                ],
                _ => [
                  TextSpan(
                    text: 'NOW PLAYING',
                    style: label?.copyWith(color: colors.primary),
                  ),
                  TextSpan(text: '  ·  ${session.appName}', style: label),
                ],
              },
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const DemoBadge(),
        if (session != null && session.isPlaying) ...[
          const SizedBox(width: AppSpacing.sm),
          ExcludeSemantics(
            child: Icon(Icons.graphic_eq_rounded, size: 18, color: colors.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.session, required this.height});

  final MediaSession session;
  final double height;

  /// Mockup 02: 76 px artwork beside the title.
  static const double artSize = 76;

  /// Below this the artwork and title get no more room, so the controls
  /// drop to their smaller size.
  static const double _minInfoHeight = 48;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final text = context.textStyles;
      // Line budget at the user's text size, so large text drops the
      // second title line and then the artist instead of clipping.
      final scaler = MediaQuery.textScalerOf(context);
      final titleLine = scaler.scale(text.titleLarge?.fontSize ?? 22) * 1.35;
      final artistLine = scaler.scale(text.bodyMedium?.fontSize ?? 16) * 1.5;
      // Bar plus one line of times, at the user's text size. Dropped when
      // it would leave no line for the title.
      final barHeight = 14 + scaler.scale(context.textStyles.labelSmall?.fontSize ?? 12) * 1.4;
      final showProgress =
          !session.isLive &&
          session.position != null &&
          constraints.maxHeight - _Controls.playSmall - barHeight - AppSpacing.md >= titleLine;
      final progressHeight = showProgress ? barHeight : 0.0;
      final large =
          constraints.maxHeight - _Controls.playLarge - progressHeight - AppSpacing.md >=
          _minInfoHeight;
      final controlsHeight = large ? _Controls.playLarge : _Controls.playSmall;
      final infoHeight = constraints.maxHeight - controlsHeight - progressHeight - AppSpacing.md;
      final stacked = infoHeight >= 220 && constraints.maxWidth >= 260;
      final art = math.min(math.min(infoHeight, constraints.maxWidth * 0.38), artSize);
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
                        const SizedBox(width: AppSpacing.md + AppSpacing.xxs),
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
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: controlsHeight,
            child: _Controls(session: session, large: large),
          ),
        ],
      );
    },
  );
}

/// Mockup 03's tall Atlas column: banner art (about 296 × 150) above a
/// left-aligned title and artist, a progress bar without times, then
/// previous / play / next. Top-aligned; the rest of the panel stays empty.
/// [HomeMediaPanel] uses it only where it [fits]; otherwise the standard
/// row layout (kept here too as a guard).
class _BannerNowPlaying extends StatelessWidget {
  const _BannerNowPlaying({required this.session});

  final MediaSession session;

  /// Mockup 03's art: at most 150 dp tall, 296 × 150 in proportion; and the
  /// least worth drawing.
  static const double _artHeight = 150;
  static const double _artAspect = 296 / 150;
  static const double _minArtHeight = 90;

  /// Progress bar height (mockup 03's `.bar`: 5 px, no times).
  static const double _barHeight = 5;

  /// Mockup 03's column gap between art, titles, bar and controls (12 px).
  static const double _gap = AppSpacing.md;

  /// Whether the banner has room for useful art in [size].
  static bool fits(BuildContext context, MediaSession session, Size size) =>
      _art(context, session, size) >= _minArtHeight;

  /// The art height in [size]: what is left under it, capped by the
  /// mockup's height and proportion.
  static double _art(BuildContext context, MediaSession session, Size size) {
    final text = context.textStyles;
    final scaler = MediaQuery.textScalerOf(context);
    final titleLine = scaler.scale(text.titleMedium?.fontSize ?? 18) * 1.35;
    final artistLine = scaler.scale(text.bodySmall?.fontSize ?? 14) * 1.5;
    final showProgress = !session.isLive && session.position != null;
    final below =
        _gap +
        titleLine +
        (session.artist == null ? 0 : artistLine) +
        (showProgress ? _gap + _barHeight : 0) +
        _gap +
        _Controls.playLarge;
    return math.min(math.min(_artHeight, size.width / _artAspect), size.height - below);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final text = context.textStyles;
      final showProgress = !session.isLive && session.position != null;
      final art = _art(context, session, constraints.biggest);
      if (art < _minArtHeight) {
        return _NowPlaying(session: session, height: constraints.maxHeight);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            key: HomeMediaPanel.bannerArtKey,
            height: art,
            child: MediaArtwork(session: session, square: false),
          ),
          const SizedBox(height: _gap),
          Text(
            session.title ?? session.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // Mockup 03: 18 px semibold title, 14 px muted artist.
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (session.artist != null)
            Text(
              session.artist!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          if (showProgress) ...[
            const SizedBox(height: _gap),
            PlaybackTicker(
              session: session,
              builder: (context, _) => ClipRRect(
                borderRadius: AppRadius.pillAll,
                child: LinearProgressIndicator(
                  value: session.progressAt(DateTime.now()) ?? 0,
                  minHeight: _barHeight,
                ),
              ),
            ),
          ],
          const SizedBox(height: _gap),
          SizedBox(
            height: _Controls.playLarge,
            child: _Controls(session: session, large: true, showVolume: false),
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

/// Mockup `.cb` buttons: s3 rounded squares beside a larger Ion Play,
/// spread across the panel. They shrink to the touch minimum before the
/// row scales down.
class _Controls extends StatelessWidget {
  const _Controls({required this.session, required this.large, this.showVolume = true});

  final MediaSession session;
  final bool large;

  /// Mockup 03's Atlas column draws previous / play / next only.
  final bool showVolume;

  /// Mockup 02: 74 px Play, 60 px side buttons.
  static const double playLarge = 74;
  static const double playSmall = 60;
  static const double sideLarge = 60;
  static const double sideSmall = AppSpacing.minTouchTarget;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MediaPlayerCubit>();
    final volume = context.select((VolumeCubit c) => c.state.status);
    final hasVolume = showVolume && volume != null && volume.adjustable;
    final playing = session.isPlaying;
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideCount = hasVolume ? 3 : 2;
        var play = large ? playLarge : playSmall;
        var side = large ? sideLarge : sideSmall;
        if (play + side * sideCount > constraints.maxWidth) {
          play = playSmall;
          side = sideSmall;
        }
        final buttons = [
          _SideButton(
            size: side,
            tooltip: 'Previous',
            icon: Icons.skip_previous_rounded,
            onPressed: session.can(MediaControl.previous) ? cubit.skipPrevious : null,
          ),
          _PlayButton(
            size: play,
            playing: playing,
            onPressed: session.canTogglePlayback ? cubit.togglePlayPause : null,
          ),
          _SideButton(
            size: side,
            tooltip: 'Next',
            icon: Icons.skip_next_rounded,
            onPressed: session.can(MediaControl.next) ? cubit.skipNext : null,
          ),
          if (hasVolume) _VolumeButton(size: side),
        ];
        final fits = play + side * sideCount <= constraints.maxWidth;
        return fits
            ? Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: buttons)
            : FittedBox(
                child: Row(mainAxisSize: MainAxisSize.min, children: buttons),
              );
      },
    );
  }
}

/// Mockup `.cb`: an s3 square with 18 px corners.
const BorderRadius _sideRadius = BorderRadius.all(Radius.circular(18));

ButtonStyle _sideStyle(BuildContext context, double size) {
  final colors = context.colors;
  return IconButton.styleFrom(
    fixedSize: Size.square(size),
    minimumSize: Size.square(size),
    backgroundColor: colors.surfaceContainerHigh,
    foregroundColor: colors.onSurface,
    disabledBackgroundColor: colors.surfaceContainerHigh.withValues(alpha: 0.5),
    shape: const RoundedRectangleBorder(borderRadius: _sideRadius),
    iconSize: 26,
  );
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.size,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final double size;
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    style: _sideStyle(context, size),
    icon: Icon(icon),
    onPressed: onPressed,
  );
}

/// Mockup `.cb.play`: an Ion square with 24 px corners and a soft glow.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.size, required this.playing, required this.onPressed});

  final double size;
  final bool playing;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.xlAll,
        boxShadow: [
          if (onPressed != null)
            BoxShadow(color: context.semanticColors.accentGlow, blurRadius: 26),
        ],
      ),
      child: IconButton.filled(
        tooltip: playing ? 'Pause' : 'Play',
        style: IconButton.styleFrom(
          fixedSize: Size.square(size),
          minimumSize: Size.square(size),
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
          iconSize: size * 0.48,
        ),
        icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
        onPressed: onPressed,
      ),
    );
  }
}

/// Media volume, only where the platform lets VELTRIX change it.
class _VolumeButton extends StatelessWidget {
  const _VolumeButton({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final volume = context.watch<VolumeCubit>();
    final status = volume.state.status;
    if (status == null || !status.adjustable) return const SizedBox.shrink();
    return MenuAnchor(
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
        style: _sideStyle(context, size),
        icon: Icon(status.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// What an empty media surface says and offers: Home's media panel and the
/// Cockpit now-playing strip share it, so both explain the same way.
class MediaEmptyMessage {
  const MediaEmptyMessage({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    this.onAction,
  });

  /// For [access], as seen from [context] (watches `MediaLibraryCubit` for
  /// the player "Nothing playing" offers to open).
  factory MediaEmptyMessage.of(
    BuildContext context, {
    required MediaAccess? access,
    required VoidCallback onOpenMedia,
  }) {
    final library = context.watch<MediaLibraryCubit>().state;
    final player = library.supported ? library.defaultPlayer : null;
    return switch (access) {
      null => const MediaEmptyMessage(
        icon: Icons.hourglass_empty_rounded,
        title: 'Checking media…',
      ),
      MediaAccess.needsPermission => MediaEmptyMessage(
        icon: Icons.notifications_active_rounded,
        title: 'Connect your music',
        body: 'Allow notification access so VELTRIX can show and control what is playing.',
        action: 'Allow access',
        onAction: context.read<MediaPlayerCubit>().openAccessSettings,
      ),
      MediaAccess.unsupported => MediaEmptyMessage(
        icon: Icons.music_off_rounded,
        title: 'Media control unavailable',
        body: 'This device does not share other apps’ playback.',
        action: 'Open Media',
        onAction: onOpenMedia,
      ),
      MediaAccess.granted => MediaEmptyMessage(
        icon: Icons.music_note_rounded,
        title: 'Nothing playing',
        body: 'No controls until a player is active.',
        action: player == null ? 'Open Media' : 'Open ${player.label}',
        onAction: player == null ? onOpenMedia : () => _openPlayer(context, player),
      ),
    };
  }

  final IconData icon;
  final String title;
  final String? body;
  final String? action;
  final VoidCallback? onAction;
}

Future<void> _openPlayer(BuildContext context, MediaApp app) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!await context.read<MediaLibraryCubit>().open(app.packageName)) {
    messenger.showSnackBar(SnackBar(content: Text("Couldn't open ${app.label}")));
  }
}

/// Nothing to control: say why, offer the one action that helps, and show
/// no transport controls (mockup 05: "Nothing playing · No controls until
/// a player is active · Open Spotify").
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.access, required this.onOpenMedia});

  final MediaAccess? access;
  final VoidCallback onOpenMedia;

  @override
  Widget build(BuildContext context) {
    final MediaEmptyMessage(:title, :body, :action, :onAction) = MediaEmptyMessage.of(
      context,
      access: access,
      onOpenMedia: onOpenMedia,
    );
    final text = context.textStyles;
    final titleStyle = text.titleLarge?.copyWith(fontWeight: FontWeight.w600);
    final bodyStyle = text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure the text as laid out, so the action pill is shown only
        // where it fits and is never clipped. The body takes two lines where
        // they fit, else one (ellipsised), else it is left out.
        final width = constraints.maxWidth;
        final titleHeight = _measure(context, title, titleStyle, 1, width);
        final showAction =
            action != null &&
            constraints.maxHeight >= titleHeight + AppSpacing.md + AppSpacing.minTouchTarget;
        final actionHeight = showAction ? AppSpacing.md + AppSpacing.minTouchTarget : 0.0;
        bool fits(int lines) =>
            constraints.maxHeight >=
            titleHeight +
                AppSpacing.sm +
                _measure(context, body!, bodyStyle, lines, width) +
                actionHeight;
        final bodyLines = body == null
            ? 0
            : fits(2)
            ? 2
            : fits(1)
            ? 1
            : 0;
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle),
              if (bodyLines > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(body!, maxLines: bodyLines, overflow: TextOverflow.ellipsis, style: bodyStyle),
              ],
              if (showAction) ...[
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg + AppSpacing.xxs),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => onAction?.call(),
                  child: Text(action, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Height of [value] laid out like the `Text` below it.
  static double _measure(
    BuildContext context,
    String value,
    TextStyle? style,
    int maxLines,
    double maxWidth,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: DefaultTextStyle.of(context).style.merge(style)),
      maxLines: maxLines,
      ellipsis: '…',
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: maxWidth);
    final height = painter.height;
    painter.dispose();
    return height;
  }
}
