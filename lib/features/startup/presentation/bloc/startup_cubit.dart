import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/domain/repositories/settings_repository.dart';

part 'startup_state.dart';

/// Runs the user-visible part of startup (after DI is ready) and reports
/// progress. Future modules add their warm-up steps here (permissions,
/// vehicle bus connection, installed-app index, …).
@injectable
class StartupCubit extends Cubit<StartupState> {
  StartupCubit(
    this._settingsRepository, {
    @ignoreParam Duration minimumDuration = AppConstants.minimumStartupDuration,
  }) : _minimumDuration = minimumDuration,
       super(const StartupInitial());

  final SettingsRepository _settingsRepository;
  final Duration _minimumDuration;

  Future<void> start() async {
    if (state is StartupInProgress) return;
    final stopwatch = Stopwatch()..start();

    emit(const StartupInProgress(message: 'Loading preferences', progress: 0.35));
    final result = await _settingsRepository.load();
    if (isClosed) return;

    switch (result) {
      case Failed(:final failure):
        emit(StartupFailed(failure));
      case Success(value: final settings):
        emit(const StartupInProgress(message: 'Preparing interface', progress: 0.85));
        final remaining = _minimumDuration - stopwatch.elapsed;
        if (remaining > Duration.zero) await Future<void>.delayed(remaining);
        if (isClosed) return;
        emit(StartupReady(settings));
    }
  }
}
