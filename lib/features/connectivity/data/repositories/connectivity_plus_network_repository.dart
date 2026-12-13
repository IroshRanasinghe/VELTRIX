import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/repositories/network_repository.dart';
import '../datasources/connectivity_platform_channel.dart';

/// The network link from `connectivity_plus` (every platform). Opening the
/// Wi-Fi settings needs Android.
@LazySingleton(as: NetworkRepository)
class ConnectivityPlusNetworkRepository implements NetworkRepository {
  ConnectivityPlusNetworkRepository(
    this._connectivity,
    this._channel,
    PlatformCapabilities capabilities,
    this._logger,
  ) : _canOpenSettings = capabilities.canOpenConnectivitySettings;

  final Connectivity _connectivity;
  final ConnectivityPlatformChannel _channel;
  final AppLogger _logger;
  final bool _canOpenSettings;

  @override
  Stream<NetworkKind> watch() async* {
    try {
      yield kindOf(await _connectivity.checkConnectivity());
    } on Object catch (e, s) {
      _logger.warning('Network check failed', e, s);
    }
    yield* _connectivity.onConnectivityChanged.map(kindOf);
  }

  @override
  Future<bool> openSettings() async {
    if (!_canOpenSettings) return false;
    try {
      return await _channel.openSettings('wifi');
    } on AppException catch (e) {
      _logger.warning('Could not open Wi-Fi settings', e);
      return false;
    }
  }

  /// Wi-Fi or Ethernet count as [NetworkKind.wifi]; any other link (mobile
  /// data, Bluetooth tethering, VPN, "other") as [NetworkKind.mobile];
  /// nothing at all is [NetworkKind.none].
  @visibleForTesting
  static NetworkKind kindOf(List<ConnectivityResult> results) {
    final links = results.where((r) => r != ConnectivityResult.none).toSet();
    if (links.isEmpty) return NetworkKind.none;
    if (links.contains(ConnectivityResult.wifi) || links.contains(ConnectivityResult.ethernet)) {
      return NetworkKind.wifi;
    }
    return NetworkKind.mobile;
  }
}
