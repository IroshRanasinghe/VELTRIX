import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/power_status.dart';
import '../../domain/repositories/power_repository.dart';

final class PowerState extends Equatable {
  const PowerState({this.deviceChecked = false, this.device, this.vehicleVoltage});

  /// `false` until the first device battery reading (or the lack of one).
  final bool deviceChecked;
  final DeviceBattery? device;

  /// Vehicle battery voltage; `null` without a vehicle data link.
  final double? vehicleVoltage;

  @override
  List<Object?> get props => [deviceChecked, device, vehicleVoltage];
}

@injectable
class PowerCubit extends Cubit<PowerState> {
  PowerCubit(this._repository) : super(const PowerState());

  final PowerRepository _repository;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  void start() {
    if (_subscriptions.isNotEmpty) return;
    _subscriptions
      ..add(
        _repository.deviceBattery().listen(
          (battery) => emit(
            PowerState(deviceChecked: true, device: battery, vehicleVoltage: state.vehicleVoltage),
          ),
          onError: (Object _) =>
              emit(PowerState(deviceChecked: true, vehicleVoltage: state.vehicleVoltage)),
        ),
      )
      ..add(
        _repository.vehicleVoltage().listen(
          (volts) => emit(
            PowerState(
              deviceChecked: state.deviceChecked,
              device: state.device,
              vehicleVoltage: volts,
            ),
          ),
          onError: (Object _) {},
        ),
      );
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
