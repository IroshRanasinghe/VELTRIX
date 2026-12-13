import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';

import '../../core/utils/app_logger.dart';
import '../../features/connectivity/presentation/connectivity_routes.dart';
import '../../features/dashboard/presentation/pages/home_dashboard_page.dart';
import '../../features/media/presentation/media_routes.dart';
import '../../features/settings/presentation/settings_routes.dart';
import '../../features/startup/presentation/pages/startup_page.dart';
import '../../features/vehicle/presentation/vehicle_routes.dart';
import '../../shared/widgets/placeholder_page.dart';
import 'app_routes.dart';

/// Owns the single [GoRouter] instance.
@lazySingleton
class AppRouter {
  AppRouter(AppLogger logger) : config = createAppRouter(observers: [_RouteLogger(logger)]);

  final GoRouter config;

  @disposeMethod
  void dispose() => config.dispose();
}

/// Modules that contribute their own routes instead of a placeholder.
const implementedModules = {
  FeatureDestination.media,
  FeatureDestination.vehicle,
  FeatureDestination.connectivity,
};

/// Route table. Exposed as a function so tests can build isolated routers.
///
/// Organisation: foundation routes first, then one entry per module. As a
/// module is implemented it contributes its own `List<RouteBase>` (from
/// `features/<module>/presentation/<module>_routes.dart`) in place of its
/// placeholder entry.
GoRouter createAppRouter({
  String initialLocation = AppRoutes.startup,
  List<NavigatorObserver> observers = const [],
}) => GoRouter(
  initialLocation: initialLocation,
  observers: observers,
  debugLogDiagnostics: kDebugMode,
  routes: [
    GoRoute(path: AppRoutes.startup, name: 'startup', builder: (_, _) => const StartupPage()),
    GoRoute(path: AppRoutes.home, name: 'home', builder: (_, _) => const HomeDashboardPage()),
    ...settingsRoutes,
    ...mediaRoutes,
    ...vehicleRoutes,
    ...connectivityRoutes,
    for (final destination in FeatureDestination.values)
      if (!implementedModules.contains(destination))
        GoRoute(
          path: destination.path,
          name: destination.name,
          builder: (_, _) => PlaceholderPage(
            title: destination.label,
            icon: destination.icon,
            message: destination.description,
          ),
        ),
  ],
  errorBuilder: (_, state) => PlaceholderPage(
    title: 'Not found',
    icon: Icons.explore_off_rounded,
    message: 'No screen exists at ${state.uri}',
    badge: 'Unknown route',
  ),
);

class _RouteLogger extends NavigatorObserver {
  _RouteLogger(this._logger);

  final AppLogger _logger;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _logger.debug('Route push → ${route.settings.name ?? route.settings}');

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _logger.debug('Route pop ← ${route.settings.name ?? route.settings}');
}
