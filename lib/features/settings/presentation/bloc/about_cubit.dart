import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/platform/platform_capabilities.dart';
import '../../../vehicle/domain/repositories/vehicle_repositories.dart';
import '../../domain/repositories/settings_repository.dart';

/// Where a "Reset all settings" stands.
enum ResetStatus { idle, resetting, done, failed }

final class AboutState extends Equatable {
  const AboutState({
    required this.platformName,
    this.reset = ResetStatus.idle,
    this.carNotForgotten = false,
  });

  /// "Android", "macOS"… for the version line.
  final String platformName;
  final ResetStatus reset;

  /// The settings were reset ([ResetStatus.done]) but the car could not be
  /// forgotten as asked.
  final bool carNotForgotten;

  AboutState copyWith({ResetStatus? reset, bool? carNotForgotten}) => AboutState(
    platformName: platformName,
    reset: reset ?? this.reset,
    carNotForgotten: carNotForgotten ?? this.carNotForgotten,
  );

  @override
  List<Object?> get props => [platformName, reset, carNotForgotten];
}

/// Settings › About (mockup 23): the platform name and "Reset all
/// settings". The app-wide settings Cubits are returned to defaults by the
/// pane when [AboutState.reset] becomes [ResetStatus.done].
@injectable
class AboutCubit extends Cubit<AboutState> {
  AboutCubit(this._settings, this._profiles, this._photos, PlatformCapabilities platform)
    : super(AboutState(platformName: platform.displayName));

  final SettingsRepository _settings;
  final VehicleProfileRepository _profiles;
  final VehiclePhotoRepository _photos;

  /// Restores every preference to its default. With [forgetCar] it also
  /// forgets the saved car and deletes its [carPhoto] (as the Garage's own
  /// Reset does). A second call while one runs is ignored.
  Future<void> resetAll({required bool forgetCar, String? carPhoto}) async {
    if (state.reset == ResetStatus.resetting) return;
    emit(state.copyWith(reset: ResetStatus.resetting, carNotForgotten: false));
    final settings = await _settings.reset();
    if (isClosed) return;
    if (!settings.isSuccess) {
      emit(state.copyWith(reset: ResetStatus.failed));
      return;
    }
    if (forgetCar) {
      final car = await _profiles.clear();
      if (isClosed) return;
      if (!car.isSuccess) {
        // The settings are already reset; say the car part didn't happen.
        emit(state.copyWith(reset: ResetStatus.done, carNotForgotten: true));
        return;
      }
      if (carPhoto != null) await _photos.discard(carPhoto);
      if (isClosed) return;
    }
    emit(state.copyWith(reset: ResetStatus.done));
  }

  /// Back to idle once the pane has shown the outcome.
  void acknowledge() {
    if (state.reset == ResetStatus.done || state.reset == ResetStatus.failed) {
      emit(state.copyWith(reset: ResetStatus.idle));
    }
  }
}
