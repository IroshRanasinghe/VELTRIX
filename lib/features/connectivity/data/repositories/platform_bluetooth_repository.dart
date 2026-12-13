import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/shared_latest_stream.dart';
import '../../domain/repositories/bluetooth_repository.dart';
import '../datasources/connectivity_platform_channel.dart';

/// The Android Bluetooth adapter state (`ACTION_STATE_CHANGED`) through
/// `BluetoothStatePlugin`. Unavailable elsewhere.
@LazySingleton(as: BluetoothRepository)
class PlatformBluetoothRepository implements BluetoothRepository {
  PlatformBluetoothRepository(this._channel, PlatformCapabilities capabilities, this._logger)
    : _supported = capabilities.canReadBluetoothState;

  final ConnectivityPlatformChannel _channel;
  final AppLogger _logger;
  final bool _supported;

  late final SharedLatestStream<bool?> _enabled = SharedLatestStream(
    () => _channel.bluetooth().map(ConnectivityPlatformChannel.parseAdapterEnabled),
  );

  @override
  Stream<bool?> adapterEnabled() => _supported ? _enabled.stream() : Stream.value(null);

  @override
  Future<bool> openSettings() async {
    if (!_supported) return false;
    try {
      return await _channel.openSettings('bluetooth');
    } on AppException catch (e) {
      _logger.warning('Could not open Bluetooth settings', e);
      return false;
    }
  }
}
