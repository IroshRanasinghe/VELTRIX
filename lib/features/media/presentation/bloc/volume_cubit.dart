import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/audio_status.dart';
import '../../domain/repositories/audio_repository.dart';

final class VolumeState extends Equatable {
  const VolumeState({this.status, this.loaded = false, this.refusals = 0});

  /// `null` when the platform has no controllable media volume.
  final AudioStatus? status;
  final bool loaded;

  /// Bumped when the system refuses a change, so the UI can say so once.
  final int refusals;

  bool get supported => status != null;

  @override
  List<Object?> get props => [status, loaded, refusals];
}

/// Media volume and Bluetooth outputs. The level shown is always the
/// system's: hardware keys and steering-wheel buttons update it too.
@injectable
class VolumeCubit extends Cubit<VolumeState> {
  VolumeCubit(this._repository) : super(const VolumeState());

  final AudioRepository _repository;
  StreamSubscription<AudioStatus?>? _subscription;

  void start() => _subscription ??= _repository.watch().listen(
    (status) => emit(VolumeState(status: status, loaded: true, refusals: state.refusals)),
    onError: (Object _) => emit(VolumeState(loaded: true, refusals: state.refusals)),
  );

  Future<void> setVolume(int volume) async {
    final status = state.status;
    if (status == null || volume == status.volume) return;
    if (!await _repository.setVolume(volume)) _refused();
  }

  Future<void> step(int delta) async {
    final status = state.status;
    if (status == null) return;
    await setVolume((status.volume + delta).clamp(status.minVolume, status.maxVolume));
  }

  Future<void> toggleMute() async {
    final status = state.status;
    if (status == null) return;
    if (!await _repository.setMuted(muted: !status.muted)) _refused();
  }

  void _refused() {
    if (!isClosed) {
      emit(VolumeState(status: state.status, loaded: true, refusals: state.refusals + 1));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
