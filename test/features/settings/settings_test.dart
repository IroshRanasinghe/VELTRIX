import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/constants/storage_keys.dart';
import 'package:veltrix/core/errors/exceptions.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/core/storage/shared_preferences_key_value_store.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:veltrix/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/general_settings_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/ui_preferences_cubit.dart';
import 'package:veltrix/shared/models/dashboard_layout.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/mocks.dart';

void main() {
  setUpAll(registerTestFallbacks);

  group('preference entities', () {
    test('defaults: automotive theme with cyan accent', () {
      const settings = AppSettings();
      expect(settings.theme.mode, AppThemeMode.automotive);
      expect(settings.theme.accent, AccentColorOption.cyan);
      expect(settings.favoriteApps.appIds, isEmpty);
    });

    test('unknown enum values fall back instead of throwing', () {
      final prefs = ThemePreferences.fromJson({'mode': 'neon', 'accent': 'gold'});
      expect(prefs, const ThemePreferences());
    });

    test('missing fields use defaults (forward/backward compatible)', () {
      expect(GeneralSettings.fromJson({}), const GeneralSettings());
    });
  });

  group('SettingsLocalDataSource (real store, in-memory platform)', () {
    late SettingsLocalDataSource dataSource;

    setUp(() async {
      dataSource = SettingsLocalDataSource(
        SharedPreferencesKeyValueStore(await inMemoryPreferences()),
        MockAppLogger(),
      );
    });

    test('returns defaults when nothing is stored', () {
      expect(dataSource.read(), const AppSettings());
    });

    test('migrates stored light mode to always day', () {
      final p = ThemePreferences.fromJson({'mode': 'light', 'accent': 'cyan'});
      expect(p.dayNight, DayNightMode.alwaysDay);
      expect(p.mode, AppThemeMode.automotive);
    });

    test('keeps explicit dayNight over legacy light mode', () {
      final p = ThemePreferences.fromJson({'mode': 'light', 'dayNight': 'auto'});
      expect(p.dayNight, DayNightMode.auto);
    });

    test('migrates reduceMotion to reduced', () {
      expect(UiPreferences.fromJson({'reduceMotion': true}).motion, MotionLevel.reduced);
      expect(const UiPreferences(motion: MotionLevel.off).reducesMotion, isTrue);
      expect(const UiPreferences().reducesMotion, isFalse);
    });

    test('accent: the 7 mockup accents load as themselves; retired Ember loads as Red', () {
      AccentColorOption read(Object? stored) =>
          ThemePreferences.fromJson({'accent': stored}).accent;
      for (final accent in AccentColorOption.values) {
        expect(read(accent.name), accent);
      }
      expect(read('cyan'), AccentColorOption.cyan);
      expect(read('orange'), AccentColorOption.red);
      expect(read('gold'), AccentColorOption.cyan);
      expect(ThemePreferences.fromJson({}).accent, AccentColorOption.cyan);
      expect(AccentColorOption.cyan.argb, 0xFF00D1FF);
    });

    test('unknown new enum values fall back', () {
      expect(GeneralSettings.fromJson({'speedSource': 'warp'}).speedSource, SpeedSource.auto);
      expect(
        UiPreferences.fromJson({'motion': 'x', 'density': 'y'}).density,
        DisplayDensity.comfort,
      );
    });

    test('persists every preference group', () async {
      const theme = ThemePreferences(
        dayNight: DayNightMode.alwaysDay,
        accent: AccentColorOption.amber,
      );
      const dashboard = DashboardPreferences(
        use24HourClock: false,
        layout: [
          DashboardWidgetPlacement(
            kind: DashboardWidgetKind.clock,
            size: DashboardWidgetSize.large,
          ),
        ],
      );
      const ui = UiPreferences(textScale: 1.2, reduceMotion: true);
      const favorites = FavoriteAppsPreferences(appIds: ['com.example.maps']);
      const general = GeneralSettings(units: UnitSystem.imperial, localeTag: 'en-GB');

      await dataSource.writeTheme(theme);
      await dataSource.writeDashboard(dashboard);
      await dataSource.writeUi(ui);
      await dataSource.writeFavoriteApps(favorites);
      await dataSource.writeGeneral(general);

      expect(
        dataSource.read(),
        const AppSettings(
          theme: theme,
          dashboard: dashboard,
          ui: ui,
          favoriteApps: favorites,
          general: general,
        ),
      );
    });

    test('unknown home style falls back to hero', () {
      expect(DashboardPreferences.fromJson({'homeStyle': 'galaxy'}).homeStyle, HomeStyle.hero);
    });

    test('style survives restart', () async {
      await dataSource.writeDashboard(const DashboardPreferences(homeStyle: HomeStyle.atlas));
      expect(dataSource.read().dashboard.homeStyle, HomeStyle.atlas);
    });

    test('clear restores defaults', () async {
      await dataSource.writeTheme(const ThemePreferences(dayNight: DayNightMode.alwaysDay));
      await dataSource.clear();
      expect(dataSource.read(), const AppSettings());
    });
  });

  group('SettingsLocalDataSource (mocked store)', () {
    test('a corrupted group falls back to defaults and logs', () {
      final store = MockKeyValueStore();
      final logger = MockAppLogger();
      when(() => store.readJson(any())).thenReturn(null);
      when(
        () => store.readJson(StorageKeys.themePreferences),
      ).thenThrow(const AppException(StorageFailure('corrupt')));

      final settings = SettingsLocalDataSource(store, logger).read();

      expect(settings.theme, const ThemePreferences());
      verify(() => logger.warning(any(), any(), any())).called(1);
    });
  });

  group('SettingsRepositoryImpl', () {
    late MockKeyValueStore store;
    late SettingsRepositoryImpl repository;

    setUp(() {
      store = MockKeyValueStore();
      repository = SettingsRepositoryImpl(SettingsLocalDataSource(store, MockAppLogger()));
    });

    test('save returns Success', () async {
      when(() => store.writeJson(any(), any())).thenAnswer((_) async {});
      expect(await repository.saveTheme(const ThemePreferences()), isA<Success<void>>());
    });

    test('maps storage errors to StorageFailure', () async {
      when(() => store.writeJson(any(), any())).thenThrow(Exception('disk full'));
      final result = await repository.saveUi(const UiPreferences());
      expect(result.failureOrNull, isA<StorageFailure>());
    });

    test('passes through AppException failures', () async {
      when(
        () => store.writeJson(any(), any()),
      ).thenThrow(const AppException(StorageFailure('locked')));
      final result = await repository.saveGeneral(const GeneralSettings());
      expect(result.failureOrNull, const StorageFailure('locked'));
    });
  });

  group('ThemeCubit', () {
    late MockSettingsRepository repository;

    setUp(() {
      repository = MockSettingsRepository();
      when(() => repository.saveTheme(any())).thenAnswer((_) async => const Success(null));
    });

    test('starts with defaults', () {
      expect(ThemeCubit(repository).state, const ThemePreferences());
    });

    blocTest<ThemeCubit, ThemePreferences>(
      'setDayNight emits and persists',
      build: () => ThemeCubit(repository),
      act: (cubit) => cubit.setDayNight(DayNightMode.alwaysDay),
      expect: () => [const ThemePreferences(dayNight: DayNightMode.alwaysDay)],
      verify: (_) => verify(
        () => repository.saveTheme(const ThemePreferences(dayNight: DayNightMode.alwaysDay)),
      ).called(1),
    );

    blocTest<ThemeCubit, ThemePreferences>(
      'setMode emits and persists',
      build: () => ThemeCubit(repository),
      act: (cubit) => cubit.setMode(AppThemeMode.dark),
      expect: () => [const ThemePreferences(mode: AppThemeMode.dark)],
      verify: (_) => verify(
        () => repository.saveTheme(const ThemePreferences(mode: AppThemeMode.dark)),
      ).called(1),
    );

    blocTest<ThemeCubit, ThemePreferences>(
      'setMatchVehicle emits and persists',
      build: () => ThemeCubit(repository),
      act: (cubit) => cubit.setMatchVehicle(true),
      expect: () => [const ThemePreferences(matchVehicle: true)],
      verify: (_) =>
          verify(() => repository.saveTheme(const ThemePreferences(matchVehicle: true))).called(1),
    );

    blocTest<ThemeCubit, ThemePreferences>(
      'setAccent turns match my car off',
      build: () => ThemeCubit(repository),
      seed: () => const ThemePreferences(matchVehicle: true),
      act: (cubit) => cubit.setAccent(AccentColorOption.red),
      expect: () => [const ThemePreferences(accent: AccentColorOption.red)],
    );

    blocTest<ThemeCubit, ThemePreferences>(
      'setAccent emits and persists',
      build: () => ThemeCubit(repository),
      act: (cubit) => cubit.setAccent(AccentColorOption.red),
      expect: () => [const ThemePreferences(accent: AccentColorOption.red)],
    );

    blocTest<ThemeCubit, ThemePreferences>(
      'apply does not persist',
      build: () => ThemeCubit(repository),
      act: (cubit) => cubit.apply(const ThemePreferences(mode: AppThemeMode.dark)),
      expect: () => [const ThemePreferences(mode: AppThemeMode.dark)],
      verify: (_) => verifyNever(() => repository.saveTheme(any())),
    );

    blocTest<ThemeCubit, ThemePreferences>(
      'unchanged value is a no-op',
      build: () => ThemeCubit(repository),
      act: (cubit) => cubit.setMode(AppThemeMode.automotive),
      expect: () => <ThemePreferences>[],
      verify: (_) => verifyNever(() => repository.saveTheme(any())),
    );

    test('keeps the change in memory when persisting fails', () async {
      when(
        () => repository.saveTheme(any()),
      ).thenAnswer((_) async => const Failed(StorageFailure()));
      final cubit = ThemeCubit(repository);
      final result = await cubit.setDayNight(DayNightMode.alwaysDay);
      expect(result.isSuccess, isFalse);
      expect(cubit.state.dayNight, DayNightMode.alwaysDay);
    });
  });

  group('UiPreferencesCubit', () {
    late MockSettingsRepository repository;

    setUp(() {
      repository = MockSettingsRepository();
      when(() => repository.saveUi(any())).thenAnswer((_) async => const Success(null));
    });

    UiPreferencesCubit build({TargetPlatform platform = TargetPlatform.android}) =>
        UiPreferencesCubit(repository, PlatformCapabilities(platform: platform));

    blocTest<UiPreferencesCubit, UiPreferences>(
      'setters emit and persist',
      build: build,
      act: (cubit) async {
        await cubit.setMotion(MotionLevel.off);
        await cubit.setDensity(DisplayDensity.compact);
        await cubit.setFullScreen(false);
      },
      expect: () => const [
        UiPreferences(motion: MotionLevel.off),
        UiPreferences(motion: MotionLevel.off, density: DisplayDensity.compact),
        UiPreferences(motion: MotionLevel.off, density: DisplayDensity.compact, fullScreen: false),
      ],
      verify: (_) => verify(() => repository.saveUi(any())).called(3),
    );

    blocTest<UiPreferencesCubit, UiPreferences>(
      'apply does not persist; unchanged value is a no-op',
      build: build,
      act: (cubit) async {
        cubit.apply(const UiPreferences(motion: MotionLevel.reduced));
        await cubit.setMotion(MotionLevel.reduced);
      },
      expect: () => const [UiPreferences(motion: MotionLevel.reduced)],
      verify: (_) => verifyNever(() => repository.saveUi(any())),
    );

    test('system bars can be hidden only on Android and iOS', () {
      expect(build().canHideSystemBars, isTrue);
      expect(build(platform: TargetPlatform.iOS).canHideSystemBars, isTrue);
      expect(build(platform: TargetPlatform.macOS).canHideSystemBars, isFalse);
      expect(build(platform: TargetPlatform.windows).canHideSystemBars, isFalse);
      expect(build(platform: TargetPlatform.linux).canHideSystemBars, isFalse);
    });
  });

  group('GeneralSettingsCubit', () {
    late MockSettingsRepository repository;

    setUp(() {
      repository = MockSettingsRepository();
      when(() => repository.saveGeneral(any())).thenAnswer((_) async => const Success(null));
    });

    blocTest<GeneralSettingsCubit, GeneralSettings>(
      'setters emit and persist',
      build: () => GeneralSettingsCubit(repository),
      act: (cubit) async {
        await cubit.setUnits(UnitSystem.imperial);
        await cubit.setSpeedSource(SpeedSource.gps);
      },
      expect: () => const [
        GeneralSettings(units: UnitSystem.imperial),
        GeneralSettings(units: UnitSystem.imperial, speedSource: SpeedSource.gps),
      ],
      verify: (_) => verify(() => repository.saveGeneral(any())).called(2),
    );

    blocTest<GeneralSettingsCubit, GeneralSettings>(
      'apply does not persist',
      build: () => GeneralSettingsCubit(repository),
      act: (cubit) => cubit.apply(const GeneralSettings(units: UnitSystem.imperial)),
      expect: () => const [GeneralSettings(units: UnitSystem.imperial)],
      verify: (_) => verifyNever(() => repository.saveGeneral(any())),
    );
  });
}
