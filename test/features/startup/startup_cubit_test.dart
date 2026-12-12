import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/startup/presentation/bloc/startup_cubit.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/mocks.dart';

void main() {
  late MockSettingsRepository repository;
  const settings = AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysDay));

  setUp(() => repository = MockSettingsRepository());

  StartupCubit build() => StartupCubit(repository, minimumDuration: Duration.zero);

  blocTest<StartupCubit, StartupState>(
    'loads settings and becomes ready',
    setUp: () => when(repository.load).thenAnswer((_) async => const Success(settings)),
    build: build,
    act: (cubit) => cubit.start(),
    expect: () => [
      isA<StartupInProgress>(),
      isA<StartupInProgress>(),
      const StartupReady(settings),
    ],
  );

  blocTest<StartupCubit, StartupState>(
    'reports failure when settings cannot be loaded',
    setUp: () =>
        when(repository.load).thenAnswer((_) async => const Failed(StorageFailure('unavailable'))),
    build: build,
    act: (cubit) => cubit.start(),
    expect: () => [isA<StartupInProgress>(), const StartupFailed(StorageFailure('unavailable'))],
  );

  blocTest<StartupCubit, StartupState>(
    'calling start() while already running does not load twice',
    setUp: () => when(repository.load).thenAnswer((_) async => const Success(settings)),
    build: build,
    act: (cubit) => Future.wait([cubit.start(), cubit.start()]),
    verify: (_) => verify(repository.load).called(1),
  );

  test('honours the minimum display duration', () async {
    when(repository.load).thenAnswer((_) async => const Success(settings));
    final cubit = StartupCubit(repository, minimumDuration: const Duration(milliseconds: 120));
    final stopwatch = Stopwatch()..start();
    await cubit.start();
    expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(110));
    expect(cubit.state, const StartupReady(settings));
    await cubit.close();
  });

  test('does not emit after being closed mid-startup', () async {
    when(repository.load).thenAnswer((_) async => const Success(settings));
    final cubit = StartupCubit(repository, minimumDuration: const Duration(milliseconds: 50));
    final future = cubit.start();
    await cubit.close();
    await expectLater(future, completes);
  });
}
