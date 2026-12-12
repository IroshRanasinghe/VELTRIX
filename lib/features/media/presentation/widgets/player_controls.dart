import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/media_session.dart';
import '../bloc/media_player_cubit.dart';
import '../bloc/volume_cubit.dart';
import '../formatting/media_format.dart';
import 'media_common.dart';

/// "PLAYING VIA SPOTIFY", the title and "Artist · Album", as in the spec.
/// Sizes to its content; when its box is short it drops the least
/// important lines instead of overflowing.
class TrackInfo extends StatelessWidget {
  const TrackInfo({required this.session, this.centered = false, this.titleSize = 38, super.key});

  final MediaSession session;
  final bool centered;

  /// Title font size; the spec's hero player uses 38.
  final double titleSize;

  /// "Artist · Album", or whichever of them is known.
  static String? subtitleOf(MediaSession session) {
    final parts = [?session.artist, ?session.album];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// The source line: "Playing via Spotify", "Paused · Spotify", ...
  static String sourceLineOf(MediaSession session) {
    final status = MediaFormat.statusLabel(session);
    return status == null ? 'Playing via ${session.appName}' : '$status · ${session.appName}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final error = session.status == MediaPlaybackStatus.error;
    final labelStyle = text.labelMedium?.copyWith(
      fontSize: 12,
      height: 1.3,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.9,
      color: error ? scheme.error : scheme.primary,
    );
    final titleStyle = text.headlineSmall?.copyWith(
      fontSize: titleSize,
      height: 1.1,
      fontWeight: FontWeight.w700,
    );
    final subtitleStyle = text.titleMedium?.copyWith(
      fontSize: titleSize >= 32 ? 18 : 16,
      height: 1.3,
      color: scheme.onSurfaceVariant,
    );
    final subtitle = subtitleOf(session);
    final align = centered ? TextAlign.center : TextAlign.start;

    return LayoutBuilder(
      builder: (context, box) {
        double lineHeight(TextStyle? style) =>
            (style?.fontSize ?? 14) * (style?.height ?? 1.3) * scale + 2;
        final titleLine = lineHeight(titleStyle);
        var budget = box.maxHeight.isFinite ? box.maxHeight : double.infinity;
        bool fits(double height) {
          if (budget < height) return false;
          budget -= height;
          return true;
        }

        // Priority: title, subtitle, source line, second title line.
        final showTitle = fits(titleLine);
        final showSubtitle = subtitle != null && fits(lineHeight(subtitleStyle));
        final showLabel = fits(lineHeight(labelStyle) + AppSpacing.sm);
        final twoLineTitle = budget >= titleLine;

        return ClipRect(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [
                if (showLabel) ...[
                  Text(
                    sourceLineOf(session).toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: align,
                    style: labelStyle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (showTitle)
                  Text(
                    session.title ?? session.appName,
                    maxLines: twoLineTitle ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: align,
                    style: titleStyle,
                  ),
                if (showSubtitle)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: align,
                    style: subtitleStyle,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Elapsed / total time with a large-thumb seek slider. Apps that don't
/// accept seeking get a read-only bar; live streams get a LIVE badge.
class SeekBar extends StatefulWidget {
  const SeekBar({required this.session, super.key});

  final MediaSession session;

  /// Height the bar needs: slider row plus time labels.
  static double heightFor(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    final line = (style?.fontSize ?? 14) * (style?.height ?? 1.45);
    return _barHeight + MediaQuery.textScalerOf(context).scale(line) + 2;
  }

  static const double _barHeight = 36;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  /// Thumb position while the user drags, and until the app reports the new
  /// position (so the thumb doesn't jump back for a moment).
  double? _dragMs;
  Timer? _settle;

  @override
  void didUpdateWidget(SeekBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changedTrack = oldWidget.session.trackKey != widget.session.trackKey;
    final newPosition = oldWidget.session.position != widget.session.position;
    if (_dragMs != null && _settle != null && (changedTrack || newPosition)) _release();
  }

  void _release() {
    _settle?.cancel();
    _settle = null;
    _dragMs = null;
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final scheme = Theme.of(context).colorScheme;
    final timeStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: 12,
      color: scheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return SizedBox(
      height: SeekBar.heightFor(context),
      child: PlaybackTicker(
        session: session,
        builder: (context, position) {
          final duration = session.duration;
          if (duration == null) {
            return Row(
              children: [
                _LiveBadge(color: scheme.error),
                const Spacer(),
                if (position != null) Text(MediaFormat.playbackTime(position), style: timeStyle),
              ],
            );
          }
          final totalMs = duration.inMilliseconds.toDouble();
          final valueMs = (_dragMs ?? position?.inMilliseconds.toDouble() ?? 0).clamp(0.0, totalMs);
          final bar = session.canSeek
              ? SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    activeTrackColor: scheme.primary,
                    inactiveTrackColor: scheme.surfaceContainerHighest,
                    thumbColor: scheme.primary,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 26),
                  ),
                  child: Slider(
                    value: valueMs,
                    max: totalMs,
                    semanticFormatterCallback: (value) =>
                        MediaFormat.playbackTime(Duration(milliseconds: value.round())),
                    onChanged: (value) => setState(() {
                      _settle?.cancel();
                      _settle = null;
                      _dragMs = value;
                    }),
                    onChangeEnd: (value) {
                      unawaited(
                        context.read<MediaPlayerCubit>().seek(
                          Duration(milliseconds: value.round()),
                        ),
                      );
                      // Fall back to the reported position if the app never answers.
                      _settle = Timer(const Duration(seconds: 2), () {
                        if (mounted) setState(_release);
                      });
                    },
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: ClipRRect(
                    borderRadius: AppRadius.pillAll,
                    child: LinearProgressIndicator(
                      value: totalMs <= 0 ? 0 : valueMs / totalMs,
                      minHeight: 6,
                      color: scheme.primary,
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                );
          return Column(
            children: [
              // Takes what the time labels leave, so the bar can't overflow.
              Expanded(child: Center(child: bar)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Row(
                  children: [
                    Text(
                      MediaFormat.playbackTime(Duration(milliseconds: valueMs.round())),
                      style: timeStyle,
                    ),
                    const Spacer(),
                    Text(MediaFormat.playbackTime(duration), style: timeStyle),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
    decoration: BoxDecoration(
      borderRadius: AppRadius.pillAll,
      border: Border.all(color: color),
    ),
    child: Text(
      'LIVE',
      style: Theme.of(
        context,
      ).textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
    ),
  );
}

/// Shuffle, Previous, Play/Pause, Next and Like as rounded squares: 72dp
/// (radius 22) on s3, Play 92dp (radius 28) filled with the accent and
/// glowing. Sizes scale with [playSize]; nothing goes under 56dp.
///
/// A control the app doesn't accept is disabled. Shuffle and Like are the
/// app's own actions (or its rating): they give way first when the row is
/// too narrow, starting with whichever the app doesn't offer.
class TransportControls extends StatelessWidget {
  const TransportControls({
    required this.session,
    this.playSize = 92,
    this.centered = false,
    super.key,
  });

  final MediaSession session;
  final double playSize;
  final bool centered;

  static const double minPlaySize = 72;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cubit = context.read<MediaPlayerCubit>();
      final scheme = Theme.of(context).colorScheme;
      final canShuffle = session.shuffleAction != null;
      final canLike = session.canLike;

      // Largest layout that fits: all five, then without unsupported extras,
      // then the three transport buttons alone.
      var play = playSize;
      var showShuffle = true;
      var showLike = true;
      double widthFor(double play, int extras) {
        final secondary = _secondary(play);
        final gap = play * 18 / 92;
        return play + secondary * (2 + extras) + gap * (2 + extras);
      }

      int extras() => (showShuffle ? 1 : 0) + (showLike ? 1 : 0);
      while (box.maxWidth.isFinite && widthFor(play, extras()) > box.maxWidth) {
        if (play > minPlaySize) {
          play = math.max(minPlaySize, play - 4);
        } else if (showShuffle && !canShuffle) {
          showShuffle = false;
        } else if (showLike && !canLike) {
          showLike = false;
        } else if (showShuffle) {
          showShuffle = false;
        } else if (showLike) {
          showLike = false;
        } else {
          break;
        }
      }
      final secondary = _secondary(play);
      final gap = play * 18 / 92;
      final waiting =
          session.status == MediaPlaybackStatus.buffering ||
          session.status == MediaPlaybackStatus.connecting;
      final playing = session.isPlaying;
      final liked = session.isLiked;

      final buttons = <Widget>[
        if (showShuffle)
          _ControlButton(
            tooltip: 'Shuffle',
            icon: Icons.shuffle_rounded,
            size: secondary,
            onPressed: canShuffle ? cubit.shuffle : null,
          ),
        _ControlButton(
          tooltip: 'Previous',
          icon: Icons.skip_previous_rounded,
          size: secondary,
          onPressed: session.can(MediaControl.previous) ? cubit.skipPrevious : null,
        ),
        SizedBox.square(
          dimension: play,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _ControlButton(
                tooltip: playing ? 'Pause' : 'Play',
                icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: play,
                primary: true,
                onPressed: session.canTogglePlayback ? cubit.togglePlayPause : null,
              ),
              if (waiting)
                IgnorePointer(
                  child: Padding(
                    padding: EdgeInsets.all(play * 0.18),
                    child: CircularProgressIndicator(strokeWidth: 3, color: scheme.onPrimary),
                  ),
                ),
            ],
          ),
        ),
        _ControlButton(
          tooltip: 'Next',
          icon: Icons.skip_next_rounded,
          size: secondary,
          onPressed: session.can(MediaControl.next) ? cubit.skipNext : null,
        ),
        if (showLike)
          _ControlButton(
            tooltip: liked ? 'Unlike' : 'Like',
            icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: secondary,
            selected: liked,
            onPressed: canLike ? cubit.toggleLike : null,
          ),
      ];
      return Row(
        mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          for (final (i, button) in buttons.indexed) ...[if (i > 0) SizedBox(width: gap), button],
        ],
      );
    },
  );

  static double _secondary(double play) =>
      math.max(AppSpacing.minTouchTarget, play * 72 / 92).roundToDouble();
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.tooltip,
    required this.icon,
    required this.size,
    required this.onPressed,
    this.primary = false,
    this.selected = false,
  });

  final String tooltip;
  final IconData icon;
  final double size;
  final VoidCallback? onPressed;

  /// Play/Pause: accent fill and glow.
  final bool primary;

  /// Toggled on (a liked track): accent icon.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = size * (primary ? 28 / 92 : 22 / 72);
    final enabled = onPressed != null;
    final button = IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      isSelected: selected,
      iconSize: size * (primary ? 0.4 : 0.42),
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        backgroundColor: primary ? scheme.primary : scheme.surfaceContainerHighest,
        foregroundColor: primary
            ? scheme.onPrimary
            : selected
            ? scheme.primary
            : scheme.onSurface,
        disabledBackgroundColor: primary
            ? scheme.primary.withValues(alpha: 0.35)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.3),
      ),
      icon: Icon(icon),
    );
    if (!primary || !enabled) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.33), blurRadius: 34)],
      ),
      child: button,
    );
  }
}

/// Media volume as in the spec: speaker-low (−1 step), a slider of up to
/// 340dp, speaker-high (+1 step) and a "Media volume 64%" chip that mutes.
/// Shown only where the platform lets apps change media volume.
class VolumeBar extends StatefulWidget {
  const VolumeBar({super.key});

  static const double height = AppSpacing.minTouchTarget;
  static const double maxSliderWidth = 340;

  @override
  State<VolumeBar> createState() => _VolumeBarState();
}

class _VolumeBarState extends State<VolumeBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final status = context.select((VolumeCubit c) => c.state.status);
    if (status == null) return const SizedBox.shrink();
    final cubit = context.read<VolumeCubit>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (!status.adjustable) {
      return SizedBox(
        height: VolumeBar.height,
        child: Row(
          children: [
            Icon(Icons.volume_up_rounded, color: scheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'Volume is set by the vehicle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }

    final value = _drag ?? status.volume.toDouble();
    final shownLevel = status.muted && _drag == null
        ? 0
        : ((value - status.minVolume) / (status.maxVolume - status.minVolume) * 100).round();
    final stepStyle = IconButton.styleFrom(
      foregroundColor: scheme.onSurfaceVariant,
      minimumSize: const Size.square(AppSpacing.minTouchTarget),
    );
    return SizedBox(
      height: VolumeBar.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final roomy = box.maxWidth >= 440;
          return Row(
            children: [
              IconButton(
                tooltip: 'Volume down',
                iconSize: 26,
                style: stepStyle,
                icon: const Icon(Icons.volume_down_rounded),
                onPressed: status.volume > status.minVolume ? () => cubit.step(-1) : null,
              ),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: VolumeBar.maxSliderWidth),
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 6,
                      activeTrackColor: scheme.primary,
                      inactiveTrackColor: scheme.surfaceContainerHighest,
                      thumbColor: scheme.primary,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
                      tickMarkShape: SliderTickMarkShape.noTickMark,
                      showValueIndicator: ShowValueIndicator.never,
                    ),
                    child: Slider(
                      value: value.clamp(status.minVolume.toDouble(), status.maxVolume.toDouble()),
                      min: status.minVolume.toDouble(),
                      max: status.maxVolume.toDouble(),
                      divisions: status.maxVolume - status.minVolume,
                      semanticFormatterCallback: (_) => '$shownLevel%',
                      onChanged: (value) {
                        setState(() => _drag = value);
                        // Applied live, so the driver hears the level while dragging.
                        unawaited(cubit.setVolume(value.round()));
                      },
                      onChangeEnd: (_) => setState(() => _drag = null),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Volume up',
                iconSize: 26,
                style: stepStyle,
                icon: const Icon(Icons.volume_up_rounded),
                onPressed: status.volume < status.maxVolume ? () => cubit.step(1) : null,
              ),
              const SizedBox(width: AppSpacing.xs),
              _VolumeChip(
                muted: status.muted,
                level: shownLevel,
                showLabel: roomy,
                onPressed: cubit.toggleMute,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Media volume 64%" pill; tapping it mutes or unmutes. The whole 56dp
/// row height is the touch target.
class _VolumeChip extends StatelessWidget {
  const _VolumeChip({
    required this.muted,
    required this.level,
    required this.showLabel,
    required this.onPressed,
  });

  final bool muted;
  final int level;
  final bool showLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: 13,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Tooltip(
      message: muted ? 'Unmute' : 'Mute',
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppRadius.pillAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            child: Center(
              widthFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (muted) ...[
                      Icon(Icons.volume_off_rounded, size: 16, color: scheme.primary),
                      const SizedBox(width: 6),
                    ],
                    if (showLabel) Text('Media volume ', style: style),
                    Text('$level%', style: style),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
