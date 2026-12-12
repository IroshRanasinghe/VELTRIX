import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Application-wide logger.
///
/// Verbose in debug builds, warnings and errors only in release builds.
/// Wraps `logger` so a crash-reporting sink can be added in one place later.
class AppLogger {
  AppLogger({Level? level, LogOutput? output})
    : _logger = Logger(
        level: level ?? (kReleaseMode ? Level.warning : Level.debug),
        output: output,
        printer: PrettyPrinter(methodCount: 0, errorMethodCount: 6, lineLength: 100),
      );

  final Logger _logger;

  void debug(String message) => _logger.d(message);
  void info(String message) => _logger.i(message);
  void warning(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.w(message, error: error, stackTrace: stackTrace);
  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.e(message, error: error, stackTrace: stackTrace);
}
