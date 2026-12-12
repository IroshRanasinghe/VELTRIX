import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/media_app.dart';
import '../../domain/entities/recent_track.dart';
import '../../domain/repositories/media_apps_repository.dart';
import '../../domain/repositories/media_session_repository.dart';
import '../../domain/repositories/recent_tracks_repository.dart';

final class MediaLibraryState extends Equatable {
  const MediaLibraryState({
    required this.supported,
    this.apps = MediaAppInventory.empty,
    this.appsLoaded = false,
    this.recents = const [],
  });

  /// The platform can list and open media apps.
  final bool supported;
  final MediaAppInventory apps;
  final bool appsLoaded;
  final List<RecentTrack> recents;

  MediaLibraryState copyWith({
    MediaAppInventory? apps,
    bool? appsLoaded,
    List<RecentTrack>? recents,
  }) => MediaLibraryState(
    supported: supported,
    apps: apps ?? this.apps,
    appsLoaded: appsLoaded ?? this.appsLoaded,
    recents: recents ?? this.recents,
  );

  @override
  List<Object?> get props => [supported, apps, appsLoaded, recents];
}

/// Media sources (installed apps, shortcuts) and listening history.
@injectable
class MediaLibraryCubit extends Cubit<MediaLibraryState> {
  MediaLibraryCubit(this._apps, this._sessions, this._history)
    : super(MediaLibraryState(supported: _apps.isSupported));

  final MediaAppsRepository _apps;
  final MediaSessionRepository _sessions;
  final RecentTracksRepository _history;
  StreamSubscription<List<RecentTrack>>? _recents;

  void start() {
    _recents ??= _history.watch().listen((recents) => emit(state.copyWith(recents: recents)));
    unawaited(refreshApps());
  }

  /// Re-reads installed apps (the user may have installed one meanwhile).
  Future<void> refreshApps() async {
    final result = await _apps.installed();
    if (isClosed) return;
    emit(state.copyWith(apps: result.valueOrNull ?? state.apps, appsLoaded: true));
  }

  /// Opens [packageName], or its store page when it isn't installed.
  /// Returns false when neither worked.
  Future<bool> open(String packageName) async {
    final app = state.apps.find(packageName);
    if (app != null && app.launchable && await _apps.launch(packageName)) return true;
    return _apps.openStore(packageName);
  }

  Future<bool> openBluetoothSettings() => _apps.openBluetoothSettings();

  Future<ReplayOutcome> replay(RecentTrack track) => _sessions.replay(track);

  Future<bool> clearHistory() async => (await _history.clear()).isSuccess;

  @override
  Future<void> close() async {
    await _recents?.cancel();
    return super.close();
  }
}
