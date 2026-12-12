# VELTRIX — Automotive Car Launcher

A premium automotive launcher built with Flutter. The repository contains the foundation (architecture, theme system, responsive system, networking, storage, DI, routing and tests) and the **Home Dashboard**. The other launcher modules (media, navigation, OBD2, voice, …) are not built yet; each has a placeholder route.

- **App ID / bundle ID:** `com.iroshana.veltrix` (Android, iOS, macOS, Linux)
- **Flutter:** 3.41 stable · **Dart:** 3.11

## Technology stack

| Concern | Package |
|---|---|
| State management | `flutter_bloc` / `bloc` (Cubits), `equatable` |
| Networking | `dio`, `pretty_dio_logger` (debug only) |
| Navigation | `go_router` |
| Dependency injection | `get_it` + `injectable` (code generated) |
| Preferences | `shared_preferences` (`SharedPreferencesWithCache`) |
| Sensitive data | `flutter_secure_storage` |
| Models | `freezed`, `json_serializable` |
| Logging | `logger` |
| Testing | `flutter_test`, `bloc_test`, `mocktail` |

## Architecture

Feature-first Clean Architecture. Dependencies point inward: `presentation → domain ← data`.

```
features/<name>/
├── data/          datasources (I/O), models (DTOs), repositories (implementations)
├── domain/        entities, repository interfaces, use cases (pure Dart)
└── presentation/  bloc (Cubits), pages, widgets
```

Cross-cutting rules:

- **Errors:** data sources throw `AppException`. Repositories return `Result<T>` (`Success` / `Failed(Failure)`). No Dio, platform or storage type leaves the data layer.
- **Network:** every remote call goes through `ApiClient`, which returns `Result<T>`. If `API_BASE_URL` is unset, calls fail fast with `ConfigurationFailure`, so the app runs without a backend.
- **DI:** classes are annotated with `@injectable` or `@lazySingleton`. Only the composition root (bootstrap, route builders) calls `getIt`. Everything else uses constructor injection.
- **Platform code:** only `core/platform/PlatformCapabilities` inspects the platform, and it uses `defaultTargetPlatform`, not `dart:io`. Features check capabilities, so unsupported features degrade instead of breaking builds.

### Decisions where the structure differs from the brief

| Change | Reason |
|---|---|
| `features/startup/` added | The initial loading route needs its own Cubit and page, and it isn't one of the listed modules. |
| `app/lifecycle/` and `core/platform/` added | They keep lifecycle and platform checks in one place each, instead of spreading them across features. |
| Settings entities are `freezed` + JSON directly, with no separate DTOs | These preferences are local-only and the app owns their format, so a DTO copy would duplicate every field. Add DTOs in `data/models/` when a remote API shape differs. |
| No use-case classes for settings | Use cases would only pass calls through to the repository. Add them when there's real business logic. |
| Theme enums live in `shared/models/` | `AppThemeMode` and `AccentColorOption` are used by both the settings domain and the theme layer, and they must not import Flutter. |
| Modules not built yet are empty folders | Each one gets the `data/domain/presentation` layout when it's implemented. |
| Dashboard layout model lives in `shared/models/dashboard_layout.dart` | The settings domain persists it, so it can't live inside the dashboard feature without a cross-feature import. |
| Location, power and media-session repositories live in the dashboard feature for now | The dashboard is their only consumer. Move them to their own feature (or `core/`) when navigation, vehicle or media need them. |
| Weather uses its own Dio (`createPublicApiDio`), not `ApiClient` | `ApiClient` targets the app's backend and adds the auth token. A third-party API must never receive that token. |

## Folder structure

```
lib/
├── main.dart                     → bootstrap()
├── app/
│   ├── app.dart                  root widget (theme + router)
│   ├── bootstrap.dart            init order, global error handlers
│   ├── app_bloc_observer.dart
│   ├── fatal_error_app.dart      shown if DI fails
│   ├── config/app_config.dart    env, base URL, timeouts (from --dart-define)
│   ├── lifecycle/                AppLifecycleObserver
│   ├── router/                   app_routes.dart (paths, FeatureDestination), app_router.dart
│   └── theme/                    tokens, colors, typography, component styles, AppTheme
├── core/
│   ├── constants/                app + storage keys
│   ├── di/                       injection.dart, register_module.dart, injection.config.dart (generated)
│   ├── errors/                   Failure hierarchy, AppException
│   ├── extensions/               BuildContext helpers
│   ├── network/                  dio_factory, ApiClient, AuthInterceptor, error mapper, token provider
│   ├── platform/                 PlatformCapabilities
│   ├── responsive/               breakpoints, ScreenInfo, ResponsiveValue, layout widgets
│   ├── storage/                  KeyValueStore, SecureStore + implementations
│   └── utils/                    Result, AppLogger
├── shared/
│   ├── components/               FeatureTile, VeltrixWordmark
│   ├── models/                   theme options, dashboard layout
│   └── widgets/                  PlaceholderPage, ScreenInfoPanel
└── features/
    ├── startup/                  initialization screen + StartupCubit
    ├── settings/                 preferences (data/domain/presentation), ThemeCubit, settings page
    ├── dashboard/                Home Dashboard (see below)
    └── media, navigation, connectivity, vehicle, apps, customization,
        voice_assistant, driving_mode, screen_saver   (empty, to be built)
assets/  images/ icons/ fonts/ wallpapers/
config/  env.example.json
```

## Home Dashboard

The entry route (`/`). Every widget runs on real data where the platform provides it, and says plainly when it can't.

| Widget | Data source | Without data |
|---|---|---|
| Clock & date | System clock. The timer wakes at the next minute/second boundary instead of polling. Tap toggles 12/24-hour. | — |
| Speedometer | GPS ground speed (`geolocator`). Derived from consecutive fixes when the platform reports no speed. Tap opens Driving Mode. | Shows why (“Tap to allow location”, “Location off”, …). Tap fixes it: asks again or opens system settings. |
| Compass | GPS course while moving. A magnetometer is unreliable inside a steel car body. The last heading is kept while stopped. | “Drive to show heading” |
| Weather | [Open-Meteo](https://open-meteo.com) (free, no key) at the vehicle's position. Coordinates are rounded to about 1 km before they leave the device. Refreshes every 15 min or after 10 km. | Last known report; otherwise “Needs location” or “Tap to retry” |
| Trip | Trip computer built from GPS fixes: distance, drive time, average and top speed. Rejects inaccurate fixes, jitter while parked, and jumps. Resettable. | Zeros |
| Battery | **Vehicle** 12 V voltage with health bands, once a vehicle data link exists. Until then the **device** battery (`battery_plus`), clearly labelled “Device battery”. | “No battery data” (most desktops) |
| Music | The active media session. Controls appear only while something plays. | “Nothing playing · Tap to open Media” |
| Navigation | Opens the navigation module. | — |
| Favorites | Large shortcuts to modules. Users choose and order them. | — |

Hardware integrations that belong to later modules sit behind interfaces, so those modules can plug in without touching the dashboard:

- `PowerRepository.vehicleVoltage()` returns `null` until the **vehicle** module (OBD2) provides bus voltage.
- `MediaSessionRepository` is bound to `IdleMediaSessionRepository` until the **media** module reads Android `MediaSessionManager`.
- Favorites store `module:<name>` ids. Installed-app ids (package names) can be added once the **apps** module can launch them; unknown ids are skipped.

### Customization

Tap **Customize** (or long-press any widget):

- **Move**: hold a widget briefly and drop it on another.
- **Resize**: cycles through the sizes that widget supports (small 1×1, wide 2×1, tall 1×2, large 2×2).
- **Remove** / **Add**: hidden widgets come back from the *Add* sheet.
- **Favorites**: the pencil on the Favorites widget picks and orders shortcuts.
- **Reset**: restores the default layout, after a confirmation. Back exits edit mode.

The layout is saved in `DashboardPreferences.layout` (`null` = default). Every change applies at once and is then persisted. If saving fails, the change stays for the session and a snackbar says so.

### Layout engine

- `packGrid` (domain, pure Dart) packs widgets densely in order: small widgets fill holes next to larger ones.
- `DashboardGridMetrics` picks **2 columns** on phones, **6** on wide landscape spaces (≈2:1 head units, laptops, desktops) and **4** otherwise. Landscape screens fit every row on one screen when rows can stay at least 84 px tall, so the driver never scrolls. Portrait screens scroll with near-square cells.
- The default layout depends on the column count, so it fills both 4- and 6-column grids without gaps. The first edit saves exactly the layout on screen.
- Tiles are absolutely positioned and animate to their new place on reorder, resize and rotation. Cards adapt to their **actual pixel size**, not their grid size, so they still fit when rows shrink on short head units. Motion is skipped when the OS asks for reduced motion.

### Permissions

| Platform | Added |
|---|---|
| Android | `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` |
| iOS | `NSLocationWhenInUseUsageDescription` |
| macOS | `NSLocationUsageDescription` and `NSLocationWhenInUseUsageDescription`, plus the `com.apple.security.personal-information.location` entitlement (Debug and Release) |

The dashboard asks for location permission when it first opens. When the app returns to the foreground it checks again, so a permission granted in system settings takes effect without a restart.

## Responsive system

Width classes follow Material 3: compact < 600, medium < 840, expanded < 1200, large < 1600, extraLarge ≥ 1600. Height is classified separately, because head units are often wide but short (for example 1280×480 or 1024×600).

- `ScreenInfo` provides the size class, orientation, aspect ratio, `isUltraWide`, `isShortLandscape`, `pageGutter`, `maxContentWidth` and `gridColumns()`.
- `ResponsiveBuilder` measures the **parent constraints**, so layouts adapt inside split views and panes.
- `ResponsiveLayout` builds a different layout for each class. `ResponsiveValue<T>` resolves values with a mobile-first fallback.
- `ResponsiveContent` sets an adaptive gutter and caps content width, so 24"/32" monitors don't stretch the phone layout.

## Theme system

`AppTheme.build(mode:, accent:)` supports three modes: **Automotive** (the default near-black theme), **Dark** and **Light**. There are 8 accent colors. On light surfaces the theme uses a contrast-safe tone of the accent instead of the raw color.

Design tokens are in `app_tokens.dart`: `AppSpacing` (4-pt scale, 56 dp minimum touch target), `AppRadius` and `AppDurations`. Component themes for buttons, cards, inputs, list tiles, dialogs and snackbars are defined centrally. Named variants are in `AppButtonStyles`, `AppCardStyles` and `AppInputStyles`. Extra colors such as success, warning, danger and accentGlow come from the `AppSemanticColors` theme extension.

## Installation

```bash
flutter pub get
dart run build_runner build        # generates freezed / json / injectable code
flutter run                        # pick a device
```

### Configuration

Values are compile-time defines. Nothing is hardcoded, and no backend is required.

```bash
cp config/env.example.json config/env.json     # git-ignored
flutter run --dart-define-from-file=config/env.json
# or
flutter run --dart-define=APP_ENV=staging --dart-define=API_BASE_URL=https://api.example.com
```

## Code generation

```bash
dart run build_runner build     # one-off
dart run build_runner watch     # while developing
```

Run code generation after you change any `@freezed`, `@JsonSerializable`, `@injectable`, `@lazySingleton` or `@module` class. Generated files (`*.freezed.dart`, `*.g.dart`, `injection.config.dart`) are excluded from analysis.

## Build commands

```bash
flutter build apk --release              # Android
flutter build appbundle --release        # Android (Play Store)
flutter build ios --release              # iOS / iPadOS (macOS host)
flutter build macos --release
flutter build windows --release          # Windows host
flutter build linux --release            # Linux host
```

## Testing

```bash
flutter analyze
flutter test
flutter test --coverage
```

| Area | File |
|---|---|
| App initialization, theme application, responsive no-overflow at 7 screen sizes | `test/app/app_test.dart` |
| Dashboard: every widget at every size on 16 screens (phones, tablets, iPads, head units, POS, laptop, desktop), light theme, 1.3× text, data flows, permission flow, customization | `test/features/dashboard/home_dashboard_page_test.dart` |
| Dashboard layout engine, catalog, grid metrics | `test/features/dashboard/dashboard_layout_test.dart` |
| Dashboard state and persistence | `test/features/dashboard/dashboard_cubit_test.dart` |
| GPS telemetry, trip computer, geolocator mapping | `test/features/dashboard/telemetry_test.dart` |
| Weather (WMO mapping, Open-Meteo parsing, coordinate rounding, refresh policy) | `test/features/dashboard/weather_test.dart` |
| Startup flow | `test/features/startup/startup_cubit_test.dart` |
| Dependency injection | `test/core/di/injection_test.dart` |
| Routing | `test/app/router/app_router_test.dart` |
| Theme configuration | `test/app/theme/app_theme_test.dart` |
| Responsive utilities | `test/core/responsive/responsive_test.dart` |
| Storage services | `test/core/storage/storage_test.dart`, `test/features/settings/settings_test.dart` |
| Network layer | `test/core/network/network_test.dart` |

External dependencies are mocked with `mocktail`. SharedPreferences uses the official in-memory platform fake, and HTTP uses an in-process Dio adapter.

## Supported platforms and known limitations

| Platform | Status | Notes |
|---|---|---|
| Android phones/tablets/head units | ✅ | minSdk 24. `INTERNET` permission is declared. VELTRIX doesn't register as the system HOME launcher yet; the HOME intent filter will come with the launcher module. |
| iOS / iPadOS | ✅ | Deployment target 13.0. iOS doesn't allow third-party launchers, so VELTRIX runs as a normal app there. |
| macOS | ✅ | Deployment target **12.0**: the template's 10.15 was raised in both the Runner project and the Podfile because current Xcode rejects it. A network-client entitlement is added for Dio. The keychain entitlement that secure storage needs is set **only in Release**, because it requires a signing team. Debug builds therefore run unsigned, and secure-storage calls in them return `StorageFailure`. To use secure storage in debug, set your team in Xcode (Signing & Capabilities) and add `keychain-access-groups` to `DebugProfile.entitlements`. |
| Windows | ✅ (untested here) | Must be built on a Windows host. |
| Linux | ✅ (untested here) | Secure storage needs `libsecret-1-dev` at build time and a running keyring at runtime. Without a keyring, secure reads fail with `StorageFailure`, and requests are sent unauthenticated instead of crashing. |
| Web | ❌ | Not a target. |

More limitations:

- Installed-app listing, launching apps, orientation locking and running as the default launcher are platform features for later modules. `PlatformCapabilities` already exposes flags for them.
- Dashboard: vehicle voltage needs the OBD2 module, and now-playing needs the media module (see *Home Dashboard*). GPS speed and heading need a sky view: in tunnels the last values stay on screen. Desktop location (macOS/Windows/Linux) usually comes from Wi-Fi positioning, so speed and heading are often missing there, while weather still works.
- The auth interceptor is ready, but there is no auth API yet, so a 401 only clears stored tokens. Token refresh will go in `AuthTokenProvider`.
- No custom font is bundled. Add one under `assets/fonts/`, then set `AppTypography.fontFamily`.
