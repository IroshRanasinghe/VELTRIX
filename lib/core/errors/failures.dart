import 'package:equatable/equatable.dart';

/// A recoverable, user-presentable error returned across layer boundaries.
///
/// Data sources throw [AppException]s; repositories convert them to
/// [Failure]s so the domain and presentation layers never see Dio,
/// platform or storage specific types.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];

  @override
  String toString() => '$runtimeType($message)';
}

enum NetworkFailureReason { noConnection, timeout, cancelled, badCertificate, unknown }

final class NetworkFailure extends Failure {
  const NetworkFailure(this.reason, [super.message = 'Network unavailable']);

  final NetworkFailureReason reason;

  @override
  List<Object?> get props => [reason, message];
}

final class ServerFailure extends Failure {
  const ServerFailure({required this.statusCode, String message = 'Server error'}) : super(message);

  final int? statusCode;

  @override
  List<Object?> get props => [statusCode, message];
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'Authentication required']);
}

final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Local storage error']);
}

/// A required configuration value (e.g. API base URL) is missing.
final class ConfigurationFailure extends Failure {
  const ConfigurationFailure([super.message = 'Missing configuration']);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Something went wrong']);
}

/// The user's input is not acceptable (e.g. a blank address).
final class ValidationFailure extends Failure {
  const ValidationFailure([super.message = 'Invalid value']);
}
