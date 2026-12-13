import 'package:veltrix/features/navigation/domain/maps_launcher.dart';
import 'package:veltrix/features/navigation/domain/nearby_kind.dart';
import 'package:veltrix/shared/models/maps_app.dart';

class FakeMapsLauncher implements MapsLauncher {
  FakeMapsLauncher(this._installed);

  final Set<MapsApp> _installed;

  /// Every hand-off, in order (`showLocation <lat> <lng> <app>`, ...).
  final calls = <String>[];

  @override
  Future<Set<MapsApp>> installed() async => _installed;

  @override
  Future<MapsHandoff> navigateTo(String address, {required MapsApp preferred}) async {
    calls.add('navigateTo $address ${preferred.name}');
    return MapsHandoff.opened;
  }

  @override
  Future<MapsHandoff> searchNearby(NearbyKind kind, {required MapsApp preferred}) async {
    calls.add('searchNearby ${kind.name} ${preferred.name}');
    return MapsHandoff.opened;
  }

  @override
  Future<MapsHandoff> showLocation(double lat, double lng, {required MapsApp preferred}) async {
    calls.add('showLocation $lat $lng ${preferred.name}');
    return MapsHandoff.opened;
  }
}
