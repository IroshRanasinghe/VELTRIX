/// A maps app VELTRIX can hand a destination to. VELTRIX never draws routes
/// itself (phase 2 constraint: hand-off only).
enum MapsApp {
  googleMaps('Google Maps'),
  waze('Waze');

  const MapsApp(this.label);

  final String label;
}

/// A kind of place to search for near the car. [search] is the text sent to
/// the maps app.
enum NearbyKind {
  fuel('fuel station'),
  parking('parking');

  const NearbyKind(this.search);

  final String search;
}
