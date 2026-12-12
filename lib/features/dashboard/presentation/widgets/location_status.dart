import '../../domain/entities/location_fix.dart';
import '../bloc/telemetry_cubit.dart';

/// Short user-facing reason why location data is missing, or `null` when a
/// fix is flowing. Ends with the action a tap performs, if any.
String? locationProblem(TelemetryState state) => switch (state.availability) {
  null => 'Locating…',
  LocationAvailability.serviceDisabled => 'Location off · tap to turn on',
  LocationAvailability.denied => 'Tap to allow location',
  LocationAvailability.deniedForever => 'Location blocked · tap for settings',
  LocationAvailability.unsupported => 'GPS not available',
  LocationAvailability.available => state.fix == null ? 'Searching for GPS…' : null,
};
