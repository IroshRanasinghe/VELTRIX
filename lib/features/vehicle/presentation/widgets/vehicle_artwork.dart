import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_semantic_colors.dart';
import '../../domain/entities/vehicle_catalogue.dart';

/// The car on the VELTRIX turntable (floor glow and perspective rings).
///
/// With a model [VehicleImage] it draws that model's picture and multiplies
/// the paint on through its mask, exactly as the garage-v3 mockup does.
/// Without one it falls back to a generic illustration of the body style.
/// Neither is a calibrated paint sample: callers show [paintDisclaimer].
class VehicleArtwork extends StatefulWidget {
  const VehicleArtwork({
    required this.bodyStyle,
    this.image,
    this.paint,
    this.finish = PaintFinish.gloss,
    this.showPlatform = true,
    this.tintPlatform = false,
    this.carScale = 1,
    this.dropShadowOpacity = defaultDropShadowOpacity,
    super.key,
  });

  /// garage-v3's `drop-shadow(0 22px 20px #000d)`: the Garage stage.
  static const double defaultDropShadowOpacity = 0.87;

  final VehicleBodyStyle bodyStyle;

  /// The model's own side image and paint mask (garage-v3). When set, the
  /// car is drawn from it; [bodyStyle] is only the fallback while it loads
  /// or if it can't be read.
  final VehicleImage? image;

  /// Body colour; `null` draws the neutral satin "unset" body (or, with an
  /// [image], the image as it is).
  final Color? paint;
  final PaintFinish finish;
  final bool showPlatform;

  /// Blends the paint into the floor glow, as on the Garage stage.
  final bool tintPlatform;

  /// Car size relative to its natural fit (the Garage stage uses 1.22).
  final double carScale;

  /// Strength of the shadow under the car, 0–1. Flat cards with no stage
  /// (Settings › My vehicle, mockup 20) use a fainter one.
  final double dropShadowOpacity;

  @override
  State<VehicleArtwork> createState() => _VehicleArtworkState();
}

class _VehicleArtworkState extends State<VehicleArtwork> {
  CarImageData? _images;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(VehicleArtwork old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) _load();
  }

  void _load() {
    final image = widget.image;
    _images = image == null ? null : CarImageData.cached(image);
    _failed = false;
    if (image == null || _images != null) return;
    unawaited(
      CarImageData.load(image).then(
        (images) {
          if (mounted && widget.image == image) setState(() => _images = images);
        },
        onError: (Object _) {
          if (mounted && widget.image == image) setState(() => _failed = true);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paint = widget.paint;
    final body = paint ?? (dark ? const Color(0xFFC3CCDA) : const Color(0xFFD5DCE6));
    final images = _failed ? null : _images;
    // While the model's image loads, show only the turntable rather than
    // flashing a different-looking car.
    final loading = widget.image != null && images == null && !_failed;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: VehicleArtworkPainter(
          geometry: VehicleGeometry.of(widget.bodyStyle),
          body: body,
          finish: paint == null ? PaintFinish.metallic : widget.finish,
          accent: scheme.primary,
          platformGlow: widget.tintPlatform && paint != null
              ? Color.lerp(scheme.primary, paint, 0.55)!
              : scheme.primary,
          showPlatform: widget.showPlatform,
          carScale: widget.carScale,
          shadow: dark ? Colors.black : const Color(0xFF3A4557),
          shadowOpacity: widget.dropShadowOpacity,
          tailLight: Theme.of(context).extension<AppSemanticColors>()!.danger,
          images: images,
          imagePaint: paint,
          hideCar: loading,
        ),
      ),
    );
  }
}

/// A model's decoded base image and paint mask, shared between every
/// preview, medallion and thumbnail that shows that model.
@immutable
class CarImageData {
  const CarImageData(this.base, this.mask);

  final ui.Image base;
  final ui.Image mask;

  static final _cache = <VehicleImage, CarImageData>{};
  static final _pending = <VehicleImage, Future<CarImageData>>{};

  static CarImageData? cached(VehicleImage image) => _cache[image];

  static Future<CarImageData> load(VehicleImage image) =>
      _pending[image] ??= Future.wait([_decode(image.base), _decode(image.paintMask)])
          .then((decoded) => _cache[image] = CarImageData(decoded[0], decoded[1]))
          .whenComplete(() {
            // A block body: returning the removed future would make this
            // future wait on itself.
            _pending.remove(image);
          });

  static Future<ui.Image> _decode(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }
}

/// Normalized side-profile geometry of a body style, in a box whose width
/// is [VehicleGeometry.aspect] × its height. x runs rear (0) → front (1),
/// y runs roof (0) → ground (1).
@immutable
class VehicleGeometry {
  const VehicleGeometry({
    required this.body,
    required this.glass,
    required this.pillars,
    required this.rearWheelX,
    required this.frontWheelX,
    required this.wheelRadius,
    required this.sillY,
    required this.headLampY,
    required this.tailLampY,
    this.cladding = false,
    this.beltY,
  });

  /// Closed outline, rear-bottom first, going up and over the roof. The
  /// third value rounds that corner (0 sharp … 1 fully smoothed).
  final List<(double, double, double)> body;

  /// Glasshouse outline (same format), split by [pillars].
  final List<(double, double, double)> glass;

  /// x of each pillar crossing the glasshouse (B-pillar, quarter pillar…).
  final List<double> pillars;
  final double rearWheelX;
  final double frontWheelX;

  /// Wheel radius as a fraction of the box height.
  final double wheelRadius;

  /// Where the sill (bottom of the doors) runs.
  final double sillY;
  final double headLampY;
  final double tailLampY;

  /// Dark wheel-arch and sill cladding, for SUVs.
  final bool cladding;

  /// Shoulder line height; defaults to just below the glass.
  final double? beltY;

  /// Width ÷ height of every geometry's box.
  static const double aspect = 2.6;

  /// Wheels sit on the ground at y = 1 − this.
  static const double groundInset = 0.02;

  static VehicleGeometry of(VehicleBodyStyle style) => switch (style) {
    VehicleBodyStyle.hatchback => hatchback,
    VehicleBodyStyle.tallWagon => tallWagon,
    VehicleBodyStyle.liftback => liftback,
    VehicleBodyStyle.sedan => sedan,
    VehicleBodyStyle.compactSuv => compactSuv,
    VehicleBodyStyle.suv => suv,
  };

  static const hatchback = VehicleGeometry(
    body: [
      (0.035, 0.84, 0.4),
      (0.018, 0.58, 0.6),
      (0.04, 0.42, 0.8),
      (0.10, 0.22, 0.9),
      (0.22, 0.13, 0.8),
      (0.50, 0.115, 0.9),
      (0.60, 0.15, 0.6),
      (0.725, 0.385, 0.9),
      (0.90, 0.44, 0.9),
      (0.975, 0.52, 0.8),
      (0.985, 0.70, 0.6),
      (0.97, 0.84, 0.4),
    ],
    glass: [
      (0.075, 0.415, 0.2),
      (0.12, 0.235, 0.8),
      (0.23, 0.175, 0.6),
      (0.50, 0.16, 0.7),
      (0.585, 0.19, 0.5),
      (0.69, 0.40, 0.2),
    ],
    pillars: [0.17, 0.42],
    rearWheelX: 0.205,
    frontWheelX: 0.79,
    wheelRadius: 0.16,
    sillY: 0.76,
    headLampY: 0.47,
    tailLampY: 0.45,
  );

  static const tallWagon = VehicleGeometry(
    body: [
      (0.045, 0.84, 0.4),
      (0.03, 0.50, 0.6),
      (0.04, 0.15, 0.8),
      (0.10, 0.05, 0.8),
      (0.58, 0.045, 0.8),
      (0.66, 0.09, 0.6),
      (0.79, 0.37, 0.9),
      (0.93, 0.43, 0.9),
      (0.975, 0.53, 0.8),
      (0.975, 0.84, 0.4),
    ],
    glass: [
      (0.06, 0.41, 0.1),
      (0.065, 0.16, 0.6),
      (0.11, 0.095, 0.6),
      (0.57, 0.09, 0.6),
      (0.64, 0.125, 0.5),
      (0.755, 0.40, 0.2),
    ],
    pillars: [0.20, 0.47],
    rearWheelX: 0.19,
    frontWheelX: 0.815,
    wheelRadius: 0.15,
    sillY: 0.77,
    headLampY: 0.48,
    tailLampY: 0.42,
  );

  static const liftback = VehicleGeometry(
    body: [
      (0.03, 0.84, 0.4),
      (0.015, 0.56, 0.6),
      (0.035, 0.40, 0.8),
      (0.11, 0.30, 0.6),
      (0.30, 0.14, 0.9),
      (0.46, 0.105, 0.9),
      (0.56, 0.115, 0.7),
      (0.665, 0.19, 0.6),
      (0.785, 0.395, 0.9),
      (0.93, 0.45, 0.9),
      (0.985, 0.54, 0.8),
      (0.988, 0.70, 0.6),
      (0.97, 0.84, 0.4),
    ],
    glass: [
      (0.13, 0.39, 0.2),
      (0.30, 0.18, 0.7),
      (0.46, 0.145, 0.7),
      (0.555, 0.155, 0.6),
      (0.65, 0.215, 0.5),
      (0.755, 0.405, 0.2),
    ],
    pillars: [0.27, 0.50],
    rearWheelX: 0.20,
    frontWheelX: 0.805,
    wheelRadius: 0.155,
    sillY: 0.765,
    headLampY: 0.485,
    tailLampY: 0.41,
  );

  static const sedan = VehicleGeometry(
    body: [
      (0.025, 0.83, 0.4),
      (0.015, 0.56, 0.6),
      (0.04, 0.45, 0.7),
      (0.19, 0.41, 0.6),
      (0.29, 0.20, 0.9),
      (0.41, 0.14, 0.9),
      (0.58, 0.14, 0.8),
      (0.665, 0.18, 0.6),
      (0.775, 0.39, 0.9),
      (0.93, 0.44, 0.9),
      (0.985, 0.53, 0.8),
      (0.988, 0.70, 0.6),
      (0.97, 0.83, 0.4),
    ],
    glass: [
      (0.295, 0.405, 0.2),
      (0.335, 0.23, 0.7),
      (0.43, 0.175, 0.7),
      (0.575, 0.175, 0.6),
      (0.65, 0.21, 0.5),
      (0.745, 0.405, 0.2),
    ],
    pillars: [0.51],
    rearWheelX: 0.20,
    frontWheelX: 0.80,
    wheelRadius: 0.15,
    sillY: 0.76,
    headLampY: 0.48,
    tailLampY: 0.47,
  );

  static const compactSuv = VehicleGeometry(
    body: [
      (0.03, 0.80, 0.4),
      (0.02, 0.52, 0.6),
      (0.05, 0.35, 0.8),
      (0.12, 0.17, 0.9),
      (0.24, 0.10, 0.8),
      (0.55, 0.09, 0.9),
      (0.64, 0.14, 0.6),
      (0.745, 0.35, 0.9),
      (0.92, 0.40, 0.9),
      (0.982, 0.49, 0.8),
      (0.985, 0.70, 0.6),
      (0.97, 0.80, 0.4),
    ],
    glass: [
      (0.08, 0.375, 0.2),
      (0.13, 0.20, 0.8),
      (0.245, 0.14, 0.6),
      (0.54, 0.13, 0.7),
      (0.62, 0.17, 0.5),
      (0.715, 0.37, 0.2),
    ],
    pillars: [0.20, 0.44],
    rearWheelX: 0.205,
    frontWheelX: 0.79,
    wheelRadius: 0.18,
    sillY: 0.72,
    headLampY: 0.44,
    tailLampY: 0.40,
    cladding: true,
  );

  static const suv = VehicleGeometry(
    body: [
      (0.025, 0.80, 0.4),
      (0.018, 0.45, 0.6),
      (0.045, 0.16, 0.7),
      (0.14, 0.075, 0.8),
      (0.60, 0.065, 0.9),
      (0.685, 0.105, 0.6),
      (0.775, 0.33, 0.9),
      (0.94, 0.38, 0.9),
      (0.985, 0.47, 0.8),
      (0.99, 0.70, 0.6),
      (0.975, 0.80, 0.4),
    ],
    glass: [
      (0.06, 0.365, 0.1),
      (0.07, 0.175, 0.6),
      (0.15, 0.115, 0.6),
      (0.59, 0.105, 0.7),
      (0.665, 0.14, 0.5),
      (0.745, 0.35, 0.2),
    ],
    pillars: [0.19, 0.45],
    rearWheelX: 0.195,
    frontWheelX: 0.80,
    wheelRadius: 0.185,
    sillY: 0.72,
    headLampY: 0.43,
    tailLampY: 0.36,
    cladding: true,
  );
}

class VehicleArtworkPainter extends CustomPainter {
  const VehicleArtworkPainter({
    required this.geometry,
    required this.body,
    required this.finish,
    required this.accent,
    required this.platformGlow,
    required this.shadow,
    required this.tailLight,
    this.shadowOpacity = VehicleArtwork.defaultDropShadowOpacity,
    this.showPlatform = true,
    this.carScale = 1,
    this.images,
    this.imagePaint,
    this.hideCar = false,
  });

  final VehicleGeometry geometry;
  final Color body;
  final PaintFinish finish;
  final Color accent;
  final Color platformGlow;
  final Color shadow;

  /// Alpha of the drop shadow under a model image; the illustration's
  /// contact shadow scales with it.
  final double shadowOpacity;
  final Color tailLight;
  final bool showPlatform;
  final double carScale;

  /// The model's own picture; replaces the illustration when set.
  final CarImageData? images;

  /// Colour multiplied onto [images] through the paint mask.
  final Color? imagePaint;

  /// Draw only the platform (the model's image is still loading).
  final bool hideCar;

  /// Transparent margin under the wheels in the model images.
  static const double _imageGroundInset = 0.035;

  static const _glass = Color(0xFF0B121D);
  static const _tyre = Color(0xFF07090C);
  static const _trim = Color(0xFF12161C);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final images = this.images;
    final aspect = images == null ? VehicleGeometry.aspect : images.base.width / images.base.height;
    final groundInset = images == null ? VehicleGeometry.groundInset : _imageGroundInset;
    // Leave room below the wheels for the platform when it is shown.
    final platformRoom = showPlatform ? 0.16 : 0.02;
    // The model images carry transparent margins, so like the mockup's
    // `.car` box they fill the full width (and may overhang once scaled).
    final fitWidth = math.min(
      size.width * (images == null ? 0.86 : 1),
      size.height / (1 / aspect + platformRoom) * 0.96,
    );
    final carWidth = math.min(fitWidth * carScale, size.width * (images == null ? 0.98 : 1.22));
    final carHeight = carWidth / aspect;
    final floorY = showPlatform
        ? math.min(size.height - carWidth * 0.075, size.height / 2 + carHeight * 0.55)
        : (size.height + carHeight) / 2;
    final box = Rect.fromLTWH(
      (size.width - carWidth) / 2,
      floorY - carHeight * (1 - groundInset),
      carWidth,
      carHeight,
    );
    if (showPlatform) {
      // A model photo (or one still loading) stands on garage-v3's turntable.
      if (images != null || hideCar) {
        _paintPhotoTurntable(canvas, Offset(size.width / 2, floorY), carWidth);
      } else {
        _paintPlatform(canvas, Offset(size.width / 2, floorY), carWidth);
      }
    }
    if (hideCar) return;
    if (images != null) {
      _paintImageCar(canvas, box, images);
      return;
    }
    _paintContactShadow(canvas, box, floorY);
    _paintCar(canvas, box);
  }

  /// garage-v3's car: a drop shadow, the base image, then the paint colour
  /// (after the finish filter) multiplied on through the paint mask.
  void _paintImageCar(Canvas canvas, Rect box, CarImageData images) {
    final src = Rect.fromLTWH(0, 0, images.base.width.toDouble(), images.base.height.toDouble());
    final quality = Paint()..filterQuality = FilterQuality.medium;
    // drop-shadow(0 22px 20px #000d) on a ~240 px tall car.
    final sigma = box.height * 0.042;
    canvas
      ..saveLayer(
        box.inflate(sigma * 3).shift(Offset(0, box.height * 0.09)),
        Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma)
          ..colorFilter = ColorFilter.mode(
            shadow.withValues(alpha: shadowOpacity),
            BlendMode.srcIn,
          ),
      )
      ..drawImageRect(images.base, src, box.shift(Offset(0, box.height * 0.09)), quality)
      ..restore()
      ..drawImageRect(images.base, src, box, quality);
    final colour = imagePaint;
    if (colour == null) return;
    canvas
      ..saveLayer(box, Paint()..blendMode = BlendMode.multiply)
      ..drawImageRect(
        images.mask,
        src,
        box,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(applyFinish(colour, finish), BlendMode.srcIn),
      )
      ..restore();
  }

  // ── Platform ────────────────────────────────────────────────────────────

  /// garage-v3's `.turntable` under a model photo: three hairline Ion rings
  /// (the inner one dashed) centred behind the wheels, on a faint, wide
  /// backdrop glow (`radial-gradient(… #00D1FF1c …)`). Sizes are the
  /// mockup's, relative to the photo's box width.
  void _paintPhotoTurntable(Canvas canvas, Offset floor, double carWidth) {
    final center = floor.translate(0, -carWidth * 0.075);
    final glow = Rect.fromCenter(
      center: center.translate(0, carWidth * 0.04),
      width: carWidth * 1.25,
      height: carWidth * 0.62,
    );
    canvas.drawOval(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [platformGlow.withValues(alpha: 0.11), platformGlow.withValues(alpha: 0)],
          stops: const [0, 0.7],
        ).createShader(glow),
    );
    for (final (width, height, alpha, dashed) in [
      (0.91, 0.2125, 0.12, false),
      (0.71, 0.153, 0.22, false),
      (0.51, 0.098, 0.35, true),
    ]) {
      final ring = Rect.fromCenter(
        center: center,
        width: carWidth * width,
        height: carWidth * height,
      );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = accent.withValues(alpha: alpha);
      if (dashed) {
        const dashes = 72;
        const step = 2 * math.pi / dashes;
        for (var i = 0; i < dashes; i++) {
          canvas.drawArc(ring, i * step, step * 0.5, false, paint);
        }
      } else {
        canvas.drawOval(ring, paint);
      }
    }
  }

  void _paintPlatform(Canvas canvas, Offset center, double carWidth) {
    final glow = Rect.fromCenter(center: center, width: carWidth * 1.55, height: carWidth * 0.28);
    canvas.drawOval(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [platformGlow.withValues(alpha: 0.32), platformGlow.withValues(alpha: 0)],
        ).createShader(glow),
    );
    for (final (scale, alpha, dashed) in [
      (1.32, 0.12, false),
      (1.1, 0.22, false),
      (0.88, 0.35, true),
    ]) {
      final ring = Rect.fromCenter(
        center: center,
        width: carWidth * scale,
        height: carWidth * scale * 0.15,
      );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, carWidth * 0.0035)
        ..color = accent.withValues(alpha: alpha);
      if (dashed) {
        const dashes = 56;
        const step = 2 * math.pi / dashes;
        for (var i = 0; i < dashes; i++) {
          canvas.drawArc(ring, i * step, step * 0.55, false, paint);
        }
      } else {
        canvas.drawOval(ring, paint);
      }
    }
  }

  void _paintContactShadow(Canvas canvas, Rect box, double floorY) {
    final rect = Rect.fromCenter(
      center: Offset(box.center.dx, floorY - box.height * 0.01),
      width: box.width * 0.9,
      height: box.height * 0.13,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = shadow.withValues(
          alpha: 0.6 * shadowOpacity / VehicleArtwork.defaultDropShadowOpacity,
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, box.height * 0.04),
    );
  }

  // ── Car ─────────────────────────────────────────────────────────────────

  void _paintCar(Canvas canvas, Rect box) {
    final g = geometry;
    Offset p(double x, double y) => Offset(box.left + x * box.width, box.top + y * box.height);
    final wheelR = g.wheelRadius * box.height;
    final wheelY = box.top + (1 - VehicleGeometry.groundInset) * box.height - wheelR;
    final wheels = [p(g.rearWheelX, 0).dx, p(g.frontWheelX, 0).dx];
    final archR = wheelR * 1.14;

    var bodyPath = _smoothPath(g.body, p);
    final arches = Path();
    for (final x in wheels) {
      arches.addOval(Rect.fromCircle(center: Offset(x, wheelY), radius: archR));
    }
    bodyPath = Path.combine(PathOperation.difference, bodyPath, arches);

    // Wheel wells (dark inside the arches) behind the tyres.
    for (final x in wheels) {
      canvas.drawCircle(Offset(x, wheelY), archR * 0.98, Paint()..color = _trim);
    }

    // Body paint: a vertical light falloff whose contrast depends on the
    // finish, plus a horizontal sheen.
    final (top, mid, low) = _bodyTones();
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, mid, mid, low],
          stops: const [0.12, 0.42, 0.62, 1],
        ).createShader(box),
    );

    canvas
      ..save()
      ..clipPath(bodyPath);

    _paintReflections(canvas, box, p);
    if (g.cladding) _paintCladding(canvas, box, p, wheels, wheelY, archR);
    _paintGlass(canvas, p);
    _paintPanelLines(canvas, box, p);
    _paintLamps(canvas, box, p);
    _paintAccentLine(canvas, box, p);

    canvas.restore();

    // Crisp outline so light paints separate from light backgrounds.
    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, box.height * 0.006)
        ..color = Color.lerp(body, Colors.black, 0.55)!.withValues(alpha: 0.55),
    );

    _paintMirror(canvas, box, p);
    for (final x in wheels) {
      _paintWheel(canvas, Offset(x, wheelY), wheelR);
    }
  }

  (Color, Color, Color) _bodyTones() {
    final luminance = body.computeLuminance();
    // Dark paints need more lift to show form; light ones more shade.
    final lift = switch (finish) {
      PaintFinish.matte => 0.10,
      PaintFinish.gloss => 0.24,
      PaintFinish.metallic => 0.34,
    };
    final shade = switch (finish) {
      PaintFinish.matte => 0.22,
      _ => luminance > 0.6 ? 0.30 : 0.45,
    };
    final top = Color.lerp(body, Colors.white, lift * (luminance < 0.1 ? 0.8 : 1))!;
    final low = Color.lerp(body, Colors.black, shade)!;
    return (top, body, low);
  }

  void _paintReflections(Canvas canvas, Rect box, Offset Function(double, double) p) {
    if (finish == PaintFinish.matte) return;
    final strength = switch (finish) {
      PaintFinish.metallic => 0.42,
      _ => 0.28,
    };
    final belt = geometry.beltY ?? _glassBottom() + 0.035;
    // Shoulder highlight just under the windows.
    canvas.drawPath(
      Path()
        ..moveTo(p(0.03, belt + 0.02).dx, p(0, belt + 0.02).dy)
        ..quadraticBezierTo(
          p(0.5, belt - 0.02).dx,
          p(0, belt - 0.02).dy,
          p(0.97, belt + 0.03).dx,
          p(0, belt + 0.03).dy,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = box.height * 0.028
        ..color = Colors.white.withValues(alpha: strength)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, box.height * 0.012),
    );
    // Lower body reflection band (the floor bouncing back).
    final band = Rect.fromLTRB(box.left, p(0, 0.56).dy, box.right, p(0, 0.66).dy);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: strength * 0.35),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(band),
    );
    if (finish == PaintFinish.metallic) {
      // Broad diagonal sheen across the doors.
      final sheen = Rect.fromLTRB(p(0.3, 0).dx, box.top, p(0.62, 0).dx, box.bottom);
      canvas.drawRect(
        sheen,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: strength * 0.22),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(sheen),
      );
    }
  }

  double _glassBottom() => geometry.glass.map((point) => point.$2).reduce(math.max);

  void _paintCladding(
    Canvas canvas,
    Rect box,
    Offset Function(double, double) p,
    List<double> wheels,
    double wheelY,
    double archR,
  ) {
    final paint = Paint()..color = _trim.withValues(alpha: 0.92);
    for (final x in wheels) {
      canvas.drawCircle(Offset(x, wheelY), archR * 1.13, paint);
    }
    canvas.drawRect(
      Rect.fromLTRB(box.left, p(0, geometry.sillY + 0.03).dy, box.right, box.bottom),
      paint,
    );
  }

  void _paintGlass(Canvas canvas, Offset Function(double, double) p) {
    final glassPath = _smoothPath(geometry.glass, p);
    final bounds = glassPath.getBounds();
    canvas
      ..drawPath(
        glassPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(_glass, accent, 0.10)!,
              _glass,
              Color.lerp(_glass, Colors.white, 0.06)!,
            ],
            stops: const [0, 0.6, 1],
          ).createShader(bounds),
      )
      ..save()
      ..clipPath(glassPath);
    // Sky reflection streak.
    canvas.drawPath(
      Path()
        ..moveTo(bounds.left + bounds.width * 0.25, bounds.bottom)
        ..lineTo(bounds.left + bounds.width * 0.42, bounds.top)
        ..lineTo(bounds.left + bounds.width * 0.52, bounds.top)
        ..lineTo(bounds.left + bounds.width * 0.35, bounds.bottom)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
    // Pillars in body colour, darkened like blacked-out trim.
    final pillarPaint = Paint()..color = Color.lerp(body, _trim, 0.75)!;
    for (final x in geometry.pillars) {
      final cx = p(x, 0).dx;
      final w = bounds.height * 0.11;
      canvas.drawRect(
        Rect.fromLTRB(cx - w / 2, bounds.top, cx + w / 2, bounds.bottom),
        pillarPaint,
      );
    }
    canvas.restore();
    canvas.drawPath(
      glassPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, bounds.height * 0.02)
        ..color = _trim,
    );
  }

  void _paintPanelLines(Canvas canvas, Rect box, Offset Function(double, double) p) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, box.height * 0.005)
      ..color = Color.lerp(body, Colors.black, 0.5)!.withValues(alpha: 0.55);
    final top = _glassBottom();
    final sill = geometry.sillY;
    // Door shut lines at the pillars, plus the front door's leading edge.
    final doors = [...geometry.pillars.where((x) => x > 0.3), _frontDoorX()];
    for (final x in doors) {
      canvas.drawLine(p(x, top - 0.005), p(x - 0.01, sill), line);
    }
    canvas.drawLine(p(geometry.rearWheelX + 0.1, sill), p(geometry.frontWheelX - 0.1, sill), line);
    // Door handles.
    final handle = Paint()..color = Color.lerp(body, Colors.black, 0.35)!;
    for (final x in doors.take(doors.length - 1)) {
      final c = p(x - 0.05, top + 0.075);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: box.width * 0.032, height: box.height * 0.018),
          Radius.circular(box.height * 0.01),
        ),
        handle,
      );
    }
  }

  /// Front door's front edge: just behind the windscreen base.
  double _frontDoorX() => geometry.glass.last.$1 - 0.005;

  void _paintLamps(Canvas canvas, Rect box, Offset Function(double, double) p) {
    final head = Rect.fromCenter(
      center: p(0.955, geometry.headLampY),
      width: box.width * 0.085,
      height: box.height * 0.05,
    );
    final tail = Rect.fromCenter(
      center: p(0.035, geometry.tailLampY),
      width: box.width * 0.05,
      height: box.height * 0.075,
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          head.inflate(box.height * 0.025),
          Radius.circular(box.height * 0.04),
        ),
        Paint()
          ..color = accent.withValues(alpha: 0.32)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, box.height * 0.03),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(head, Radius.circular(box.height * 0.02)),
        Paint()..color = Color.lerp(accent, Colors.white, 0.6)!,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(tail, Radius.circular(box.height * 0.02)),
        Paint()..color = tailLight,
      )
      // Lower intake and rear diffuser in dark trim.
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(p(0.93, 0.62).dx, p(0, 0.62).dy, p(0.99, 0.68).dx, p(0, 0.68).dy),
          Radius.circular(box.height * 0.015),
        ),
        Paint()..color = _trim.withValues(alpha: 0.85),
      )
      ..drawRect(
        Rect.fromLTRB(box.left, p(0, 0.74).dy, p(0.06, 0).dx, p(0, 0.79).dy),
        Paint()..color = _trim.withValues(alpha: 0.75),
      );
  }

  /// VELTRIX signature: a fine accent light line along the flank.
  void _paintAccentLine(Canvas canvas, Rect box, Offset Function(double, double) p) {
    final y = (geometry.sillY + _glassBottom()) / 2 + 0.06;
    final line = Path()
      ..moveTo(p(0.07, y).dx, p(0, y).dy)
      ..quadraticBezierTo(
        p(0.5, y - 0.025).dx,
        p(0, y - 0.025).dy,
        p(0.93, y + 0.01).dx,
        p(0, y + 0.01).dy,
      );
    canvas
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = box.height * 0.026
          ..color = accent.withValues(alpha: 0.18)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, box.height * 0.018),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, box.height * 0.007)
          ..color = accent.withValues(alpha: 0.7),
      );
  }

  void _paintMirror(Canvas canvas, Rect box, Offset Function(double, double) p) {
    final base = geometry.glass.last;
    final anchor = p(base.$1 - 0.02, base.$2 - 0.02);
    final mirror = Path()
      ..moveTo(anchor.dx, anchor.dy)
      ..lineTo(anchor.dx - box.width * 0.012, anchor.dy - box.height * 0.055)
      ..lineTo(anchor.dx + box.width * 0.02, anchor.dy - box.height * 0.06)
      ..lineTo(anchor.dx + box.width * 0.028, anchor.dy - box.height * 0.01)
      ..close();
    canvas.drawPath(mirror, Paint()..color = Color.lerp(body, Colors.black, 0.18)!);
  }

  void _paintWheel(Canvas canvas, Offset center, double r) {
    canvas
      ..drawCircle(center, r, Paint()..color = _tyre)
      // Sidewall highlight.
      ..drawCircle(
        center,
        r * 0.94,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.04
          ..color = Colors.white.withValues(alpha: 0.06),
      );
    final rimR = r * 0.66;
    final rimRect = Rect.fromCircle(center: center, radius: rimR);
    canvas
      ..drawCircle(
        center,
        rimR,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFB9C1CC), Color(0xFF5B6573)],
            stops: [0.3, 1],
          ).createShader(rimRect),
      )
      ..drawCircle(center, rimR * 0.86, Paint()..color = const Color(0xFF1B2028));
    // Five twin spokes.
    final spoke = Paint()..color = const Color(0xFFAEB7C3);
    for (var i = 0; i < 5; i++) {
      final angle = i * 2 * math.pi / 5 - math.pi / 2;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final normal = Offset(-dir.dy, dir.dx);
      for (final side in [-1.0, 1.0]) {
        final offset = normal * (rimR * 0.09 * side);
        canvas.drawPath(
          Path()
            ..moveTo(
              (center + dir * rimR * 0.2 + offset * 0.5).dx,
              (center + dir * rimR * 0.2 + offset * 0.5).dy,
            )
            ..lineTo(
              (center + dir * rimR * 0.86 + offset * 1.6).dx,
              (center + dir * rimR * 0.86 + offset * 1.6).dy,
            )
            ..lineTo(
              (center + dir * rimR * 0.86 + offset * 0.6).dx,
              (center + dir * rimR * 0.86 + offset * 0.6).dy,
            )
            ..lineTo((center + dir * rimR * 0.2).dx, (center + dir * rimR * 0.2).dy)
            ..close(),
          spoke,
        );
      }
    }
    canvas
      ..drawCircle(center, rimR * 0.22, Paint()..color = const Color(0xFF8D97A4))
      ..drawCircle(center, rimR * 0.1, Paint()..color = accent.withValues(alpha: 0.9));
  }

  /// A closed path through [points], each corner rounded by its own factor.
  static Path _smoothPath(
    List<(double, double, double)> points,
    Offset Function(double, double) p,
  ) {
    final path = Path();
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final (x, y, round) = points[i];
      final current = p(x, y);
      final prev = p(points[(i - 1 + n) % n].$1, points[(i - 1 + n) % n].$2);
      final next = p(points[(i + 1) % n].$1, points[(i + 1) % n].$2);
      final t = (round.clamp(0.0, 1.0)) * 0.5;
      final entry = Offset.lerp(current, prev, t)!;
      final exit = Offset.lerp(current, next, t)!;
      if (i == 0) {
        path.moveTo(entry.dx, entry.dy);
      } else {
        path.lineTo(entry.dx, entry.dy);
      }
      path.quadraticBezierTo(current.dx, current.dy, exit.dx, exit.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(VehicleArtworkPainter old) =>
      old.geometry != geometry ||
      old.body != body ||
      old.finish != finish ||
      old.accent != accent ||
      old.platformGlow != platformGlow ||
      old.shadow != shadow ||
      old.shadowOpacity != shadowOpacity ||
      old.tailLight != tailLight ||
      old.showPlatform != showPlatform ||
      old.carScale != carScale ||
      old.images != images ||
      old.imagePaint != imagePaint ||
      old.hideCar != hideCar;
}

/// The bare turntable with no car, for the empty Garage.
class EmptyStagePainter extends CustomPainter {
  const EmptyStagePainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final width = math.min(size.width * 0.8, size.height * 2.4);
    final center = Offset(size.width / 2, size.height * 0.62);
    final glow = Rect.fromCenter(center: center, width: width * 1.2, height: width * 0.24);
    canvas.drawOval(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withValues(alpha: 0.22), accent.withValues(alpha: 0)],
        ).createShader(glow),
    );
    for (final (scale, alpha) in [(1.0, 0.12), (0.78, 0.24), (0.56, 0.42)]) {
      canvas.drawOval(
        Rect.fromCenter(center: center, width: width * scale, height: width * scale * 0.16),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, width * 0.004)
          ..color = accent.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(EmptyStagePainter old) => old.accent != accent;
}

/// The mockup's CSS finish filters applied to a flat paint colour:
/// gloss as is; metallic `contrast(1.12) saturate(1.1) brightness(1.04)`;
/// matte `contrast(.86) saturate(.85)`.
Color applyFinish(Color colour, PaintFinish finish) {
  final (contrast, saturate, brightness) = switch (finish) {
    PaintFinish.gloss => (1.0, 1.0, 1.0),
    PaintFinish.metallic => (1.12, 1.1, 1.04),
    PaintFinish.matte => (0.86, 0.85, 1.0),
  };
  if (finish == PaintFinish.gloss) return colour;
  double c(double v) => (v - 0.5) * contrast + 0.5;
  var r = c(colour.r);
  var g = c(colour.g);
  var b = c(colour.b);
  // CSS saturate() matrix.
  final s = saturate;
  final sr = (0.213 + 0.787 * s) * r + (0.715 - 0.715 * s) * g + (0.072 - 0.072 * s) * b;
  final sg = (0.213 - 0.213 * s) * r + (0.715 + 0.285 * s) * g + (0.072 - 0.072 * s) * b;
  final sb = (0.213 - 0.213 * s) * r + (0.715 - 0.715 * s) * g + (0.072 + 0.928 * s) * b;
  r = (sr * brightness).clamp(0, 1);
  g = (sg * brightness).clamp(0, 1);
  b = (sb * brightness).clamp(0, 1);
  return Color.from(alpha: colour.a, red: r, green: g, blue: b);
}
