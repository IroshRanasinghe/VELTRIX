import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/core/responsive/screen_info.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/layout/home_layout.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/atlas_content.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/map_card.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/quick_places.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cockpit/cockpit_content.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cockpit/speed_gauge.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/destination_bar.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/media_panel.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/tile_area.dart';
import 'package:veltrix/features/media/domain/entities/audio_status.dart';
import 'package:veltrix/features/media/presentation/bloc/media_library_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/media_player_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/volume_cubit.dart';
import 'package:veltrix/features/media/presentation/widgets/player_controls.dart';
import 'package:veltrix/features/navigation/domain/maps_launcher.dart';
import 'package:veltrix/features/navigation/domain/nearby_kind.dart';
import 'package:veltrix/features/places/domain/entities/saved_place.dart';
import 'package:veltrix/features/places/presentation/bloc/places_cubit.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/general_settings_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/ui_preferences_cubit.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/my_vehicle_cubit.dart';
import 'package:veltrix/features/vehicle/presentation/widgets/vehicle_preview.dart';
import 'package:veltrix/shared/models/maps_app.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/dashboard_fakes.dart';
import '../../helpers/map_fakes.dart';
import '../../helpers/media_fakes.dart';
import '../../helpers/mocks.dart';
import '../../helpers/places_fakes.dart';
import '../../helpers/screens.dart';
import '../../helpers/vehicle_fakes.dart';

class _Launcher implements MapsLauncher {
  MapsHandoff result = MapsHandoff.opened;
  final calls = <String>[];

  @override
  Future<Set<MapsApp>> installed() async => {MapsApp.googleMaps};

  @override
  Future<MapsHandoff> navigateTo(String address, {required MapsApp preferred}) async {
    calls.add('navigateTo $address');
    return result;
  }

  @override
  Future<MapsHandoff> searchNearby(NearbyKind kind, {required MapsApp preferred}) async {
    calls.add('searchNearby ${kind.name}');
    return result;
  }

  @override
  Future<MapsHandoff> showLocation(double lat, double lng, {required MapsApp preferred}) async {
    calls.add('showLocation $lat $lng ${preferred.name}');
    return result;
  }
}

const _aqua = VehicleProfile(
  makeId: 'toyota',
  modelId: 'aqua',
  year: 2013,
  paintId: 'gray-metallic',
);

/// The cubits Home provides around the content, fed by fakes.
class _Rig {
  _Rig({
    LocationAvailability location = LocationAvailability.available,
    AudioStatus? audio = sampleAudio,
    bool playing = true,
    bool weather = true,
    Map<PlaceSlot, SavedPlace> savedPlaces = const {},
  }) : locationRepository = FakeLocationRepository(current: location),
       audioRepository = FakeAudioRepository(audio) {
    telemetry = TelemetryCubit(locationRepository, MockAppLogger());
    this.weather = WeatherCubit(
      FakeWeatherRepository(result: weather ? Success(sampleWeather) : null),
    );
    final sessions = FakeMediaSessionRepository(playing ? samplePlaying : null);
    media = MediaPlayerCubit(sessions);
    // The media panel's empty state lists players (phase 1 task 10).
    library = MediaLibraryCubit(
      FakeMediaAppsRepository(),
      sessions,
      FakeRecentTracksRepository(),
      FakeMediaPreferencesRepository(),
    );
    volume = VolumeCubit(audioRepository);
    vehicle = MyVehicleCubit(FakeVehicleCatalogueRepository(), FakeVehicleProfileRepository(_aqua));
    places = PlacesCubit(FakePlacesRepository(savedPlaces));
    general = GeneralSettingsCubit(MockSettingsRepository())..apply(const GeneralSettings());
    ui = UiPreferencesCubit(
      MockSettingsRepository(),
      const PlatformCapabilities(platform: TargetPlatform.android),
    );
  }

  final FakeLocationRepository locationRepository;
  final FakeAudioRepository audioRepository;
  final launcher = _Launcher();
  late final TelemetryCubit telemetry;
  late final WeatherCubit weather;
  late final MediaPlayerCubit media;
  late final MediaLibraryCubit library;
  late final VolumeCubit volume;
  late final MyVehicleCubit vehicle;
  late final PlacesCubit places;
  late final GeneralSettingsCubit general;
  late final UiPreferencesCubit ui;

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(1168, 628),
    AppThemeMode mode = AppThemeMode.automotive,
    double textScale = 1,
  }) async {
    setMediaScreen(tester, size);
    await telemetry.start();
    media.start();
    volume.start();
    unawaited(vehicle.start());
    await places.start();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: child),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _ClosesOnDispose(
        cubits: [telemetry, weather, media, library, volume, vehicle, places, general, ui],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: telemetry),
            BlocProvider.value(value: weather),
            BlocProvider.value(value: media),
            BlocProvider.value(value: library),
            BlocProvider.value(value: volume),
            BlocProvider.value(value: vehicle),
            BlocProvider.value(value: places),
            BlocProvider.value(value: general),
            BlocProvider.value(value: ui),
          ],
          child: MaterialApp.router(
            theme: AppTheme.build(mode: mode),
            routerConfig: router,
            builder: (context, app) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
              child: app!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// A live fix (68 km/h, heading NE) and the weather for it.
  Future<void> drive(WidgetTester tester) async {
    locationRepository.emit(fixAt(DateTime.now(), speedMps: 68 / 3.6, heading: 42));
    await tester.pump();
    await weather.updateLocation(6.9271, 79.8612);
    await tester.pumpAndSettle();
  }
}

/// Closes the cubits with the tree, before flutter_test checks for pending
/// timers (the weather refresh timer).
class _ClosesOnDispose extends StatefulWidget {
  const _ClosesOnDispose({required this.cubits, required this.child});

  final List<BlocBase<Object?>> cubits;
  final Widget child;

  @override
  State<_ClosesOnDispose> createState() => _ClosesOnDisposeState();
}

class _ClosesOnDisposeState extends State<_ClosesOnDispose> {
  @override
  void dispose() {
    for (final cubit in widget.cubits) {
      unawaited(cubit.close());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Widget _atlas({bool compact = false, MapsLauncher? launcher}) => AtlasContent(
  units: UnitSystem.metric,
  compact: compact,
  onOpenMedia: () {},
  onOpenNavigation: () {},
  onOpenGarage: () {},
  tileProvider: ThrowingTileProvider(),
  launcher: launcher,
);

Widget _cockpit({bool compact = false}) => CockpitContent(
  units: UnitSystem.metric,
  compact: compact,
  onOpenMedia: () {},
  onOpenGarage: () {},
);

/// The content area Home leaves beside the rail and under the status bar.
Size _contentSize(Size screen) {
  final layout = HomeLayout.of(ScreenInfo(size: screen));
  return layout == HomeLayout.compactLandscape
      ? Size(screen.width - 72 - 20, screen.height - 44 - 20)
      : Size(screen.width - 84 - 28, screen.height - 64 - 28);
}

void main() {
  group('Atlas', () {
    testWidgets('atlas wide shows quick places, map and media', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, _atlas());
      await rig.drive(tester);
      expect(find.byType(QuickPlaces), findsOneWidget);
      expect(find.byType(MapCard), findsOneWidget);
      expect(find.byType(HomeMediaPanel), findsOneWidget);
      expect(find.text('Where to?'), findsOneWidget);
      expect(find.text('Toyota Aqua'), findsOneWidget);
      expect(find.text('Gray Metallic'), findsOneWidget);
      expect(find.text('Open in Maps'), findsOneWidget);
      expect(find.text('68'), findsOneWidget);
      expect(find.text('km/h · NE'), findsOneWidget);
      expect(find.text('29°C'), findsOneWidget);
      expect(find.text('Partly cloudy'), findsOneWidget);
    });

    testWidgets('no fix: speed is a dash, no heading, weather a dash, maps disabled', (
      tester,
    ) async {
      final rig = _Rig(location: LocationAvailability.denied, weather: false);
      await rig.pump(tester, _atlas(launcher: rig.launcher));
      expect(find.text('—'), findsWidgets);
      expect(find.textContaining('NE'), findsNothing);
      expect(find.text('km/h'), findsOneWidget);
      // One trip rule with Cockpit: the real distance, a dash for no time.
      expect(find.text('0.0 km · —'), findsOneWidget);
      await tester.tap(find.text('Open in Maps'));
      await tester.pump();
      expect(rig.launcher.calls, isEmpty);
    });

    testWidgets('Open in Maps shows the current fix in the default maps app', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, _atlas(launcher: rig.launcher));
      await rig.drive(tester);
      await tester.tap(find.text('Open in Maps'));
      await tester.pumpAndSettle();
      expect(rig.launcher.calls, ['showLocation 6.9271 79.8612 googleMaps']);

      rig.launcher.result = MapsHandoff.failed;
      await tester.tap(find.text('Open in Maps'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't open a maps app"), findsOneWidget);
    });

    testWidgets('a one-word address is never broken mid-word', (tester) async {
      final rig = _Rig(savedPlaces: {PlaceSlot.home: const SavedPlace(PlaceSlot.home, 'Negombo')});
      await rig.pump(tester, _atlas());
      final address = find.text('Negombo');
      expect(address, findsOneWidget);
      // One line, like the one-line "Nearby" in the same style. (The test
      // font is wide: "Negombo" needs more than an equal half of the card,
      // as "Dehiattakandiya" does on a device.)
      expect(tester.getSize(address).height, tester.getSize(find.text('Nearby').first).height);
    });

    testWidgets('short landscape: map, quick places and the narrow media panel', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, _atlas(compact: true), size: _contentSize(const Size(1280, 480)));
      expect(find.byType(MapCard), findsOneWidget);
      expect(find.byType(QuickPlaces), findsOneWidget);
      expect(find.byType(HomeMediaPanel), findsOneWidget);
      // The 2×2 grid sits right under "Where to?" (one 8 dp gap), with any
      // slack left at the bottom (no empty band between the two).
      final search = tester.getRect(find.byType(DestinationBar));
      final home = tester.getRect(
        find
            .ancestor(
              of: find.descendant(of: find.byType(QuickPlaces), matching: find.text('Home')),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(home.top - search.bottom, lessThanOrEqualTo(AppSpacing.md));
      expect(tester.takeException(), isNull);
    });
  });

  group('Atlas media banner', () {
    Widget panel(double height) => Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 328,
        height: height,
        child: HomeMediaPanel(onOpenMedia: () {}, banner: true),
      ),
    );

    String eyebrow(WidgetTester tester) => tester
        .widgetList<RichText>(
          find.descendant(of: find.byType(HomeMediaPanel), matching: find.byType(RichText)),
        )
        .first
        .text
        .toPlainText();

    testWidgets('tall: the source alone over the banner art', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, panel(560));
      expect(find.byKey(HomeMediaPanel.bannerArtKey), findsOneWidget);
      expect(eyebrow(tester), 'SPOTIFY');
    });

    testWidgets('tall: mockup 03 spacing, 12 dp between art, titles, bar and controls', (
      tester,
    ) async {
      final rig = _Rig();
      await rig.pump(tester, panel(560));
      final art = tester.getRect(find.byKey(HomeMediaPanel.bannerArtKey));
      final title = find.text('Midnight Drive (Extended Mix)');
      final titleRect = tester.getRect(title);
      expect(titleRect.top - art.bottom, closeTo(12, 0.5));
      // 18 px semibold title, as mockup 03 draws it.
      expect(tester.widget<Text>(title).style?.fontSize, 18);
      final bar = tester.getRect(
        find.descendant(
          of: find.byType(HomeMediaPanel),
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(bar.height, 5);
      // The 74 dp controls row: Previous sits centred in it.
      final previous = tester.getRect(find.byTooltip('Previous'));
      expect(previous.center.dy - 74 / 2 - bar.bottom, closeTo(12, 0.5));
    });

    testWidgets('too short for the banner: the row layout says NOW PLAYING · source', (
      tester,
    ) async {
      final rig = _Rig();
      await rig.pump(tester, panel(260));
      expect(find.byKey(HomeMediaPanel.bannerArtKey), findsNothing);
      expect(eyebrow(tester), 'NOW PLAYING  ·  Spotify');
      expect(tester.takeException(), isNull);
    });
  });

  group('Cockpit', () {
    testWidgets('cockpit wide shows gauge, car and now-playing strip', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, _cockpit());
      await rig.drive(tester);
      expect(find.byType(TelemetrySpeedGauge), findsOneWidget);
      expect(find.byType(VehiclePreview), findsOneWidget);
      expect(find.byType(CockpitNowPlayingStrip), findsOneWidget);
      expect(find.text('Midnight Drive (Extended Mix)'), findsOneWidget);
      expect(find.text('NOW PLAYING'), findsOneWidget);
      for (final label in ['TRIP', 'DRIVING', 'WEATHER']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('29°'), findsOneWidget);
    });

    testWidgets('cockpit has no tile area', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, _cockpit());
      expect(find.byType(TileArea), findsNothing);
      expect(find.byType(TileChipStrip), findsNothing);
    });

    testWidgets('real volume control fills the slider slot when the platform allows it', (
      tester,
    ) async {
      final rig = _Rig();
      await rig.pump(tester, _cockpit());
      expect(find.byKey(CockpitNowPlayingStrip.volumeKey), findsOneWidget);
      expect(find.byType(VolumeBar), findsNothing); // no level chip, no 340 dp cap
      expect(find.byKey(CockpitNowPlayingStrip.progressKey), findsNothing);

      await tester.tap(find.byTooltip('Volume up'));
      await tester.pump();
      await tester.tap(find.byTooltip('Volume down'));
      await tester.pump();
      expect(rig.audioRepository.volumes, [10, 9]);

      // The slider fills the slot and sets the real volume when dragged.
      final slider = find.descendant(
        of: find.byKey(CockpitNowPlayingStrip.volumeKey),
        matching: find.byType(Slider),
      );
      expect(tester.getSize(slider).width, greaterThan(340));
      await tester.tapAt(tester.getTopLeft(slider) + Offset(tester.getSize(slider).width - 30, 28));
      await tester.pump();
      expect(rig.audioRepository.volumes.last, greaterThan(12));
    });

    testWidgets('the volume bar runs from speaker to speaker (mockup 04)', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, _cockpit());
      final slider = find.descendant(
        of: find.byKey(CockpitNowPlayingStrip.volumeKey),
        matching: find.byType(Slider),
      );
      final down = tester.getRect(find.byTooltip('Volume down'));
      final up = tester.getRect(find.byTooltip('Volume up'));
      expect(tester.getRect(slider).left, closeTo(down.right, 1));
      expect(tester.getRect(slider).right, closeTo(up.left, 1));
      // No inset inside the slider either: the track itself meets the
      // speakers, whose 56 dp buttons give the ends their touch room.
      expect(SliderTheme.of(tester.element(slider)).padding, EdgeInsets.zero);
      expect(down.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
    });

    testWidgets('without volume control the slot shows the real playback progress', (tester) async {
      final rig = _Rig(audio: null);
      await rig.pump(tester, _cockpit());
      expect(find.byKey(CockpitNowPlayingStrip.volumeKey), findsNothing);
      expect(find.byKey(CockpitNowPlayingStrip.progressKey), findsOneWidget);
    });

    testWidgets('nothing playing shows the honest empty state, no controls', (tester) async {
      final rig = _Rig(playing: false);
      await rig.pump(tester, _cockpit());
      expect(find.text('Nothing playing'), findsOneWidget);
      expect(find.byTooltip('Play'), findsNothing);
    });

    testWidgets('no fix: driving time and weather are dashes, trip is real', (tester) async {
      final rig = _Rig(location: LocationAvailability.denied, weather: false);
      await rig.pump(tester, _cockpit());
      expect(find.text('—'), findsNWidgets(3)); // gauge, driving, weather
      expect(find.text('0.0 km'), findsOneWidget);
    });

    testWidgets('driving time is the trip moving time as h:mm', (tester) async {
      final rig = _Rig();
      await rig.pump(tester, _cockpit());
      final start = DateTime(2026, 12, 12, 9);
      for (var s = 0; s <= 180; s += 20) {
        rig.locationRepository.emit(
          fixAt(start.add(Duration(seconds: s)), latitude: 6.9 + s * 0.0001, speedMps: 11),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('0:03'), findsOneWidget);
    });
  });

  group('fit every rail screen', () {
    final rail = {
      for (final e in mediaScreens.entries)
        if (HomeLayout.of(ScreenInfo(size: e.value)).usesRail) e.key: e.value,
    };
    for (final MapEntry(key: name, value: screen) in rail.entries) {
      final compact = HomeLayout.of(ScreenInfo(size: screen)) == HomeLayout.compactLandscape;
      for (final style in ['atlas', 'cockpit']) {
        for (final mode in AppThemeMode.values) {
          for (final scale in [1.0, 1.3]) {
            testWidgets('$style · $name · ${mode.name} · ${scale}x', (tester) async {
              final rig = _Rig();
              await rig.pump(
                tester,
                style == 'atlas' ? _atlas(compact: compact) : _cockpit(compact: compact),
                size: _contentSize(screen),
                mode: mode,
                textScale: scale,
              );
              await rig.drive(tester);
              expect(tester.takeException(), isNull);
            });
          }
        }
        testWidgets('$style · $name · no data · 1.3x', (tester) async {
          final rig = _Rig(location: LocationAvailability.denied, playing: false, weather: false);
          await rig.pump(
            tester,
            style == 'atlas' ? _atlas(compact: compact) : _cockpit(compact: compact),
            size: _contentSize(screen),
            textScale: 1.3,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
