import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import 'pages/media_center_page.dart';

/// Routes the Media Center contributes to the app router.
final List<RouteBase> mediaRoutes = [
  GoRoute(
    path: FeatureDestination.media.path,
    name: FeatureDestination.media.name,
    builder: (_, _) => const MediaCenterPage(),
  ),
];
