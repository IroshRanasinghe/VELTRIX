import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/media_session.dart';
import '../../domain/media_catalog.dart';
import '../bloc/media_player_cubit.dart';
import '../formatting/media_format.dart';

/// Rounded, layered surface the Media Center's panels sit on.
class MediaSurface extends StatelessWidget {
  const MediaSurface({required this.child, this.backdrop, this.padding, super.key});

  final Widget child;

  /// Painted under [child], clipped to the surface (e.g. blurred artwork).
  final Widget? backdrop;
  final EdgeInsetsGeometry? padding;

  static const BorderRadius radius = AppRadius.xlAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [scheme.surfaceContainerHigh, scheme.surfaceContainer],
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (backdrop != null) Positioned.fill(child: backdrop!),
            Padding(padding: padding ?? const EdgeInsets.all(AppSpacing.lg), child: child),
          ],
        ),
      ),
    );
  }
}

/// Rebuilds [builder] as the playback position advances, waking once per
/// displayed second instead of polling. The position is extrapolated from
/// the last platform report, so nothing is sent over the channel per tick.
class PlaybackTicker extends StatefulWidget {
  const PlaybackTicker({required this.session, required this.builder, super.key});

  final MediaSession session;
  final Widget Function(BuildContext context, Duration? position) builder;

  @override
  State<PlaybackTicker> createState() => _PlaybackTickerState();
}

class _PlaybackTickerState extends State<PlaybackTicker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(PlaybackTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    final session = widget.session;
    final position = session.position;
    if (position == null || !position.advancing || position.speed <= 0) return;
    final now = session.positionAt(DateTime.now())!;
    final duration = session.duration;
    if (duration != null && now >= duration) return;
    final untilNextSecond = 1000 - now.inMilliseconds % 1000;
    _timer = Timer(Duration(milliseconds: (untilNextSecond / position.speed).ceil() + 5), () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.session.positionAt(DateTime.now()));
}

/// Album artwork of [session], loaded from the platform once per image.
/// Falls back to a tinted tile with the source's icon.
class MediaArtwork extends StatefulWidget {
  const MediaArtwork({
    required this.session,
    this.borderRadius = AppRadius.lgAll,
    this.square = true,
    this.showPlaceholder = true,
    super.key,
  });

  final MediaSession? session;
  final BorderRadius borderRadius;

  /// Keep a 1:1 box; otherwise fill the parent (backdrops).
  final bool square;

  /// Draw the fallback tile when there is no image; otherwise draw nothing.
  final bool showPlaceholder;

  @override
  State<MediaArtwork> createState() => _MediaArtworkState();
}

class _MediaArtworkState extends State<MediaArtwork> {
  String? _loadedId;
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MediaArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session?.artworkId != widget.session?.artworkId) _load();
  }

  void _load() {
    final id = widget.session?.artworkId;
    if (id == _loadedId) return;
    _loadedId = id;
    if (id == null) {
      _bytes = null;
      return;
    }
    var synchronous = true;
    context.read<MediaPlayerCubit>().artwork(id).then((bytes) {
      if (!mounted || _loadedId != id) return;
      if (synchronous) {
        _bytes = bytes;
      } else {
        setState(() => _bytes = bytes);
      }
    });
    synchronous = false;
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final bytes = _bytes;
    final url = session?.artworkUrl;
    final Widget image;
    final Object key;
    if (bytes != null) {
      key = _loadedId!;
      image = Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
    } else if (url != null) {
      key = url;
      image = Image.network(
        url,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, _, _) => _placeholder(context, session),
      );
    } else {
      key = 'placeholder-${session?.sourceKind}';
      image = _placeholder(context, session);
    }
    final content = ClipRRect(
      borderRadius: widget.borderRadius,
      child: AnimatedSwitcher(
        duration: AppDurations.medium,
        child: SizedBox.expand(key: ValueKey(key), child: image),
      ),
    );
    return widget.square ? AspectRatio(aspectRatio: 1, child: content) : content;
  }

  Widget _placeholder(BuildContext context, MediaSession? session) {
    if (!widget.showPlaceholder) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary.withValues(alpha: 0.55), scheme.primary.withValues(alpha: 0.12)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) => Icon(
          MediaFormat.sourceIcon(session?.sourceKind ?? MediaSourceKind.app),
          size: box.biggest.shortestSide * 0.42,
          color: scheme.onPrimary.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

/// The current artwork, heavily blurred and dimmed, behind the player.
class ArtworkBackdrop extends StatelessWidget {
  const ArtworkBackdrop({required this.session, super.key});

  final MediaSession? session;

  @override
  Widget build(BuildContext context) {
    if (session == null || !session!.hasArtwork) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: Opacity(
        opacity: dark ? 0.32 : 0.22,
        child: ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 48, sigmaY: 48, tileMode: TileMode.decal),
          child: MediaArtwork(
            session: session,
            square: false,
            showPlaceholder: false,
            borderRadius: BorderRadius.zero,
          ),
        ),
      ),
    );
  }
}

/// App icon bytes from the platform, or a Material icon.
class AppIconImage extends StatelessWidget {
  const AppIconImage({required this.icon, required this.fallback, this.size = 40, super.key});

  final Uint8List? icon;
  final IconData fallback;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = icon;
    return SizedBox.square(
      dimension: size,
      child: bytes == null
          ? Icon(fallback, size: size * 0.8, color: Theme.of(context).colorScheme.primary)
          : Image.memory(
              bytes,
              gaplessPlayback: true,
              errorBuilder: (context, _, _) => Icon(fallback, size: size * 0.8),
            ),
    );
  }
}
