import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/dashboard_catalog.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/dashboard_layout.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/mocks.dart';

const favoritesLarge = DashboardWidgetPlacement(
  kind: DashboardWidgetKind.favorites,
  size: DashboardWidgetSize.large,
);
const weather = DashboardWidgetPlacement(kind: DashboardWidgetKind.weather);
const battery = DashboardWidgetPlacement(kind: DashboardWidgetKind.battery);

void main() {
  setUpAll(registerTestFallbacks);

  late MockSettingsRepository repository;

  // Like the real repository: a saved group is what the next load returns.
  var current = const AppSettings();

  void stored(AppSettings settings) => current = settings;

  setUp(() {
    repository = MockSettingsRepository();
    current = const AppSettings();
    when(repository.load).thenAnswer((_) async => Success(current));
    when(() => repository.saveDashboard(any())).thenAnswer((invocation) async {
      current = current.copyWith(
        dashboard: invocation.positionalArguments.first as DashboardPreferences,
      );
      return const Success(null);
    });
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

  test('a stale cubit never reverts another instance\'s home style', () async {
    final a = DashboardCubit(repository);
    final b = DashboardCubit(repository);
    await a.load();
    await b.load();

    await b.setHomeStyle(HomeStyle.atlas);
    await a.move(DashboardWidgetKind.weather, 0);

    expect(current.dashboard.homeStyle, HomeStyle.atlas);
    expect(a.state.homeStyle, HomeStyle.atlas);
    expect(current.dashboard.layout, isNotNull);
  });

  test('reloadPreferences adopts what another instance saved, keeping the layout', () async {
    final home = await loaded([weather, battery]);
    final settings = DashboardCubit(repository);
    await settings.load();
    await settings.setHomeStyle(HomeStyle.cockpit);
    await settings.setUse24HourClock(value: false);
    current = current.copyWith(general: const GeneralSettings(units: UnitSystem.imperial));
    expect(home.state.homeStyle, HomeStyle.hero);

    await home.reloadPreferences();
    expect(home.state.homeStyle, HomeStyle.cockpit);
    expect(home.state.use24HourClock, isFalse);
    expect(home.state.units, UnitSystem.imperial);
    expect(home.state.placements, [weather, battery]);
  });

  test('reloadPreferences before load does nothing', () async {
    stored(const AppSettings(dashboard: DashboardPreferences(homeStyle: HomeStyle.atlas)));
    final cubit = DashboardCubit(repository);
    await cubit.reloadPreferences();
    expect(cubit.state.loaded, isFalse);
    expect(cubit.state.homeStyle, HomeStyle.hero);
  });

  test('a home style picked before load completes keeps the stored dock', () async {
    stored(const AppSettings(dashboard: DashboardPreferences(dock: ['media'])));
    final cubit = DashboardCubit(repository);
    await cubit.setHomeStyle(HomeStyle.cockpit);
    expect(current.dashboard.homeStyle, HomeStyle.cockpit);
    expect(current.dashboard.dock, ['media']);
  });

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
          dashboard: DashboardPreferences(use24HourClock: false, layout: [favoritesLarge, weather]),
          favoriteApps: FavoriteAppsPreferences(appIds: ['module:media']),
          general: GeneralSettings(units: UnitSystem.imperial),
        ),
      );
      final cubit = DashboardCubit(repository);
      await cubit.load();
      expect(cubit.state.placements, [favoritesLarge, weather]);
      expect(cubit.state.favoriteIds, ['module:media']);
      expect(cubit.state.use24HourClock, isFalse);
      expect(cubit.state.units, UnitSystem.imperial);
      expect(cubit.state.hiddenKinds, isNot(contains(DashboardWidgetKind.favorites)));
      expect(cubit.state.hiddenKinds, [DashboardWidgetKind.battery]);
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
      final cubit = await loaded([favoritesLarge, weather, battery]);
      await cubit.move(DashboardWidgetKind.battery, 0);
      expect(cubit.state.placements, [battery, favoritesLarge, weather]);
      expect(savedLayout(), [battery, favoritesLarge, weather]);
    });

    test('move to the same place does not write', () async {
      final cubit = await loaded([favoritesLarge, weather]);
      await cubit.move(DashboardWidgetKind.favorites, 0);
      verifyNever(() => repository.saveDashboard(any()));
    });

    test('cycleSize switches to the next allowed size', () async {
      final cubit = await loaded([favoritesLarge]);
      await cubit.cycleSize(DashboardWidgetKind.favorites);
      // Favorites: wide → tall → large → wide.
      expect(cubit.state.placements.single.size, DashboardWidgetSize.wide);
      expect(savedLayout()!.single.size, DashboardWidgetSize.wide);
    });

    test('remove hides a widget; add brings it back at the end, default size', () async {
      final cubit = await loaded([favoritesLarge, weather]);
      await cubit.remove(DashboardWidgetKind.favorites);
      expect(cubit.state.placements, [weather]);
      expect(cubit.state.hiddenKinds, contains(DashboardWidgetKind.favorites));

      await cubit.add(DashboardWidgetKind.favorites);
      expect(cubit.state.placements, [
        weather,
        DashboardWidgetPlacement(
          kind: DashboardWidgetKind.favorites,
          size: DashboardCatalog.defaultSizeOf(DashboardWidgetKind.favorites),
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
      final cubit = await loaded([favoritesLarge, weather]);
      final result = await cubit.remove(DashboardWidgetKind.weather);
      expect(result.isSuccess, isFalse);
      expect(cubit.state.placements, [favoritesLarge]);
    });

    test('later saves keep earlier preference changes', () async {
      final cubit = await loaded([favoritesLarge, weather]);
      await cubit.setUse24HourClock(value: false);
      await cubit.remove(DashboardWidgetKind.weather);
      final saved =
          verify(() => repository.saveDashboard(captureAny())).captured.last
              as DashboardPreferences;
      expect(saved.use24HourClock, isFalse);
      expect(saved.layout, [favoritesLarge]);
    });
  });

  test('the default tile layout is the same on every tile-area width', () async {
    final cubit = await loaded();
    expect(cubit.state.isDefaultLayout, isTrue);
    expect(cubit.state.placementsFor(2), DashboardCatalog.defaultLayout);
    expect(cubit.state.placementsFor(4), DashboardCatalog.defaultLayout);

    await cubit.remove(DashboardWidgetKind.battery, from: cubit.state.placementsFor(2));
    expect(cubit.state.isDefaultLayout, isFalse);
    expect(cubit.state.placements, [
      for (final p in DashboardCatalog.defaultLayout)
        if (p.kind != DashboardWidgetKind.battery) p,
    ]);

    await cubit.resetLayout();
    expect(cubit.state.isDefaultLayout, isTrue);
  });

  test('hero-owned kinds cannot be added to the tile area', () async {
    final cubit = await loaded([weather]);
    await cubit.add(DashboardWidgetKind.speedometer);
    expect(cubit.state.placements, [weather]);
    expect(cubit.state.hiddenKinds, isNot(contains(DashboardWidgetKind.speedometer)));
    verifyNever(() => repository.saveDashboard(any()));
  });

  test('a stored dock from older versions survives saves (the rail is fixed now)', () async {
    stored(const AppSettings(dashboard: DashboardPreferences(dock: ['apps'])));
    final cubit = DashboardCubit(repository);
    await cubit.load();
    await cubit.setUse24HourClock(value: false);
    final saved =
        verify(() => repository.saveDashboard(captureAny())).captured.last as DashboardPreferences;
    expect(saved.dock, ['apps']);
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
