import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/dashboard_catalog.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/dashboard_layout.dart';

import '../../helpers/mocks.dart';

const clockLarge = DashboardWidgetPlacement(
  kind: DashboardWidgetKind.clock,
  size: DashboardWidgetSize.large,
);
const weather = DashboardWidgetPlacement(kind: DashboardWidgetKind.weather);
const compass = DashboardWidgetPlacement(kind: DashboardWidgetKind.compass);

void main() {
  setUpAll(registerTestFallbacks);

  late MockSettingsRepository repository;

  void stored(AppSettings settings) =>
      when(repository.load).thenAnswer((_) async => Success(settings));

  setUp(() {
    repository = MockSettingsRepository();
    stored(const AppSettings());
    when(() => repository.saveDashboard(any())).thenAnswer((_) async => const Success(null));
    when(() => repository.saveFavoriteApps(any())).thenAnswer((_) async => const Success(null));
  });

  Future<DashboardCubit> loaded([List<DashboardWidgetPlacement>? layout]) async {
    stored(AppSettings(dashboard: DashboardPreferences(layout: layout)));
    final cubit = DashboardCubit(repository);
    await cubit.load();
    return cubit;
  }

  List<DashboardWidgetPlacement>? savedLayout() =>
      (verify(() => repository.saveDashboard(captureAny())).captured.last as DashboardPreferences)
          .layout;

  group('load', () {
    test('nothing stored: default layout and default favorites', () async {
      final cubit = await loaded();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.placements, DashboardCatalog.defaultLayout);
      expect(cubit.state.favoriteIds, DashboardCatalog.defaultFavorites);
      expect(cubit.state.hiddenKinds, isEmpty);
    });

    test('restores a stored layout, favorites, clock format and units', () async {
      stored(
        const AppSettings(
          dashboard: DashboardPreferences(use24HourClock: false, layout: [clockLarge, weather]),
          favoriteApps: FavoriteAppsPreferences(appIds: ['module:media']),
          general: GeneralSettings(units: UnitSystem.imperial),
        ),
      );
      final cubit = DashboardCubit(repository);
      await cubit.load();
      expect(cubit.state.placements, [clockLarge, weather]);
      expect(cubit.state.favoriteIds, ['module:media']);
      expect(cubit.state.use24HourClock, isFalse);
      expect(cubit.state.units, UnitSystem.imperial);
      expect(cubit.state.hiddenKinds, isNot(contains(DashboardWidgetKind.clock)));
      expect(cubit.state.hiddenKinds, contains(DashboardWidgetKind.speedometer));
    });

    test('a failed load still shows the default dashboard', () async {
      when(repository.load).thenAnswer((_) async => const Failed(StorageFailure()));
      final cubit = DashboardCubit(repository);
      await cubit.load();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.placements, DashboardCatalog.defaultLayout);
    });
  });

  group('customization', () {
    test('move reorders and persists', () async {
      final cubit = await loaded([clockLarge, weather, compass]);
      await cubit.move(DashboardWidgetKind.compass, 0);
      expect(cubit.state.placements, [compass, clockLarge, weather]);
      expect(savedLayout(), [compass, clockLarge, weather]);
    });

    test('move to the same place does not write', () async {
      final cubit = await loaded([clockLarge, weather]);
      await cubit.move(DashboardWidgetKind.clock, 0);
      verifyNever(() => repository.saveDashboard(any()));
    });

    test('cycleSize switches to the next allowed size', () async {
      final cubit = await loaded([clockLarge]);
      await cubit.cycleSize(DashboardWidgetKind.clock);
      expect(cubit.state.placements.single.size, DashboardWidgetSize.small);
      expect(savedLayout()!.single.size, DashboardWidgetSize.small);
    });

    test('remove hides a widget; add brings it back at the end, default size', () async {
      final cubit = await loaded([clockLarge, weather]);
      await cubit.remove(DashboardWidgetKind.clock);
      expect(cubit.state.placements, [weather]);
      expect(cubit.state.hiddenKinds, contains(DashboardWidgetKind.clock));

      await cubit.add(DashboardWidgetKind.clock);
      expect(cubit.state.placements, [
        weather,
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.clock,
          size: DashboardCatalog.defaultSizeOf(DashboardWidgetKind.clock),
        ),
      ]);
    });

    test('removing everything persists an empty layout, not the default', () async {
      final cubit = await loaded([weather]);
      await cubit.remove(DashboardWidgetKind.weather);
      expect(cubit.state.placements, isEmpty);
      expect(savedLayout(), isEmpty);
    });

    test('reset returns to the default layout and clears the stored one', () async {
      final cubit = await loaded([weather]);
      await cubit.resetLayout();
      expect(cubit.state.placements, DashboardCatalog.defaultLayout);
      expect(savedLayout(), isNull);
    });

    test('a failed save keeps the change and reports the failure', () async {
      when(
        () => repository.saveDashboard(any()),
      ).thenAnswer((_) async => const Failed(StorageFailure()));
      final cubit = await loaded([clockLarge, weather]);
      final result = await cubit.remove(DashboardWidgetKind.weather);
      expect(result.isSuccess, isFalse);
      expect(cubit.state.placements, [clockLarge]);
    });

    test('later saves keep earlier preference changes', () async {
      final cubit = await loaded([clockLarge, weather]);
      await cubit.setUse24HourClock(value: false);
      await cubit.remove(DashboardWidgetKind.weather);
      final saved =
          verify(() => repository.saveDashboard(captureAny())).captured.last
              as DashboardPreferences;
      expect(saved.use24HourClock, isFalse);
      expect(saved.layout, [clockLarge]);
    });
  });

  test('the first edit on a wide grid starts from the wide default on screen', () async {
    final cubit = await loaded();
    expect(cubit.state.isDefaultLayout, isTrue);
    expect(cubit.state.placementsFor(6), DashboardCatalog.defaultWideLayout);
    expect(cubit.state.placementsFor(4), DashboardCatalog.defaultLayout);

    await cubit.remove(DashboardWidgetKind.compass, from: cubit.state.placementsFor(6));
    expect(cubit.state.isDefaultLayout, isFalse);
    expect(cubit.state.placements, [
      for (final p in DashboardCatalog.defaultWideLayout)
        if (p.kind != DashboardWidgetKind.compass) p,
    ]);
    // Customized layouts no longer depend on the column count.
    expect(cubit.state.placementsFor(4), cubit.state.placementsFor(6));

    await cubit.resetLayout();
    expect(cubit.state.isDefaultLayout, isTrue);
  });

  blocTest<DashboardCubit, DashboardState>(
    'setEditing toggles edit mode without persisting',
    build: () => DashboardCubit(repository),
    act: (cubit) => cubit.setEditing(editing: true),
    expect: () => [const DashboardState(editing: true)],
    verify: (_) => verifyNever(() => repository.saveDashboard(any())),
  );

  test('setFavorites persists the chosen ids in order', () async {
    final cubit = await loaded();
    await cubit.setFavorites(['module:media', 'settings']);
    expect(cubit.state.favoriteIds, ['module:media', 'settings']);
    verify(
      () => repository.saveFavoriteApps(
        const FavoriteAppsPreferences(appIds: ['module:media', 'settings']),
      ),
    ).called(1);
  });
}
