import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../app/config/app_config.dart';
import '../utils/app_logger.dart';
import 'injection.config.dart';

/// Global service locator. Prefer constructor injection; only the app's
/// composition root (bootstrap, router page builders) should call `getIt`.
final GetIt getIt = GetIt.instance;

/// Registers every dependency.
///
/// [AppConfig] and [AppLogger] are created by bootstrap (they are needed
/// before DI to log DI failures) and registered manually; everything else
/// is generated from `@injectable` / `@lazySingleton` annotations.
/// Regenerate with `dart run build_runner build -d`.
@InjectableInit(ignoreUnregisteredTypes: [AppConfig, AppLogger])
Future<void> configureDependencies({
  required AppConfig config,
  required AppLogger logger,
  GetIt? container,
}) async {
  final locator = container ?? getIt;
  locator
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<AppLogger>(logger);
  await locator.init();
}
