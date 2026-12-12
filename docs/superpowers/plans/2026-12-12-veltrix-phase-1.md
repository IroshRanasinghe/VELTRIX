# VELTRIX Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Log every subagent dispatch (exact prompt and full reply) in `docs/veltrix-ui-ux/veltrix-ui-ux_agent_log.md`, as the global CLAUDE.md requires.

**Goal:** Ship the first release of the approved VELTRIX design: Home (Hero), Garage, Settings (Appearance, Driving, My vehicle, About), and Status with GPS status. Every screen matches its mockup at 1280×720 and fits every test screen size.

**Architecture:**

- Build on what is already on `dev`:
  - the Hero/media/tile Home (`features/dashboard`);
  - the uncommitted `features/vehicle` module, with code-drawn `VehicleArtwork` and the Garage.
- New cross-screen state is app-wide Cubits in `app.dart`:
  - day/night;
  - device status;
  - driving (moving) state.
- Platform facts (GNSS, Bluetooth adapter) come through two small Kotlin channels, gated by `PlatformCapabilities`.

**Tech Stack:** Flutter, flutter_bloc (Cubits only), get_it + injectable, freezed/json_serializable, go_router, geolocator, battery_plus, and a new `connectivity_plus`. Tests use flutter_test, bloc_test and mocktail.

**Spec:** [docs/superpowers/specs/2026-12-12-veltrix-ui-ux-design.md](../specs/2026-12-12-veltrix-ui-ux-design.md). Mockups are in `.superpowers/mockups/` (see [CLAUDE.md](../../../CLAUDE.md)). Phase 1 screens in `all-screens.html`: **02 Hero, 05 nothing available, 06 Garage, 11 Status, 12 GPS status, 17 Appearance, 18 Driving, 20 My vehicle, 23 About, 24 Locked while moving, 25/26 other sizes** in `all-screens.html`.

## Global Constraints

- **Follow the mockups.** Follow the numbered mockups for every screen you touch (CLAUDE.md rule). The newest mockup wins over the spec text.
- **Screen sizes.** The primary target is 1280×720. Every new page also passes the `mediaScreens` fit matrix in `test/helpers/screens.dart` (no overflow, no exceptions), in all three theme modes.
- **Honest data.** Every value is real, or shows `—`, `NOT SET UP`, `NOT AVAILABLE`, `DENIED` or the DEMO DATA badge. Nothing is simulated.
- **Touch targets** are at least 56 dp (`AppSpacing.minTouchTarget`). Use theme tokens only; no hard-coded colours outside `app/theme`.
- **The moving threshold** is a real speed source above **8 km/h**. Moving ends after the speed has stayed below **3 km/h for 5 s**. With no speed source, nothing is locked.
- **Never ship the four supplied car images** (`assets/cars/*.png`). They match Drive Launcher's renders (spec 6.6). The shipped car art is the code-drawn `VehicleArtwork`.
- **Storage.** Stored settings must keep loading after an upgrade:
  - every new field has a default;
  - unknown enum values fall back;
  - storage keys stay `*.v1` unless a task says otherwise.
- **Builds.** Other platforms keep compiling (macOS, iOS, Windows, Linux) and show unavailable states for Android-only facts.
- **Commits.** Commit after each task (owner's standing rule: commit only when they ask; executing this plan counts as asking for these per-task commits). End commit messages with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Location loss.** GPS is lost mid-drive while Auto day/night is on. Expected: the theme stays on its last decided brightness and does not flip to the clock fallback. Tested in Task 3: `keeps last sun-based brightness when the fix is lost`.
2. **Polar day and night.** In polar day or polar night (no sunrise or sunset), Auto must not crash or flicker; it stays all day or all night. Tested in Task 3: `polar night is always night`.
3. **Stop-start traffic.** Traffic at 2–10 km/h must not toggle the locks on and off every second. Tested in Task 4: `stop-and-go below the hold time stays moving`.
4. **Stored data from the old app.**
   - Stored `mode: "light"` from before this phase must open in daylight, not night.
   - Stored `reduceMotion: true` must become Reduced motion.
   - Tested in Task 2: `migrates stored light mode to always day` and `migrates reduceMotion to reduced`.
5. **The rail on a short 800×480 unit.** The rail has 7 fixed items, plus status-bar pills, on an 800×480 head unit. Expected: nothing overflows, and every item is still at least 56 dp. Tested in Task 9's fit matrix: `rail fits 800x480 with 7 items`.

---

## File map

| Area | Files |
|---|---|
| Car art safety | `pubspec.yaml`, `.gitignore`, `test/app/release_assets_test.dart` |
| Preferences | `lib/shared/models/theme_options.dart`, `lib/features/settings/domain/entities/app_settings.dart` (+ `.g/.freezed`), `lib/features/settings/presentation/bloc/theme_cubit.dart`, new `ui_preferences_cubit.dart`, `general_settings_cubit.dart` |
| Day/night | new `lib/features/settings/domain/services/solar_calculator.dart`, `vehicle_accent.dart`, `lib/features/settings/presentation/bloc/day_night_cubit.dart`, `lib/app/app.dart` |
| Driving state | new `lib/core/driving/moving_detector.dart`, `lib/core/driving/driving_state_cubit.dart`, `lib/shared/components/moving_lock.dart` |
| Settings UI | `lib/features/settings/presentation/settings_routes.dart`, `pages/settings_page.dart` (rewrite), `widgets/settings_shell.dart`, `widgets/panes/{appearance,driving,my_vehicle,about}_pane.dart`, `widgets/settings_rows.dart` |
| Status | new `lib/features/connectivity/**` (domain, data, presentation), `android/app/src/main/kotlin/.../BluetoothStatePlugin.kt`, `GnssStatusPlugin.kt`, `MainActivity.kt` |
| Shell | new `lib/shared/components/launcher_status_bar.dart`, `lib/features/dashboard/presentation/widgets/launcher_navigation.dart` (fixed rail), `lib/app/router/app_routes.dart`, `app_router.dart` |
| Home | `lib/features/dashboard/presentation/pages/home_dashboard_page.dart`, `widgets/hero/hero_panel.dart`, `widgets/hero/hero_header.dart` |
| Garage | `lib/features/vehicle/presentation/**` |

---

### Task 1: Garage fits every screen and matches mockup 06

The in-progress Garage is uncommitted, and `test/features/vehicle/garage_page_test.dart` "fits every screen" fails on 375×667, 844×390 and 800×480.

**Files:**
- Modify: `lib/features/vehicle/presentation/layout/garage_layout.dart`, `pages/garage_page.dart`, `widgets/garage_sections.dart`, `widgets/garage_pickers.dart`
- Test: `test/features/vehicle/garage_page_test.dart`

**Interfaces:**
- Consumes: `GarageCubit`, `VehiclePreview`, `VehicleArtwork` (existing).
- Produces: `GaragePage` unchanged publicly. Later tasks wrap its pickers in `MovingLock` (Task 4), so keep the pickers in one widget, `GaragePickerPanel`, and the stage in another, `GarageStage`.

- [ ] **Step 0: Ask the owner to commit the current uncommitted vehicle work** as its own commit, so this task's diff is reviewable. Don't commit it yourself unasked.
- [ ] **Step 1: Run the failing tests.** Run `flutter test test/features/vehicle/garage_page_test.dart`. Expected: 6 failures under "fits every screen" (small phone, phone landscape, head unit 800x480).
- [ ] **Step 2: Add the mockup-structure tests** to `garage_page_test.dart`:
  - `wide garage shows stage left and picker right at 1280x720`:
    - the stage's `getRect.left` is less than the picker's;
    - the picker is between 460 and 520 wide.
  - `paint swatches are round and at least 56dp`: every finder of `GaragePaintMedallion` has `size.width == size.height` and `width >= 56`.
  - `selected medallion shows ON tag`: `find.text('ON')` finds one widget.
  - `stage shows paint name, model and finish`: shows `'Grey'` (the first compact-palette paint) and `'Gloss'`.
- [ ] **Step 3: Fix the layouts** so all 6 failing sizes and the new tests pass:
  - Short landscape (height < 520): the stage and picker sit side by side; the picker scrolls.
  - Phone: preview, then model selector, then a 4-wide medallion grid, then Save. The column scrolls.
  - The medallion is a `GaragePaintMedallion` widget (a circle showing `VehicleArtwork` in that paint on a radial glow of the paint, with the name under it). It is 90 dp on wide screens and at least 56 dp on short screens. "Custom colour" is the last medallion.
- [ ] **Step 4: Run the tests.** Run `flutter test test/features/vehicle/`. Expected: all pass.
- [ ] **Step 5: Run the analyzer.** Run `flutter analyze`. Expected: `No issues found!`
- [ ] **Step 6: Commit.** Message: `fix(garage): fit every screen and match the Garage mockup`.

### Task 2: Ship-safe car art and preference model

**Files:**
- Modify: `pubspec.yaml` (remove `- assets/cars/`), `.gitignore` (add `assets/cars/`)
- Modify: `lib/shared/models/theme_options.dart`, `lib/features/settings/domain/entities/app_settings.dart`
- Test: `test/app/release_assets_test.dart` (new), `test/features/settings/settings_test.dart`

**Interfaces:**
- Produces, in `theme_options.dart`:
  - `enum DayNightMode { auto('Auto'), followCar('Follow car'), alwaysDay('Always day'), alwaysNight('Always night'); final String label; }`
  - `enum MotionLevel { full('Full'), reduced('Reduced'), off('Off') }`
  - `enum DisplayDensity { comfort('Comfort'), compact('Compact') }`
  - `enum SpeedSource { auto('Auto'), gps('GPS'), carComputer('Car computer') }`
- Produces, in `app_settings.dart`:
  - `ThemePreferences` gains:
    - `@Default(DayNightMode.auto) DayNightMode dayNight`;
    - `@Default(false) bool matchVehicle`.
    - `mode` now means the **night style** (`automotive` or `dark`).
  - `UiPreferences` gains:
    - `@Default(MotionLevel.full) MotionLevel motion`;
    - `@Default(DisplayDensity.comfort) DisplayDensity density`;
    - `@Default(true) bool fullScreen`.
    - `reduceMotion` stays in JSON for old data; add the getter `bool get reducesMotion => motion != MotionLevel.full`.
  - `GeneralSettings` gains `@Default(SpeedSource.auto) SpeedSource speedSource`.

- [ ] **Step 1: Write the failing tests.**

```dart
// test/app/release_assets_test.dart
test('supplied car renders are never bundled', () {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  expect(pubspec.contains('assets/cars/'), isFalse);
});

// settings_test.dart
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
});
test('unknown new enum values fall back', () {
  expect(GeneralSettings.fromJson({'speedSource': 'warp'}).speedSource, SpeedSource.auto);
});
```

- [ ] **Step 2: Run the tests.** Run `flutter test test/app/release_assets_test.dart test/features/settings/settings_test.dart`. Expected: FAIL (fields and enums missing; pubspec still lists `assets/cars/`).
- [ ] **Step 3: Implement the enums and fields.** Migrate with `@JsonKey(readValue: ...)`:
  - **`dayNight`:** if absent and `json['mode'] == 'light'`, return `'alwaysDay'`.
  - **`mode`:** map `'light'` to `'automotive'`.
  - **`motion`:** if absent and `json['reduceMotion'] == true`, return `'reduced'`.

  Then remove `assets/cars/` from pubspec and add it to `.gitignore`. Regenerate with `dart run build_runner build --delete-conflicting-outputs`.
- [ ] **Step 4: Update `AppTheme`, `ThemeCubit` and the old settings page.** Fix every place that treated `AppThemeMode.light` as the stored day choice. `AppTheme.build(mode:, accent:)` keeps its signature; Task 3 decides which mode to pass. Run `flutter analyze`. Expected: no issues.
- [ ] **Step 5: Run the tests.** Run `flutter test`. Expected: the new tests pass. No new failures.
- [ ] **Step 6: Commit.** Message: `feat(settings): day/night, motion, density and speed-source preferences; stop bundling supplied car renders`.

### Task 3: Day/night resolution and Match-my-car accent

**Files:**
- Create: `lib/features/settings/domain/services/solar_calculator.dart`, `lib/features/settings/domain/services/vehicle_accent.dart`, `lib/features/settings/presentation/bloc/day_night_cubit.dart`
- Modify: `lib/app/app.dart` (provide `DayNightCubit`; `MaterialApp.router` uses its result), `lib/core/platform/platform_capabilities.dart` (`bool get canReadCarIllumination => false;`, with a doc comment: no generic Android API; enable per-unit later)
- Test: `test/features/settings/day_night_test.dart`

**Interfaces:**
- Produces, in `solar_calculator.dart`:
  - `sealed class SunEvents { bool isDaylightAt(DateTime utc); }`
  - The cases are `SunCycle(DateTime sunriseUtc, DateTime sunsetUtc)`, `PolarDay()` and `PolarNight()`.
  - `SunEvents sunEventsFor({required double latitude, required double longitude, required DateTime dateUtc})`.
  - Use the NOAA sunrise equation with zenith 90.833°.
- Produces, in `vehicle_accent.dart`: `int? vehicleAccentArgb(int paintArgb)`.
  - It returns `null` when the HSL saturation is below 0.25, or the lightness is above 0.85 or below 0.15. Otherwise it returns `paintArgb`.
- Produces, in `day_night_cubit.dart`:
  - `enum DayNightBasis { sun, clockFallback, carSignalUnavailable, fixed }`
  - `final class DayNightState extends Equatable { final bool isDay; final DayNightBasis basis; final DateTime? nextChange; }`
  - `class DayNightCubit extends Cubit<DayNightState>`
    - Constructor: `(ThemeCubit theme, LocationRepository location, PlatformCapabilities platform, {DateTime Function() now})`.
    - Method: `Future<void> start()`. Ticks each minute and recalculates on preference or location change.
- **Behaviour:**
  - `alwaysDay` / `alwaysNight` → `fixed`.
  - `auto` with a known fix → `sun`.
  - `auto` with no fix ever → `clockFallback`, with day from 06:00 to 18:00 local time.
  - `followCar` while `!canReadCarIllumination` → behaves like `auto`, with basis `carSignalUnavailable`. The Appearance pane shows "Not available on this unit — using sunset and sunrise".
  - Losing a fix keeps the last sun-based decision.

- [ ] **Step 1: Write the failing tests.**

```dart
test('London midsummer sunrise and sunset', () {
  final e = sunEventsFor(latitude: 51.5074, longitude: -0.1278, dateUtc: DateTime.utc(2026, 6, 21)) as SunCycle;
  expect(e.sunriseUtc.difference(DateTime.utc(2026, 6, 21, 3, 43)).inMinutes.abs(), lessThanOrEqualTo(5));
  expect(e.sunsetUtc.difference(DateTime.utc(2026, 6, 21, 20, 21)).inMinutes.abs(), lessThanOrEqualTo(5));
});
test('polar night is always night', () {
  final e = sunEventsFor(latitude: 69.65, longitude: 18.96, dateUtc: DateTime.utc(2026, 12, 12));
  expect(e, isA<PolarNight>());
  expect(e.isDaylightAt(DateTime.utc(2026, 12, 12, 12)), isFalse);
});
test('grey paint falls back to Ion', () => expect(vehicleAccentArgb(0xFF80858C), isNull));
test('red paint becomes the accent', () => expect(vehicleAccentArgb(0xFFC8151E), 0xFFC8151E));
blocTest('auto with no fix uses 6–18 clock fallback', ... expect basis clockFallback, isDay true at 12:00 local);
blocTest('keeps last sun-based brightness when the fix is lost', ... fix at night → isDay false; location stream errors → still false, basis sun);
blocTest('follow car falls back to sun and says why', ... basis carSignalUnavailable);
```

- [ ] **Step 2: Run the tests.** Run `flutter test test/features/settings/day_night_test.dart`. Expected: FAIL (undefined).
- [ ] **Step 3: Implement the services and `DayNightCubit`.** Wire them in `app.dart`:
  - Day → `AppThemeMode.light`; night → `prefs.mode`.
  - Accent → `vehicleAccentArgb(paint)` when `matchVehicle` is on and a vehicle is saved (from `MyVehicleCubit`); otherwise `prefs.accent`.
  - Register the cubit with `@injectable`. Follow the `flutter-di-bootstrap` skill.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS. Then run `flutter analyze`. Expected: clean.
- [ ] **Step 5: Commit.** Message: `feat(theme): auto day/night from sun times and match-my-car accent`.

### Task 4: Moving detection and the lock component

**Files:**
- Create: `lib/core/driving/moving_detector.dart`, `lib/core/driving/driving_state_cubit.dart`, `lib/shared/components/moving_lock.dart`
- Modify: `lib/app/app.dart` (provide `DrivingStateCubit` app-wide), `lib/features/vehicle/presentation/pages/garage_page.dart` (wrap `GaragePickerPanel` in `MovingLock`)
- Test: `test/core/driving/moving_detector_test.dart`, `test/features/vehicle/garage_page_test.dart`

**Interfaces:**
- Produces, in `moving_detector.dart`:
  - `class MovingDetector`
    - Constructor: `({double startKmh = 8, double stopKmh = 3, Duration stopHold = const Duration(seconds: 5)})`.
    - `bool get isMoving;`
    - `bool update(double? speedKmh, DateTime at)`. Returns `isMoving`. `null` speed means no source, which forces `false`.
- Produces, in `driving_state_cubit.dart`:
  - `final class DrivingState { final bool moving; final double? speedKmh; final bool hasSpeedSource; }`
  - `DrivingStateCubit(LocationRepository)`, with `start()`. Speed comes from `LocationFix.speedMps`, using the source in `GeneralSettings.speedSource`. Car computer isn't available yet, so treat it as GPS.
- Produces, in `moving_lock.dart`: `MovingLock({required Widget child, required String reason, bool viewOnly = false})`.
  - While moving, it dims the child to 45% opacity, absorbs pointers (unless `viewOnly`), and overlays a lock icon.
  - It exposes Semantics: `'Locked while driving. $reason'`.

- [ ] **Step 1: Write the failing tests.**

```dart
test('starts moving above 8 km/h', () { final d = MovingDetector(); expect(d.update(9, t0), isTrue); });
test('stays parked at 7 km/h', () { expect(MovingDetector().update(7, t0), isFalse); });
test('stop-and-go below the hold time stays moving', () {
  final d = MovingDetector()..update(20, t0);
  d.update(2, t0.add(const Duration(seconds: 1)));
  expect(d.update(6, t0.add(const Duration(seconds: 4))), isTrue);
  expect(d.update(2, t0.add(const Duration(seconds: 5))), isTrue);
});
test('stops after 5 s below 3 km/h', () {
  final d = MovingDetector()..update(20, t0)..update(1, t0.add(const Duration(seconds: 1)));
  expect(d.update(1, t0.add(const Duration(seconds: 6))), isFalse);
});
test('no speed source never locks', () { final d = MovingDetector()..update(20, t0); expect(d.update(null, t0), isFalse); });
testWidgets('garage pickers are locked while moving', ... DrivingState(moving: true) → tap on a medallion does not change GarageCubit.state.draft.paintId; find.bySemanticsLabel(RegExp('Locked while driving')) findsOneWidget);
```

- [ ] **Step 2: Run the tests.** Run `flutter test test/core/driving test/features/vehicle`. Expected: FAIL.
- [ ] **Step 3: Implement the detector, cubit and `MovingLock`.** Wrap the Garage pickers in `MovingLock`.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(driving): moving detection with hysteresis; lock Garage while moving`.

### Task 5: Settings shell and routes (mockups 17–24)

**Files:**
- Create: `lib/features/settings/presentation/settings_routes.dart`, `widgets/settings_shell.dart`, `widgets/settings_rows.dart`
- Modify: `pages/settings_page.dart` (rewrite), `lib/app/router/app_router.dart`, `app_routes.dart`
- Test: `test/features/settings/settings_page_test.dart` (new)

**Interfaces:**
- Produces:
  - `enum SettingsGroup { appearance, driving, myVehicle, about }`, with `label`, `IconData icon` and `String path` (`/settings/appearance` and so on).
  - `SettingsPage({SettingsGroup? group})`:
    - **Wide** (rail layouts): a group list about 270 dp wide, next to the selected pane. Defaults to `appearance`.
    - **Portrait:** the list, and each group pushes its own path.
- Row widgets in `settings_rows.dart`, shared by every pane:
  - `SettingsSwitchRow(title, subtitle, value, onChanged)`
  - `SettingsNavRow(title, subtitle, trailing?, onTap)`
  - `SettingsSegment<T>(label, values, selected, labelOf, onChanged, disabled: Set<T>, disabledReason)`
  - `StatusPill(text, tone: PillTone.{ok,warn,error,neutral})`
- Produces: `MovingBanner()`. It shows mockup 24's banner when `DrivingStateCubit.state.moving` is true, with the live speed.

- [ ] **Step 1: Write the failing tests.**
  - `wide settings shows group list and Appearance pane at 1280x720`
  - `tapping Driving shows the driving pane and updates the URL to /settings/driving`
  - `phone shows list then pushes a group`
  - `settings fits every screen`: loop over `mediaScreens` × 3 theme modes; expect `tester.takeException()` to be `isNull`.
  - `moving shows the lock banner`
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement the shell, routes and rows.** Panes can be empty placeholders until Tasks 6–8. Remove the `customization` placeholder route, because customization folds into Appearance.
- [ ] **Step 4: Run the tests.** Run `flutter test test/features/settings test/app/router`. Expected: PASS. Update router tests for the new paths.
- [ ] **Step 5: Commit.** Message: `feat(settings): two-pane settings shell with grouped routes`.

### Task 6: Appearance and Driving panes (mockups 17, 18)

**Files:**
- Create: `widgets/panes/appearance_pane.dart`, `widgets/panes/driving_pane.dart`, `presentation/bloc/ui_preferences_cubit.dart`, `presentation/bloc/general_settings_cubit.dart`
- Modify: `theme_cubit.dart` (add `setDayNight`, `setMatchVehicle`), `lib/app/app.dart` (apply `fullScreen` with `SystemChrome.setEnabledSystemUIMode(immersiveSticky)` when on, `edgeToEdge` when off; apply `motion` to `MediaQuery.disableAnimations`)
- Test: `test/features/settings/appearance_pane_test.dart`, `driving_pane_test.dart`

**Interfaces:**
- Consumes: `SettingsSegment`, `SettingsSwitchRow` (Task 5); `DayNightCubit`, `vehicleAccentArgb` (Task 3).
- Produces:
  - `UiPreferencesCubit`: `setMotion`, `setDensity`, `setFullScreen`.
  - `GeneralSettingsCubit`: `setUnits`, `setSpeedSource`.
  - Both use the `ThemeCubit._update` pattern: save via `SettingsRepository`, then emit.
- **Appearance content** (mockup 17, phase 1 subset):
  - **Day/night:** the 4-option segment, each with a subtitle. The Follow-car subtitle shows the fallback text from Task 3 when unavailable.
  - **Style:** Midnight or Graphite.
  - **Accent chips:** "Match my car" first, then the 8 accents. Under "Match my car", show `'Your paint ($name) is too neutral to use as an accent, so Ion is used.'` when `vehicleAccentArgb` returns `null`.
  - **Full screen** switch.
  - **Not in phase 1:** the Home layout picker, the speed-coloured gauge, live car motion and the welcome screen.
- **Driving content** (mockup 18, phase 1 subset):
  - **Units.**
  - **Speedometer source:** Auto / Car computer / GPS. Car computer is disabled, with the reason "Needs an OBD-II adapter".
  - **Density.**
  - **Motion.**

- [ ] **Step 1: Write the failing tests.**
  - `choosing Always day switches the app to the day theme`: `Theme.of(context).brightness == Brightness.light`.
  - `match my car with grey paint explains the Ion fallback`.
  - `match my car with red paint recolours primary`: `Theme.of(context).colorScheme.primary == const Color(0xFFC8151E)`.
  - `car computer speed source is disabled with reason`.
  - `motion Off disables animations`: `MediaQuery.of(ctx).disableAnimations` is true.
  - `choices persist`: verify `saveTheme` / `saveUi` / `saveGeneral` were called with the new values on the mock repository.
  - `controls are locked while moving`: with `DrivingState(moving: true)`, tapping "Always day" does not call `saveTheme`. Every control row in both panes is wrapped in `MovingLock` (Task 4).
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement the panes and cubits** to match mockups 17 and 18 within this subset.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(settings): Appearance and Driving panes`.

### Task 7: My vehicle and About panes (mockups 20, 23)

**Files:**
- Create: `widgets/panes/my_vehicle_pane.dart`, `widgets/panes/about_pane.dart`
- Modify: `lib/core/constants/app_constants.dart` (add `static const appVersion = '1.0.0';` and `buildNumber = 100`, kept in step with pubspec. Add a test that compares them.)
- Test: `test/features/settings/my_vehicle_pane_test.dart`, `about_pane_test.dart`

**Interfaces:**
- Consumes: `MyVehicleCubit`, `VehiclePreview`, `SettingsRepository.reset()`, `VehicleProfileRepository.clear()`.
- **My vehicle** (mockup 20, phase 1 subset):
  - A chamfered car card: `VehiclePreview`, the make, model and years, and "paint · finish".
  - **Open Garage** goes to `FeatureDestination.vehicle.path`.
  - With no vehicle saved, the card shows "Set up your car" and Open Garage.
  - Not in phase 1: the OBD, TPMS, camera and reminders rows.
- **About** (mockup 23):
  - the wordmark, then "Version 1.0.0 (build 100)";
  - Open-source licences, which calls `showLicensePage`;
  - Privacy, a sheet with the "stored on this unit" list from mockup 22;
  - **Reset all settings…**: a confirmation dialog with a "Also forget my car" checkbox, off by default. Confirm calls `reset()`, and `clear()` too if the box is ticked.
  - "Check for updates" and "Send feedback" are not in phase 1.

- [ ] **Step 1: Write the failing tests.**
  - `my vehicle card shows saved car and opens garage`
  - `no vehicle shows set-up prompt`
  - `reset asks for confirmation and keeps the car by default`: verify `reset()` was called once and `clear()` never.
  - `reset with forget-car also clears the vehicle`
  - `version matches pubspec`: parse `version:` from pubspec and compare it with `AppConstants`.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement both panes.**
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(settings): My vehicle and About panes`.

### Task 8: Device status and GPS status (mockups 11, 12)

**Files:**
- Create:
  - `lib/features/connectivity/domain/entities/source_status.dart`
  - `lib/features/connectivity/domain/entities/satellite_signal.dart`
  - `lib/features/connectivity/domain/repositories/{network_repository,bluetooth_repository,gnss_repository}.dart`
  - `lib/features/connectivity/data/{connectivity_plus_network_repository,platform_bluetooth_repository,platform_gnss_repository}.dart`
  - `lib/features/connectivity/presentation/bloc/{device_status_cubit,gps_status_cubit}.dart`
  - `lib/features/connectivity/presentation/pages/{status_page,gps_status_page}.dart`
  - `lib/features/connectivity/presentation/connectivity_routes.dart`
  - Android: `BluetoothStatePlugin.kt`, `GnssStatusPlugin.kt`
- Modify: `pubspec.yaml` (add `connectivity_plus`), `platform_capabilities.dart` (`canReadGnssStatus => isAndroid`, `canReadBluetoothState => isAndroid`), `MainActivity.kt` (register the plugins), `AndroidManifest.xml` (`BLUETOOTH` with `maxSdkVersion="30"`), `app_router.dart` (replace the connectivity placeholder)
- Test: `test/features/connectivity/{device_status_test,gps_status_test,connectivity_platform_test,status_page_test}.dart`

**Interfaces:**
- Produces:
  - `enum StatusSource { gps, compass, bluetooth, network, obd, power }`
  - `enum SourceState { live, degraded, offline, notSetUp, denied, unavailable }`
  - `final class SourceStatus { StatusSource source; SourceState state; String headline; String? detail; String? reason; }`
  - `final class SatelliteSignal { int svid; String constellation; double cn0; bool usedInFix; }`
  - `abstract interface class GnssRepository { Stream<List<SatelliteSignal>> watch(); }`
    - EventChannel `com.iroshana.veltrix/gnss`, with payload `[{svid, constellation, cn0, used}]`, from `LocationManager.registerGnssStatusCallback`.
  - `abstract interface class BluetoothRepository { Stream<bool?> adapterEnabled(); }`
    - EventChannel `com.iroshana.veltrix/bluetooth`, from `ACTION_STATE_CHANGED`. `null` means unavailable.
  - `abstract interface class NetworkRepository { Stream<NetworkKind> watch(); }`, with `enum NetworkKind { wifi, mobile, none }`.
  - `DeviceStatusCubit`: app-wide, used by both the Status page and the status bar (Task 9).
    - Constructor: `(LocationRepository, PowerRepository, NetworkRepository, BluetoothRepository, GnssRepository, PlatformCapabilities)`.
    - State: `DeviceStatusState { List<SourceStatus> sources; int? satellitesUsed; int availableCount; }`.
  - `GpsStatusCubit(GnssRepository, LocationRepository)`, with state `{List<SatelliteSignal> satellites; double? accuracyM; DateTime? lastFix; bool supported}`.
- **Rules** (spec section 7):
  - OBD is always `notSetUp` in phase 1.
  - Network `none` → `offline`, with reason "Weather and radio are paused."
  - Location denied → `denied`, with a "Location settings" action.
  - Unsupported platform → `unavailable`, "Not available on this device".
  - The GPS page shows "Not available on this device" in place of the chart when `!canReadGnssStatus`.
  - The GPS page has **no** "Restart GPS" button; it can't be done honestly.

- [ ] **Step 1: Write the failing tests.**
  - `obd is not set up`
  - `no network shows offline with reason`
  - `location denied shows denied`
  - `available count counts live sources only`
  - `bluetooth unavailable on desktop`
  - `gnss payload parses and ignores malformed entries`: the channel test uses `TestDefaultBinaryMessenger`, following the existing `media_platform_test.dart` pattern.
  - `gps page shows unavailable chart on non-Android`
  - `status page fits every screen`
  - `gps status page fits every screen`
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement the domain, data, Kotlin plugins, cubits and pages** to match mockups 11 and 12. Follow the `flutter-platform-channels` skill: share one native listener per channel with `SharedLatestStream`.
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS. Run `flutter build apk --debug`. Expected: it builds. Run `flutter build macos --debug`. Expected: it builds.
- [ ] **Step 5: Commit.** Message: `feat(status): device status and GPS status with Android GNSS and Bluetooth channels`.

### Task 9: Status bar and fixed rail

**Files:**
- Create: `lib/shared/components/launcher_status_bar.dart`
- Modify: `lib/features/dashboard/presentation/widgets/launcher_navigation.dart`, `lib/app/router/app_routes.dart` (add `FeatureDestination.phone('/phone', 'Phone', …)` and `radio('/radio', 'Radio', …)` as placeholders), `home_dashboard_page.dart` (`_rail`, `_BottomBar`)
- Test: `test/shared/launcher_status_bar_test.dart`, `test/features/dashboard/home_dashboard_page_test.dart`

**Interfaces:**
- Consumes: `DeviceStatusCubit`, `DayNightCubit`, the existing `VolumeCubit` and `MyVehicleCubit`.
- Produces:
  - `LauncherStatusBar({required bool compact})`. It is 64 dp tall (48 dp when compact). Contents:
    - **Left:** the VELTRIX mark, the car name (or "VELTRIX" when no car is saved) and the date.
    - **Centre:** the clock, honouring `use24HourClock`.
    - **Right**, as pills:

      | Pill | Opens |
      |---|---|
      | Bluetooth | `/connectivity` |
      | Network | `/connectivity` |
      | GPS (`◎ n` satellites, or `—`) | `/connectivity/gps` |
      | Volume (shown only when `canControlMediaSessions`) | — |
      | Day/night (`☾ Auto`, `☀ Day` and so on) | `/settings/appearance` |
  - `LauncherRail` becomes fixed: `enum RailEntry { home, maps, music, phone, radio, apps, settings }`.
    - Maps opens `/navigation`, Music `/media`, Phone `/phone`, Radio `/radio`, Apps `/apps`, Settings `/settings`.
    - Remove `dock`, `onCustomize`, `resolveDock` and the dock sheet. `DashboardPreferences.dock` stays in storage, unused; add a doc comment saying so.
  - The phone `_BottomBar` has Home, Maps, Music, Apps and Settings.

- [ ] **Step 1: Write and update the tests.**
  - `status bar shows car name, clock and pills`
  - `GPS pill opens GPS status`
  - `no fix shows dash in GPS pill`
  - `rail has the 7 fixed entries in order`
  - `rail fits 800x480 with 7 items`: every rail item's height is at least 56 and there is no exception.
  - `bottom bar has 5 entries on phones`
  - Delete the dock-customisation tests and say so in the commit message.
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(shell): status bar and fixed rail per the approved IA; drop rail pinning`.

### Task 10: Home Hero matches mockups 02 and 05

**Files:**
- Modify: `home_dashboard_page.dart` (`_WideLayout`, `_CompactLandscapeLayout` put `LauncherStatusBar` above the rail and content), `widgets/hero/hero_panel.dart`, `hero_header.dart`
- Test: `test/features/dashboard/home_dashboard_page_test.dart`

**Interfaces:**
- Consumes: `LauncherStatusBar` (Task 9), `VehicleStage` (existing; tapping opens the Garage).
- **Layout:**
  - **Landscape:** the greeting, clock and weather leave the hero; the clock and date move to the status bar.
  - **The hero's top row:** "SPEED · GPS" with the number and unit on the left; Trip, Driving and Heading on the right.
  - **Under the top row:** the car on the turntable, then "Where to?" with Home and Work chips.
  - **The right column:** media, then weather, then the tile area.
  - **Portrait layouts** keep `HeroHeader`.
- **Honest states** (mockup 05):
  - No fix → a muted `—` and the chip "No GPS fix · Check status ›", which opens `/connectivity`. Trip and Heading show `—`.
  - Nothing playing → "Nothing playing" + "Open <preferred app>", with no transport controls.
  - Weather offline → "Weather paused", with the last update time.

- [ ] **Step 1: Write the failing tests.**
  - `wide home shows status bar above hero`: the status bar's `getRect.bottom` is at or above the hero's `top`.
  - `hero top row shows speed, trip, driving and heading`
  - `no fix shows dash and check-status chip that opens status`
  - `nothing playing hides transport controls`
  - `tapping the car opens the garage`
  - `home fits every screen` (keep the existing matrix).
- [ ] **Step 2: Run the tests.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the tests.** Run `flutter test`. Expected: PASS.
- [ ] **Step 5: Commit.** Message: `feat(home): Hero layout with status bar and honest empty states`.

### Task 11: Verification against the mockups, and README

**Files:**
- Modify: `README.md` (behaviour tables: day/night, moving locks, status sources, testing table)
- Test: none new

- [ ] **Step 1: Run the analyzer and tests.** Run `dart run build_runner build --delete-conflicting-outputs && flutter analyze && flutter test`. Expected: no issues, all tests pass.
- [ ] **Step 2: Check the screens by eye.** Run `flutter run -d macos`, sized to 1280×720, 800×480 and 390×844. Compare each phase-1 screen with its numbered mockup in `all-screens.html`. List every visible difference, and fix it or record it as a known gap in the README.
- [ ] **Step 3: Check on Android.** On an Android device or emulator:
  - the GPS satellites chart is live;
  - the Bluetooth pill follows the adapter switch;
  - airplane mode shows Network `OFFLINE`;
  - full screen hides the system bars.
- [ ] **Step 4: Confirm the release build.** Run `flutter build apk --release`, then `unzip -l build/app/outputs/flutter-apk/app-release.apk | grep -c 'assets/cars'`. Expected: `0`.
- [ ] **Step 5: Commit.** Message: `docs: phase 1 behaviour and test tables`.

---

## Not in phase 1 (spec section 10, later phases)

- Atlas and Cockpit layouts, and the layout picker.
- The Apps categories, the Navigation hand-off screen, and Radio/Phone beyond placeholders.
- Documents and Fuel QR, Car health (OBD), TPMS and the camera app.
- Driving mode, Screen saver and Welcome.
- Settings groups: Media & start-up, Places, and Status & permissions.
- The reminder badge and camera pill in the status bar.
