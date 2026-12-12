part of 'startup_cubit.dart';

sealed class StartupState extends Equatable {
  const StartupState();

  @override
  List<Object?> get props => [];
}

final class StartupInitial extends StartupState {
  const StartupInitial();
}

final class StartupInProgress extends StartupState {
  const StartupInProgress({required this.message, required this.progress});

  final String message;

  /// 0.0 – 1.0
  final double progress;

  @override
  List<Object?> get props => [message, progress];
}

final class StartupReady extends StartupState {
  const StartupReady(this.settings);

  final AppSettings settings;

  @override
  List<Object?> get props => [settings];
}

final class StartupFailed extends StartupState {
  const StartupFailed(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
