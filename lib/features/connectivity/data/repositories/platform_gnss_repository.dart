import 'dart:async';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/shared_latest_stream.dart';
import '../../domain/entities/satellite_signal.dart';
import '../../domain/repositories/gnss_repository.dart';
import '../datasources/connectivity_platform_channel.dart';

/// Android `GnssStatus` through `GnssStatusPlugin`. Other platforms don't
/// share satellite signals with apps.
@LazySingleton(as: GnssRepository)
class PlatformGnssRepository implements GnssRepository {
  PlatformGnssRepository(this._channel, PlatformCapabilities capabilities)
    : isSupported = capabilities.canReadGnssStatus;

  final ConnectivityPlatformChannel _channel;

  @override
  final bool isSupported;

  /// One native callback for the Status screen and the GPS page.
  late final SharedLatestStream<List<SatelliteSignal>> _satellites = SharedLatestStream(
    () => _channel
        .gnss()
        .map(ConnectivityPlatformChannel.parseSatellites)
        .transform(_permissionErrors),
  );

  /// The plugin's `permission` error becomes the domain's
  /// [GnssPermissionMissing]; no platform type leaves the data layer.
  static final _permissionErrors =
      StreamTransformer<List<SatelliteSignal>, List<SatelliteSignal>>.fromHandlers(
        handleError: (error, stackTrace, sink) => sink.addError(
          error is PlatformException && error.code == 'permission'
              ? const GnssPermissionMissing()
              : error,
          stackTrace,
        ),
      );

  @override
  Stream<List<SatelliteSignal>> watch() =>
      isSupported ? _satellites.stream() : const Stream.empty();
}
