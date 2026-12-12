import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/media_session.dart';
import '../../domain/media_catalog.dart';
import '../bloc/media_player_cubit.dart';
import '../formatting/media_format.dart';

/// A VELTRIX panel: s2→s1 gradient at 160°, a hairline border and 18dp
/// corners. The [hero] panel (the player) cuts its top-right corner at 28dp
/// and carries a soft accent glow, as in the design spec.
class MediaSurface extends StatelessWidget {
  const MediaSurface({required this.child, this.hero = false, this.padding, super.key});

  final Widget child;
  final bool hero;
  final EdgeInsetsGeometry? padding;

  static const double radius = 18;
  static const double chamfer = 28;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = ChamferedBorder(
      radius: radius,
      chamfer: hero ? chamfer : 0,
      side: BorderSide(color: scheme.outlineVariant),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          // CSS `linear-gradient(160deg, s2, s1)`.
          begin: const Alignment(-0.34, -0.94),
          end: const Alignment(0.34, 0.94),
          colors: [scheme.surfaceContainer, scheme.surfaceContainerLow],
        ),
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (hero) const Positioned.fill(child: _AccentGlow()),
            Padding(padding: padding ?? const EdgeInsets.all(AppSpacing.lg), child: child),
          ],
        ),
      ),
    );
  }
}

/// The spec's radial accent glow: the accent at ~13% fading to nothing.
class _AccentGlow extends StatelessWidget {
  const _AccentGlow();

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.1,
            colors: [accent.withValues(alpha: 0.13), accent.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// Rounded rectangle whose top-right corner is cut diagonally by [chamfer]
/// (no cut when it is 0).
class ChamferedBorder extends OutlinedBorder {
  const ChamferedBorder({this.radius = 18, this.chamfer = 28, super.side});

  final double radius;
  final double chamfer;

  Path _path(Rect rect) {
    final r = math.min(radius, rect.shortestSide / 2);
    final c = math.min(chamfer, rect.shortestSide / 2);
    final path = Path()..moveTo(rect.left + r, rect.top);
    if (c > 0) {
      path
        ..lineTo(rect.right - c, rect.top)
        ..lineTo(rect.right, rect.top + c);
    } else {
      path
        ..lineTo(rect.right - r, rect.top)
        ..arcToPoint(Offset(rect.right, rect.top + r), radius: Radius.circular(r));
    }
    return path
      ..lineTo(rect.right, rect.bottom - r)
      ..arcToPoint(Offset(rect.right - r, rect.bottom), radius: Radius.circular(r))
      ..lineTo(rect.left + r, rect.bottom)
      ..arcToPoint(Offset(rect.left, rect.bottom - r), radius: Radius.circular(r))
      ..lineTo(rect.left, rect.top + r)
      ..arcToPoint(Offset(rect.left + r, rect.top), radius: Radius.circular(r))
      ..close();
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(_path(rect.deflate(side.strokeInset / 2)), side.toPaint());
  }

  @override
  ChamferedBorder copyWith({BorderSide? side}) =>
      ChamferedBorder(radius: radius, chamfer: chamfer, side: side ?? this.side);

  @override
  ShapeBorder scale(double t) =>
      ChamferedBorder(radius: radius * t, chamfer: chamfer * t, side: side.scale(t));

  @override
  bool operator ==(Object other) =>
      other is ChamferedBorder &&
      other.radius == radius &&
      other.chamfer == chamfer &&
      other.side == side;

  @override
  int get hashCode => Object.hash(radius, chamfer, side);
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
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppDurations.medium,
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
          // Opaque, so the hero artwork's drop shadow doesn't show through.
          colors: [
            Color.alphaBlend(
              scheme.primary.withValues(alpha: 0.55),
              scheme.surfaceContainerHighest,
            ),
            Color.alphaBlend(
              scheme.primary.withValues(alpha: 0.12),
              scheme.surfaceContainerHighest,
            ),
          ],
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
