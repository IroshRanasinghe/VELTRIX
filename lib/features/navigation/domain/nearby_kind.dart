/// A kind of place to search for near the car. [search] is the text sent to
/// the maps app.
enum NearbyKind {
  fuel('fuel station'),
  parking('parking');

  const NearbyKind(this.search);

  final String search;
}
