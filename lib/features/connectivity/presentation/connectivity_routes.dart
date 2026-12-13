import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import 'pages/gps_status_page.dart';
import 'pages/status_page.dart';

/// Routes the connectivity (Status) module contributes to the app router.
final List<RouteBase> connectivityRoutes = [
  GoRoute(
    path: FeatureDestination.connectivity.path,
    name: FeatureDestination.connectivity.name,
    builder: (_, _) => const StatusPage(),
  ),
  GoRoute(path: AppRoutes.gpsStatus, name: 'gps-status', builder: (_, _) => const GpsStatusPage()),
];
