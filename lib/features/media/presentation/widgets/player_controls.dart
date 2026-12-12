import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/audio_status.dart';
import '../../domain/entities/media_session.dart';
import '../bloc/media_player_cubit.dart';
import '../bloc/volume_cubit.dart';
import '../formatting/media_format.dart';
import 'media_common.dart';

/// Source badge, title, artist and album. Drops the least important lines
/// when its box is short instead of overflowing.
class TrackInfo extends StatelessWidget {
  const TrackInfo({required this.session, this.centered = false, this.large = false, super.key});

  final MediaSession session;
  final bool centered;

  /// Bigger type for roomy layouts.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final titleStyle = (large ? text.headlineSmall : text.titleLarge)?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final artistStyle = (large ? text.titleMedium : text.bodyLarge)?.copyWith(
      color: scheme.onSurface.withValues(alpha: 0.85),
    );
    final albumStyle = text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final align = centered ? TextAlign.center : TextAlign.start;

    return LayoutBuilder(
      builder: (context, box) {
        double lineHeight(TextStyle? style) =>
            (style?.fontSize ?? 14) * (style?.height ?? 1.3) * scale + 2;
        final titleLine = lineHeight(titleStyle);
        var budget = box.maxHeight;
        bool fits(double height) {
          if (budget < height) return false;
          budget -= height;
          return true;
        }

        // Priority: title, artist, source badge, album, second title line.
        final showTitle = fits(titleLine);
        final showArtist = session.artist != null && fits(lineHeight(artistStyle));
        final showBadge = fits(28 * scale);
        final showAlbum = session.album != null && fits(lineHeight(albumStyle));
        final twoLineTitle = budget >= titleLine;

        final children = <Widget>[
          if (showBadge) ...[_SourceBadge(session: session), const SizedBox(height: AppSpacing.xs)],
          if (showTitle)
            Text(
              session.title ?? session.appName,
              maxLines: twoLineTitle ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              textAlign: align,
              style: titleStyle,
            ),
          if (showArtist)
            Text(
              session.artist!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: align,
              style: artistStyle,
            ),
          if (showAlbum)
            Text(
              session.album!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: align,
              style: albumStyle,
            ),
        ];
        // The estimate above is conservative; never let a font with unusual
        // metrics turn into an overflow error.
        return ClipRect(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight.isFinite ? box.maxHeight : 0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.session});

  final MediaSession session;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = MediaFormat.statusLabel(session);
    final error = session.status == MediaPlaybackStatus.error;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: error ? scheme.error : scheme.primary,
      letterSpacing: 0.6,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(MediaFormat.sourceIcon(session.sourceKind), size: 16, color: style?.color),
        const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
        Flexible(
          child: Text(
            [session.appName, ?status].join(' · ').toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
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
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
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

/// Previous, Play/Pause and Next as large round targets. A control the app
/// doesn't accept is disabled. Buffering shows a ring around Play/Pause.
class TransportControls extends StatelessWidget {
  const TransportControls({required this.session, this.size = 88, super.key});

  final MediaSession session;

  /// Diameter of the Play/Pause button; the others are ~70% of it.
  final double size;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MediaPlayerCubit>();
    final scheme = Theme.of(context).colorScheme;
    final secondary = (size * 0.7).clamp(AppSpacing.minTouchTarget, double.infinity);
    final waiting =
        session.status == MediaPlaybackStatus.buffering ||
        session.status == MediaPlaybackStatus.connecting;
    final playing = session.isPlaying;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _RoundButton(
          tooltip: 'Previous',
          icon: Icons.skip_previous_rounded,
          size: secondary,
          onPressed: session.can(MediaControl.previous) ? cubit.skipPrevious : null,
        ),
        SizedBox(width: size * 0.28),
        SizedBox.square(
          dimension: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _RoundButton(
                tooltip: playing ? 'Pause' : 'Play',
                icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: size,
                filled: true,
                onPressed: session.canTogglePlayback ? cubit.togglePlayPause : null,
              ),
              if (waiting)
                IgnorePointer(
                  child: CircularProgressIndicator(strokeWidth: 3, color: scheme.onPrimary),
                ),
            ],
          ),
        ),
        SizedBox(width: size * 0.28),
        _RoundButton(
          tooltip: 'Next',
          icon: Icons.skip_next_rounded,
          size: secondary,
          onPressed: session.can(MediaControl.next) ? cubit.skipNext : null,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.size,
    required this.onPressed,
    this.filled = false,
  });

  final String tooltip;
  final IconData icon;
  final double size;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final style = IconButton.styleFrom(
      fixedSize: Size.square(size),
      minimumSize: Size.square(size),
      shape: const CircleBorder(),
    );
    final iconWidget = Icon(icon, size: size * (filled ? 0.56 : 0.5));
    return filled
        ? IconButton.filled(tooltip: tooltip, style: style, onPressed: onPressed, icon: iconWidget)
        : IconButton.filledTonal(
            tooltip: tooltip,
            style: style,
            onPressed: onPressed,
            icon: iconWidget,
          );
  }
}

/// Media volume: mute, −, slider, +, and the level. Hidden where the
/// platform has no controllable media volume.
class VolumeBar extends StatefulWidget {
  const VolumeBar({super.key});

  static const double height = AppSpacing.minTouchTarget;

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
    return SizedBox(
      height: VolumeBar.height,
      child: LayoutBuilder(
        // −/+ only where the slider keeps a usable length.
        builder: (context, box) => Row(
          children: [
            IconButton(
              tooltip: status.muted ? 'Unmute' : 'Mute',
              iconSize: 28,
              style: IconButton.styleFrom(
                minimumSize: const Size.square(AppSpacing.minTouchTarget),
              ),
              icon: Icon(_icon(status)),
              onPressed: cubit.toggleMute,
            ),
            if (box.maxWidth >= 360)
              IconButton(
                tooltip: 'Volume down',
                iconSize: 28,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppSpacing.minTouchTarget),
                ),
                icon: const Icon(Icons.remove_rounded),
                onPressed: status.volume > status.minVolume ? () => cubit.step(-1) : null,
              ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 6,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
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
            if (box.maxWidth >= 360)
              IconButton(
                tooltip: 'Volume up',
                iconSize: 28,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppSpacing.minTouchTarget),
                ),
                icon: const Icon(Icons.add_rounded),
                onPressed: status.volume < status.maxVolume ? () => cubit.step(1) : null,
              ),
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(44),
              child: Text(
                '$shownLevel%',
                textAlign: TextAlign.end,
                maxLines: 1,
                style: text.labelLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _icon(AudioStatus status) {
    if (status.isSilent) return Icons.volume_off_rounded;
    return status.level < 0.5 ? Icons.volume_down_rounded : Icons.volume_up_rounded;
  }
}
