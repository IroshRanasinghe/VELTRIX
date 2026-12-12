import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/now_playing.dart';
import '../../domain/repositories/media_session_repository.dart';

/// Active media session for the mini player; `null` when nothing plays.
@injectable
class MediaCubit extends Cubit<NowPlaying?> {
  MediaCubit(this._repository) : super(null);

  final MediaSessionRepository _repository;
  StreamSubscription<NowPlaying?>? _subscription;

  void start() =>
      _subscription ??= _repository.watch().listen(emit, onError: (Object _) => emit(null));

  Future<void> togglePlayPause() => _repository.togglePlayPause();
  Future<void> skipNext() => _repository.skipNext();
  Future<void> skipPrevious() => _repository.skipPrevious();

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
