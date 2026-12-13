import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Tiles that always fail to load, so no test touches the network.
class ThrowingTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(Uint8List(0));
}

/// Tiles that load at once with a fixed [image].
class LoadedTileProvider extends TileProvider {
  LoadedTileProvider(this.image);

  final ui.Image image;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => _Loaded(image);
}

class _Loaded extends ImageProvider<_Loaded> {
  const _Loaded(this.image);

  final ui.Image image;

  @override
  Future<_Loaded> obtainKey(ImageConfiguration configuration) => Future.value(this);

  @override
  ImageStreamCompleter loadImage(_Loaded key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(Future.value(ImageInfo(image: image.clone())));
}

/// Tiles that load with [image] while [online], and fail while not.
class SwitchableTileProvider extends TileProvider {
  SwitchableTileProvider(this.image, {this.online = true});

  final ui.Image image;
  bool online;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      online ? _Loaded(image) : MemoryImage(Uint8List(0));
}

/// Tiles that stay on their way: the map shows its "Loading map…" cover,
/// with the chip and attribution, and never touches the network. TestApp's
/// default.
class PendingTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => const _Pending();
}

class _Pending extends ImageProvider<_Pending> {
  const _Pending();

  @override
  Future<_Pending> obtainKey(ImageConfiguration configuration) => Future.value(this);

  @override
  ImageStreamCompleter loadImage(_Pending key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(Completer<ImageInfo>().future);
}
