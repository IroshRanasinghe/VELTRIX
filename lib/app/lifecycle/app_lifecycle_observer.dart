import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../../core/utils/app_logger.dart';

/// Exposes the application lifecycle to features (e.g. pause media when
/// backgrounded, stop sensors when hidden) without each one registering its
/// own observer.
@lazySingleton
class AppLifecycleObserver {
  AppLifecycleObserver(this._logger);

  final AppLogger _logger;
  final ValueNotifier<AppLifecycleState> _state = ValueNotifier(AppLifecycleState.resumed);
  AppLifecycleListener? _listener;

  ValueListenable<AppLifecycleState> get state => _state;

  void start() {
    _listener ??= AppLifecycleListener(onStateChange: _onStateChange);
  }

  void _onStateChange(AppLifecycleState state) {
    _logger.debug('Lifecycle → ${state.name}');
    _state.value = state;
  }

  @disposeMethod
  void dispose() {
    _listener?.dispose();
    _listener = null;
    _state.dispose();
  }
}
