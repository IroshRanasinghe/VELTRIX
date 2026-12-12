# VELTRIX Phase 2 Implementation Plan: Atlas and Cockpit Home layouts

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Log every subagent dispatch (exact prompt and full reply) in `docs/veltrix-ui-ux/veltrix-ui-ux_agent_log.md`.

**Goal:** Add the two other Home layouts, **Atlas** (map first) and **Cockpit** (speed gauge first), and let the driver choose a layout in Settings › Appearance. Ship what Atlas needs to be useful:
- Home and Work addresses;
- a default maps app;
- hand-off to Google Maps or Waze.

**Architecture:**

- A new stored `HomeStyle` choice (`hero`, `atlas`, `cockpit`) picks the main content of the existing wide and short-landscape Home compositions. Portrait layouts always use Hero.
- **Atlas** adds:
  - a `flutter_map` map card with OpenStreetMap attribution;
  - quick places;
  - a `MapsLauncher` service that opens the chosen maps app through `url_launcher`.
- **Cockpit** adds a `SpeedGauge` `CustomPainter`.

The status bar, rail, media panel and tile area from phase 1 stay shared.

**Tech Stack:** Phase 1's stack, plus the new dependencies `flutter_map`, `latlong2` and `url_launcher`.

**Spec:** [2026-12-12-veltrix-ui-ux-design.md](../specs/2026-12-12-veltrix-ui-ux-design.md), sections 5.1, 5.4 (Appearance, Places, Driving), 5.8 and 7.

**Mockups:** `all-screens.html`:
- #03 Atlas and #04 Cockpit;
- #17 Appearance (layout picker, speed-coloured gauge);
- #18 Driving (default maps app);
- #21 Places;
- #25 Home on a short screen.

**Depends on:** phase 1 being merged. Its names are used as-is:
- `LauncherStatusBar`, `LauncherRail` and `RailEntry`;
- `SettingsGroup`, `SettingsSegment`, `SettingsSwitchRow` and `SettingsNavRow`;
- `MovingLock`, `DrivingStateCubit` and `DayNightCubit`;
- `UiPreferences`, `GeneralSettings.speedSource` and `MyVehicleCubit`.

## Global Constraints

Phase 1's Global Constraints all apply. In addition:

- **The map is never fake.**
  - It shows real tiles (live, or from cache) centred on a real fix.
  - With no fix, or with no tiles, it shows a muted placeholder: "No location yet" or "Map needs internet". It never shows grey empty tiles or a made-up position.
  - The attribution "© OpenStreetMap contributors" is always visible on the map.
- **Tile source.** The tile URL comes from `AppConfig.mapTileUrl` (`--dart-define=MAP_TILE_URL`). It defaults to `https://tile.openstreetmap.org/{z}/{x}/{y}.png` **for development only**. Requests send a `User-Agent` of `VELTRIX/<version> (car launcher)` with no personal data. Before a public release, the owner must pick a tile provider whose terms allow an app (see Open item).
- **Hand-off only.**
  - VELTRIX never draws routes or ETAs. It opens the maps app with the destination or search already filled in.
  - Addresses are sent to the maps app only when the driver taps one.
- **The gauge shows the true speed.**
  - The needle clamps at the scale maximum, but the number is the real speed.
  - With no speed source, the needle rests at 0 in the muted colour and the number shows `—`.
- **Gauge colour comes only from real data.** "Speed-coloured gauge" shows Ion when the speed is steady and amber when accelerating. It is calculated from consecutive real speed readings, never animated for show.
- **Phones always show Hero.**
  - Atlas and Cockpit are available only where `HomeLayout.usesRail` is true (wide and short landscape).
  - On portrait layouts the stored style is kept but Hero is shown, and Appearance says "Phones always use Hero".

## Review Focus

1. **No internet at all.** On first run with no network there is no tile cache. The map card must show the "Map needs internet" placeholder, not a blank grey square. Tested in Task 4: `no tiles shows needs-internet placeholder`.
2. **Addresses with special characters.** Addresses with `&`, `#`, `/`, Sinhala or Tamil text, or line breaks must reach the maps app intact. Tested in Task 3: `encodes addresses with reserved and non-Latin characters`.
3. **The chosen maps app isn't installed.** Waze was chosen but later uninstalled. Expected: fall back to Google Maps, then to the browser, and show a one-line notice. Never fail silently. Tested in Task 3: `falls back when the chosen app is missing`.
4. **Changing layout while moving.** The layout picker is locked while moving, but a style chosen while parked must survive a restart and a theme change. Tested in Task 1: `layout picker is locked while moving` and `style survives restart`.
5. **Speeds beyond the scale.** At 190 km/h on a 180 scale, and at 0.4 km/h of GPS jitter while parked: the needle clamps at 180 and the number reads 190; jitter below 3 km/h shows 0. Tested in Task 5: `clamps needle but shows true number` and `jitter under 3 km/h reads 0`.

---

## File map

| Area | Files |
|---|---|
| Style preference and picker | `lib/shared/models/theme_options.dart` (`HomeStyle`), `app_settings.dart` (`DashboardPreferences.homeStyle`, `UiPreferences.speedColouredGauge`), `settings/presentation/widgets/panes/appearance_pane.dart`, new `widgets/layout_style_card.dart` |
| Places | new `lib/features/places/{domain,data,presentation}/**`, `settings/presentation/widgets/panes/places_pane.dart`, `SettingsGroup.places` |
| Maps hand-off | new `lib/features/navigation/domain/{maps_app.dart,maps_launcher.dart}`, `data/url_maps_launcher.dart`, `GeneralSettings.mapsApp`, `driving_pane.dart`, `AndroidManifest.xml` (`<queries>`), `app_config.dart` (`mapTileUrl`) |
| Map card | new `lib/features/dashboard/presentation/widgets/atlas/{map_card.dart,quick_places.dart,atlas_content.dart}` |
| Gauge and Cockpit | new `lib/features/dashboard/presentation/widgets/cockpit/{speed_gauge.dart,acceleration_tone.dart,cockpit_content.dart}` |
| Home wiring | `home_dashboard_page.dart` (`_WideLayout`, `_CompactLandscapeLayout` choose content by style) |

---

### Task 1: Home style preference and the layout picker (mockup 17)

**Files:**
- Modify: `theme_options.dart`, `app_settings.dart` (then regenerate), `appearance_pane.dart`
- Create: `lib/features/settings/presentation/widgets/layout_style_card.dart`
- Test: `test/features/settings/settings_test.dart`, `test/features/settings/appearance_pane_test.dart`

**Interfaces:**
- Produces:
  - `enum HomeStyle { hero('Hero', 'car first'), atlas('Atlas', 'map first'), cockpit('Cockpit', 'gauge first'); final String label; final String hint; }`
  - In `DashboardPreferences`: `@JsonKey(unknownEnumValue: HomeStyle.hero) @Default(HomeStyle.hero) HomeStyle homeStyle`.
  - In `UiPreferences`: `@Default(true) bool speedColouredGauge`.
  - `LayoutStyleCard({required HomeStyle style, required bool selected, required VoidCallback onTap})`. It is a 210 dp card with a drawn miniature of the layout, as in mockup 17 (`CustomPaint`; no images).
- The persistence call: `DashboardCubit` already saves dashboard preferences. Add `Future<void> setHomeStyle(HomeStyle style)` there.

- [ ] **Step 1: Write the failing tests.**
  - `unknown home style falls back to hero`: `DashboardPreferences.fromJson({'homeStyle': 'galaxy'}).homeStyle` is `HomeStyle.hero`.
  - `style survives restart`: save Atlas, rebuild from the stored JSON, and the result is Atlas.
  - `appearance shows three layout cards with Hero selected by default`.
  - `layout picker is locked while moving`: with `DrivingState(moving: true)`, tapping Cockpit does not change the style.
  - `phones say they always use Hero`: at 390×844 the text `'Phones always use Hero'` is shown.
  - `speed-coloured gauge switch persists`.
- [ ] **Step 2: Run the tests.** Run `flutter test test/features/settings`. Expected: FAIL.
- [ ] **Step 3: Implement.** Add the enum, fields and cubit method, then regenerate: `dart run build_runner build --delete-conflicting-outputs`. In the pane, put the cards under a "Home layout" label and the speed-coloured gauge switch after the accent chips.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS. Run `flutter analyze`. Expected: clean.
- [ ] **Step 5: Commit.** Message: `feat(settings): choose the Home layout (Hero, Atlas, Cockpit)`.

### Task 2: Home and Work places (mockup 21, phase 2 subset)

**Files:**
- Create:
  - `lib/features/places/domain/entities/saved_place.dart`
  - `lib/features/places/domain/repositories/places_repository.dart`
  - `lib/features/places/data/local_places_repository.dart`
  - `lib/features/places/presentation/bloc/places_cubit.dart`
  - `lib/features/settings/presentation/widgets/panes/places_pane.dart`
- Modify: `StorageKeys` (`places = 'places.v1'`, and add it to `preferenceKeys` so Reset clears it), `SettingsGroup` (add `places` after `myVehicle`, path `/settings/places`)
- Test: `test/features/places/places_test.dart`, `test/features/settings/places_pane_test.dart`

**Interfaces:**
- Produces:
  - `enum PlaceSlot { home, work }`
  - `final class SavedPlace extends Equatable { final PlaceSlot slot; final String address; }`. The address is free text exactly as typed, trimmed. There is no geocoding in VELTRIX; the maps app resolves it.
  - `abstract interface class PlacesRepository { Stream<Map<PlaceSlot, SavedPlace>> watch(); Future<Result<void>> save(SavedPlace place); Future<Result<void>> clear(PlaceSlot slot); }`
  - `PlacesCubit` is app-wide, with state `Map<PlaceSlot, SavedPlace>` and the methods `save` and `clear`.
- **The pane** (mockup 21):
  - A Home card and a Work card, each with a SET / NOT SET pill.
  - Change opens a text-field dialog. This is parked only: the editing controls are wrapped in `MovingLock` (phase 1).
  - The privacy line: "Addresses stay on this unit. They're sent to your maps app only when you start a route."
  - Weather place and extra quick places are not in this phase.

- [ ] **Step 1: Write the failing tests.**
  - `saves and watches home`
  - `blank address is rejected`: `save(SavedPlace(home, '   '))` returns a `ValidationFailure`. (Add `ValidationFailure` to `failures.dart` if it doesn't exist.)
  - `corrupt stored places load as empty and log`
  - `reset all settings clears places`
  - `places pane shows set and not-set states`
  - `address editing is locked while moving`
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** Follow the `flutter-local-storage` skill: one JSON map under `places.v1`, and corrupt data falls back to empty.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(places): Home and Work addresses with a Places settings pane`.

### Task 3: Maps app hand-off and default maps app (mockup 18 row)

**Files:**
- Create: `lib/features/navigation/domain/maps_app.dart`, `lib/features/navigation/domain/maps_launcher.dart`, `lib/features/navigation/data/url_maps_launcher.dart`
- Modify:
  - `pubspec.yaml` (`url_launcher`)
  - `AndroidManifest.xml`: in `<queries>`, add intents for `geo`, `google.navigation` and `https` with host `waze.com`, plus the `com.google.android.apps.maps` and `com.waze` packages
  - `app_settings.dart`: `GeneralSettings.mapsApp`, `@Default(MapsApp.googleMaps)`, `unknownEnumValue` googleMaps
  - `driving_pane.dart`: a "Default maps app" row that opens a picker of the installed apps
- Test: `test/features/navigation/maps_launcher_test.dart`, `test/features/settings/driving_pane_test.dart`

**Interfaces:**
- Produces:
  - `enum MapsApp { googleMaps('Google Maps'), waze('Waze') }`
  - `enum NearbyKind { fuel('fuel station'), parking('parking') }`. The string is the search text.
  - `abstract interface class MapsLauncher`:
    - `Future<Set<MapsApp>> installed();`
    - `Future<MapsHandoff> navigateTo(String address, {required MapsApp preferred});`
    - `Future<MapsHandoff> searchNearby(NearbyKind kind, {required MapsApp preferred});`
    - `Future<MapsHandoff> showLocation(double lat, double lng, {required MapsApp preferred});`
  - `enum MapsHandoff { opened, openedFallback, failed }`.
- **URIs** (every value goes through `Uri.encodeComponent`):

  | Action | Google Maps | Waze |
  |---|---|---|
  | Navigate | `google.navigation:q=<address>` | `https://waze.com/ul?q=<address>&navigate=yes` |
  | Nearby | `geo:0,0?q=<kind.search>` | `https://waze.com/ul?q=<kind.search>` |
  | Show location | `geo:<lat>,<lng>?q=<lat>,<lng>` | `https://waze.com/ul?ll=<lat>,<lng>` |
- **Fallback order:** preferred → the other app → web (`https://www.google.com/maps/search/?api=1&query=<encoded>`) → `failed`.
- **Desktop:** desktop has no maps apps installed, so `installed()` returns an empty set, and the launcher opens the web link directly and returns `openedFallback`.

- [ ] **Step 1: Write the failing tests.** Use a fake `launchUrl`/`canLaunchUrl` passed into the constructor: `UrlMapsLauncher({required Future<bool> Function(Uri) launch, required Future<bool> Function(Uri) canLaunch, required PlatformCapabilities platform})`.
  - `navigates with Google Maps`: the launched URI is `google.navigation:q=No.%2024%2C%20Main%20Street`.
  - `encodes addresses with reserved and non-Latin characters`: for `'12 & 14/B #3, කොළඹ\n07'`, the decoded `q` equals the input with the line break replaced by `', '`.
  - `falls back when the chosen app is missing`: with Waze preferred but missing, the result is `openedFallback` and the URI scheme is `google.navigation`.
  - `nothing can open shows failed`.
  - `desktop opens web link`.
  - `driving pane lists only installed maps apps`.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** Register `UrlMapsLauncher` in DI as `MapsLauncher`, using the real `url_launcher` functions.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS. Run `flutter build apk --debug`. Expected: it builds.
- [ ] **Step 5: Commit.** Message: `feat(navigation): hand off to Google Maps or Waze with a default maps app`.

### Task 4: Map card and quick places (mockup 03 parts)

**Files:**
- Create: `lib/features/dashboard/presentation/widgets/atlas/map_card.dart`, `quick_places.dart`
- Modify: `pubspec.yaml` (`flutter_map`, `latlong2`), `app_config.dart` (`final String mapTileUrl;`, read from `--dart-define=MAP_TILE_URL` with the dev default above)
- Test: `test/features/dashboard/atlas_widgets_test.dart`

**Interfaces:**
- Consumes: `TelemetryCubit` (fix), `NetworkRepository` / `DeviceStatusCubit` (phase 1, for online state), `MapsLauncher`, `PlacesCubit`.
- Produces:
  - `MapCard({required VoidCallback onOpenMaps})`:
    - zoom 15, centred on the latest fix, with a "you are here" Ion dot;
    - "© OpenStreetMap contributors" bottom-right;
    - a "Your area · tap for Maps" chip;
    - no pan or zoom gestures, because tapping opens the maps app;
    - follows the fix with a recentre at most every 5 s.
    - **No fix** → the "No location yet" placeholder.
    - **Offline, and tiles fail to load** → the "Map needs internet" placeholder.
    - **Day theme** → the light tiles. **Night theme** → the same tiles with a `ColorFilter` darkening matrix, so night driving isn't glaring.
  - `QuickPlaces({required int columns})`: Home, Work, Fuel and Parking tiles in a 2×2 grid, as in mockup 03.
    - Home/Work when set → `navigateTo(address)`.
    - Home/Work when not set → a "Not set · Tap to set" subtitle; tapping goes to `/settings/places`.
    - Fuel/Parking → `searchNearby`.
    - A failed hand-off shows a SnackBar: "Couldn't open a maps app".

- [ ] **Step 1: Write the failing tests.** Use a fake tile provider that throws, so no network is touched in tests.
  - `no fix shows no-location placeholder`
  - `no tiles shows needs-internet placeholder`
  - `attribution is always visible when the map shows`
  - `tapping the map opens maps at the current fix`: verify `showLocation` is called with the fix's coordinates.
  - `home not set opens places settings`
  - `fuel searches nearby with the default app`
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** Use flutter_map's `TileLayer` with `userAgentPackageName` and the configured URL. Detect tile failure with `errorTileCallback`; if 3 or more tiles fail, show the placeholder.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(home): map card with OSM attribution and quick places`.

### Task 5: Speed gauge (mockup 04 part)

**Files:**
- Create: `lib/features/dashboard/presentation/widgets/cockpit/speed_gauge.dart`, `acceleration_tone.dart`
- Test: `test/features/dashboard/speed_gauge_test.dart`

**Interfaces:**
- Produces:
  - `enum GaugeTone { steady, accelerating }`
  - `class AccelerationTone`
    - Constructor: `({double thresholdMps2 = 1.5, Duration window = const Duration(seconds: 2)})`.
    - Method: `GaugeTone update(double? speedMps, DateTime at)`.
    - It averages acceleration over the window. A `null` speed resets it to `steady`.
  - `SpeedGauge({required double? speedKmh, required UnitSystem units, required bool coloured, required GaugeTone tone, double maxKmh = 180})`.
    - It is a 270° arc with ticks every 20 (km/h) or 10 (mph), and the number centred. The mph scale maximum is 110.
    - Speeds below 3 km/h display as 0, the same parked threshold as `MovingDetector`.
    - It has the Semantics label `'Speed $n $unit'`.
    - It repaints only its `CustomPaint`, through a narrow `BlocSelector` (the `flutter-bloc-discipline` skill on ticking values).

- [ ] **Step 1: Write the failing tests.**
  - `clamps needle but shows true number`: at 190, the painter's needle fraction is 1.0 and the text shows `'190'`.
  - `jitter under 3 km/h reads 0`.
  - `no speed source shows dash and muted needle`.
  - `accelerating after 2 s above 1.5 m/s² turns amber`.
  - `brief spike does not turn amber`.
  - `mph scale tops at 110`.
  - `coloured off keeps the Ion tone`.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** Use theme colours: Ion (`colorScheme.primary`) and the semantic warning colour for amber. Don't hard-code hex values.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(home): speed gauge with real-acceleration colouring`.

### Task 6: Atlas and Cockpit compositions in Home (mockups 03, 04, 25)

**Files:**
- Create: `widgets/atlas/atlas_content.dart`, `widgets/cockpit/cockpit_content.dart`
- Modify: `home_dashboard_page.dart` (`_WideLayout`, `_CompactLandscapeLayout`)
- Test: `test/features/dashboard/home_dashboard_page_test.dart`

**Interfaces:**
- Consumes: `MapCard` and `QuickPlaces` (Task 4); `SpeedGauge` and `AccelerationTone` (Task 5); `VehicleStage`; `HomeMediaPanel`; `TileArea`; `DashboardPreferences.homeStyle`.
- **Atlas, wide** (mockup 03), in three columns:
  - **Left, about 300 dp:** "Where to?" (the phase 1 destination bar), then `QuickPlaces`, then a small speed block ("SPEED · GPS", trip and time).
  - **Centre, flexible:** `MapCard`, with a car card under it showing a small `VehicleStage`, the car name and paint, and "Open in Maps".
  - **Right, the phase 1 side column width:** media and weather.
- **Atlas, short landscape:**
  - left: the map card;
  - centre: quick places in a 2×2 grid;
  - right: the narrow media panel.
  - The speed moves to the status bar centre in place of the clock. Add `LauncherStatusBar(centre: ...)`.
- **Cockpit, wide** (mockup 04):
  - **Top:** the gauge on the left (about 420 dp, chamfered panel), and the car on the right on the turntable, with trip, driving time and temperature under it.
  - **Bottom:** a full-width now-playing strip (art, title, prev, play, next, and progress). There is no tile area in Cockpit.
- **Cockpit, short landscape:** the gauge at about 300 dp, the car and the now-playing strip stacked on the right.
- **Portrait:** always Hero (Global Constraints).

- [ ] **Step 1: Write the failing tests.**
  - `atlas wide shows quick places, map and media`
  - `cockpit wide shows gauge, car and now-playing strip`
  - `atlas and cockpit fit every screen`: loop over `mediaScreens` × the two styles × the three theme modes.
  - `portrait shows hero even when atlas is stored`
  - `cockpit has no tile area`
  - `atlas short landscape shows speed in the status bar`
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** Choose the content by `homeStyle` inside the existing compositions. Keep `HomeLayout` (size class) and `HomeStyle` (user choice) separate.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS. Run `flutter analyze`. Expected: clean.
- [ ] **Step 5: Commit.** Message: `feat(home): Atlas and Cockpit layouts`.

### Task 7: Verification and README

- [ ] **Step 1: Run the analyzer and tests.** Run `dart run build_runner build --delete-conflicting-outputs && flutter analyze && flutter test`. Expected: clean, all pass.
- [ ] **Step 2: Compare with the mockups.** On macOS at 1280×720 and 800×480, compare Atlas and Cockpit with mockups 03, 04 and 25 in both themes. Fix every difference, or list it in the README as a known gap.
- [ ] **Step 3: Check on Android.**
  - Fuel and Parking open the maps app with the search filled in.
  - Home opens navigation to the saved address.
  - Uninstalling Waze falls back to Google Maps.
  - Airplane mode on a fresh install shows "Map needs internet".
- [ ] **Step 4: Update the README.** Add the layouts, the map-tile configuration (`MAP_TILE_URL`), the hand-off rules and the testing table.
- [ ] **Step 5: Commit.** Message: `docs: phase 2 layouts, maps hand-off and tile configuration`.

---

## Open item for the owner (before a public release, not before building)

**Map tiles.** The OpenStreetMap volunteer tile servers don't allow heavy use by distributed apps. Development can use them. A public release needs one of these, set through `MAP_TILE_URL`:
- a commercial or free-tier tile provider, such as MapTiler or Stadia Maps, with an API key;
- your own tile server.

The code doesn't change either way.

## Not in phase 2

- Weather place and extra quick places (Coffee, Hospital).
- Live car motion and the Welcome screen toggles.
- Everything else in phases 3 and later: Apps by category, Documents & Fuel QR, Car health, the Maps "Where to?" screen, Driving mode, Screen saver, Welcome, TPMS and camera, Radio and Phone, Media & start-up, and Status & permissions.
