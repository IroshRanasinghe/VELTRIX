import 'package:equatable/equatable.dart';

/// The named places a driver can save.
enum PlaceSlot { home, work }

/// A saved place. [address] is free text exactly as typed (trimmed); there is
/// no geocoding in VELTRIX, the maps app resolves it.
final class SavedPlace extends Equatable {
  const SavedPlace(this.slot, this.address);

  final PlaceSlot slot;
  final String address;

  @override
  List<Object?> get props => [slot, address];
}
