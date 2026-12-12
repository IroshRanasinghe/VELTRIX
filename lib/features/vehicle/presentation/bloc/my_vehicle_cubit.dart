import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/vehicle_catalogue.dart';
import '../../domain/entities/vehicle_profile.dart';
import '../../domain/repositories/vehicle_repositories.dart';

final class MyVehicleState extends Equatable {
  const MyVehicleState({this.loaded = false, this.vehicle});

  /// The first lookup has finished (avoids flashing "Not set up").
  final bool loaded;

  /// The saved vehicle, or `null` when none is set up.
  final ResolvedVehicle? vehicle;

  @override
  List<Object?> get props => [loaded, vehicle];
}

/// The saved vehicle for screens that only show it (the Home hero), kept
/// current as the Garage saves or resets.
@injectable
class MyVehicleCubit extends Cubit<MyVehicleState> {
  MyVehicleCubit(this._catalogue, this._profiles) : super(const MyVehicleState());

  final VehicleCatalogueRepository _catalogue;
  final VehicleProfileRepository _profiles;
  StreamSubscription<VehicleProfile?>? _subscription;

  Future<void> start() async {
    if (_subscription != null) return;
    final catalogue = (await _catalogue.load()).valueOrNull ?? VehicleCatalogue.empty;
    if (isClosed) return;
    final year = DateTime.now().year;
    _subscription = _profiles.watch().listen(
      (profile) => emit(
        MyVehicleState(loaded: true, vehicle: profile?.resolve(catalogue, currentYear: year)),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
