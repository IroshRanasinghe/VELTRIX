import 'failures.dart';

/// Thrown by data sources. Carries the [Failure] it maps to so repositories
/// can convert it without type-switching on low-level errors.
class AppException implements Exception {
  const AppException(this.failure, {this.cause});

  final Failure failure;
  final Object? cause;

  @override
  String toString() => 'AppException(${failure.runtimeType}: ${failure.message})';
}
