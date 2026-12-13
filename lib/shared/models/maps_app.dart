/// A maps app VELTRIX can hand a destination to. VELTRIX never draws routes
/// itself (phase 2 constraint: hand-off only).
///
/// Shared: the driver's default is a setting (`GeneralSettings.mapsApp`,
/// stored by [name]) and the navigation feature opens it.
enum MapsApp {
  googleMaps('Google Maps'),
  waze('Waze');

  const MapsApp(this.label);

  final String label;
}
