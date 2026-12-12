import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/storage/key_value_store.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/recent_track.dart';
import '../../domain/repositories/recent_tracks_repository.dart';

/// Listening history in local preferences (never leaves the device).
@LazySingleton(as: RecentTracksRepository)
class LocalRecentTracksRepository implements RecentTracksRepository {
  LocalRecentTracksRepository(this._store, this._logger);

  final KeyValueStore _store;
  final AppLogger _logger;
  final StreamController<List<RecentTrack>> _changes = StreamController.broadcast();
  List<RecentTrack>? _tracks;

  static const maxTracks = 30;

  List<RecentTrack> get _current => _tracks ??= _read();

  @override
  Stream<List<RecentTrack>> watch() {
    late final StreamController<List<RecentTrack>> controller;
    StreamSubscription<List<RecentTrack>>? changes;
    controller = StreamController(
      onListen: () {
        controller.add(_current);
        changes = _changes.stream.listen(controller.add);
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<Result<void>> record(RecentTrack track) => _write(
    [
      track,
      for (final existing in _current)
        if (existing.trackKey != track.trackKey) existing,
    ].take(maxTracks).toList(),
  );

  @override
  Future<Result<void>> clear() => _write(const []);

  /// Applies [tracks] for this session at once, then persists them. A failed
  /// save keeps the change in memory and reports it.
  Future<Result<void>> _write(List<RecentTrack> tracks) async {
    _tracks = List.unmodifiable(tracks);
    _changes.add(_tracks!);
    try {
      await _store.writeJson(StorageKeys.recentTracks, {
        'tracks': [for (final track in tracks) track.toJson()],
      });
      return const Success(null);
    } on Object catch (e, s) {
      _logger.warning('Could not save listening history', e, s);
      return const Failed(StorageFailure('Could not save listening history'));
    }
  }

  List<RecentTrack> _read() {
    try {
      final raw = _store.readJson(StorageKeys.recentTracks)?['tracks'];
      if (raw is! List<Object?>) return const [];
      return List.unmodifiable([
        for (final entry in raw)
          if (entry is Map<String, Object?>) ?_parse(entry),
      ]);
    } on Object catch (e, s) {
      // Unreadable history must never break the media screen.
      _logger.warning('Discarding unreadable listening history', e, s);
      return const [];
    }
  }

  RecentTrack? _parse(Map<String, Object?> json) {
    try {
      return RecentTrack.fromJson(json);
    } on FormatException {
      return null;
    }
  }
}
