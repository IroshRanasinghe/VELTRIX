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

/// The saved vehicle, kept current as the Garage saves or resets. One
/// app-wide instance (provided by `VeltrixApp`): the Home hero shows it and
/// "Match my car" takes the accent from its paint.
@injectable
class MyVehicleCubit extends Cubit<MyVehicleState> {
  MyVehicleCubit(
    this._catalogue,
    this._profiles, {
    @ignoreParam DateTime Function() now = DateTime.now,
  }) : _now = now,
       super(const MyVehicleState());

  final VehicleCatalogueRepository _catalogue;
  final VehicleProfileRepository _profiles;
  final DateTime Function() _now;
  StreamSubscription<VehicleProfile?>? _subscription;
  Future<void>? _starting;

  /// `null` until the catalogue has loaded; a failed load is retried by
  /// [refresh].
  VehicleCatalogue? _loadedCatalogue;
  VehicleProfile? _profile;
  bool _hasProfile = false;

  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    await _loadCatalogue();
    if (isClosed) return;
    _subscription = _profiles.watch().listen((profile) {
      _profile = profile;
      _hasProfile = true;
      _emitResolved();
    });
  }

  /// Retries a catalogue that failed to load and re-resolves the vehicle
  /// for the current year. Cheap when nothing changed; Home calls it on
  /// every visit, because this instance lives as long as the app.
  Future<void> refresh() async {
    await start();
    if (_loadedCatalogue == null) await _loadCatalogue();
    if (isClosed || !_hasProfile) return;
    _emitResolved();
  }

  Future<void> _loadCatalogue() async {
    _loadedCatalogue = (await _catalogue.load()).valueOrNull;
  }

  void _emitResolved() {
    if (isClosed) return;
    final catalogue = _loadedCatalogue ?? VehicleCatalogue.empty;
    emit(
      MyVehicleState(loaded: true, vehicle: _profile?.resolve(catalogue, currentYear: _now().year)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
