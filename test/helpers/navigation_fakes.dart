import 'package:veltrix/features/navigation/domain/maps_app.dart';
import 'package:veltrix/features/navigation/domain/maps_launcher.dart';

class FakeMapsLauncher implements MapsLauncher {
  FakeMapsLauncher(this._installed);

  final Set<MapsApp> _installed;

  @override
  Future<Set<MapsApp>> installed() async => _installed;

  @override
  Future<MapsHandoff> navigateTo(String address, {required MapsApp preferred}) async =>
      MapsHandoff.opened;

  @override
  Future<MapsHandoff> searchNearby(NearbyKind kind, {required MapsApp preferred}) async =>
      MapsHandoff.opened;

  @override
  Future<MapsHandoff> showLocation(double lat, double lng, {required MapsApp preferred}) async =>
      MapsHandoff.opened;
}
