import 'dart:async';

/// Shares one upstream subscription between every listener and replays the
/// latest value to each new listener.
///
/// Platform event channels accept a single native listener per channel, so
/// two screens subscribing directly would steal each other's stream. This
/// connects on the first listener and disconnects after the last one.
class SharedLatestStream<T> {
  SharedLatestStream(this._connect);

  final Stream<T> Function() _connect;
  final Set<StreamController<T>> _listeners = {};
  // Cancelled in the last listener's onCancel (via a local, so a listener
  // arriving during the cancel starts a fresh connection).
  // ignore: cancel_subscriptions
  StreamSubscription<T>? _upstream;
  T? _latest;
  bool _hasLatest = false;

  /// The most recent value while connected.
  T? get latest => _latest;
  bool get isConnected => _upstream != null;

  Stream<T> stream() {
    late final StreamController<T> controller;
    controller = StreamController<T>(
      onListen: () {
        _listeners.add(controller);
        if (_hasLatest) controller.add(_latest as T);
        _upstream ??= _connect().listen(_onData, onError: _onError, onDone: _onDone);
      },
      onCancel: () async {
        // Already removed when the upstream completed (see [_onDone]).
        if (!_listeners.remove(controller)) return;
        if (_listeners.isNotEmpty) return;
        final upstream = _upstream;
        _upstream = null;
        _latest = null;
        _hasLatest = false;
        await upstream?.cancel();
      },
    );
    return controller.stream;
  }

  void _onData(T value) {
    _latest = value;
    _hasLatest = true;
    for (final listener in _listeners.toList()) {
      listener.add(value);
    }
  }

  /// The upstream completed: end every listener's stream, and connect
  /// afresh for the next listener.
  void _onDone() {
    final listeners = _listeners.toList();
    _listeners.clear();
    _upstream = null;
    _latest = null;
    _hasLatest = false;
    for (final listener in listeners) {
      unawaited(listener.close());
    }
  }

  void _onError(Object error, StackTrace stackTrace) {
    for (final listener in _listeners.toList()) {
      listener.addError(error, stackTrace);
    }
  }
}
