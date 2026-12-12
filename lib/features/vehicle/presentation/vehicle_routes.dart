import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import 'pages/garage_page.dart';

/// Routes the My Vehicle (Garage) module contributes to the app router.
final List<RouteBase> vehicleRoutes = [
  GoRoute(
    path: FeatureDestination.vehicle.path,
    name: FeatureDestination.vehicle.name,
    builder: (_, _) => const GaragePage(),
  ),
];
