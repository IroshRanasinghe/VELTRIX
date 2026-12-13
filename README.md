# VELTRIX — Automotive Car Launcher

A premium automotive launcher built with Flutter. The repository contains the foundation (architecture, theme system, responsive system, networking, storage, DI, routing and tests), the **Home Dashboard** (Hero layout), the **Garage**, **Settings** (Appearance, Driving, My vehicle, About), the **Media Center** and **Status** (device status and GPS status). The other launcher modules (navigation, OBD2, voice, …) are not built yet; each has a placeholder route. Phase 1 behaviour, the moving rules and the known gaps against the mockups are under *Phase 1 behaviour*.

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
| Network link (Status screen) | `connectivity_plus` |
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
| Settings and the Garage never lock while moving; `MovingLock`, `PopWhenMoving` and `MovingBanner` removed | Owner decision (2026-12-13), overriding spec §8 and mockup 24 for these screens. `DrivingStateCubit` and `MovingDetector` stay app-wide so later modules (Driving mode, typing screens) can use one real moving signal; no phase-1 screen locks anything. |
| `features/startup/` added | The initial loading route needs its own Cubit and page, and it isn't one of the listed modules. |
| `app/lifecycle/` and `core/platform/` added | They keep lifecycle and platform checks in one place each, instead of spreading them across features. |
| Settings entities are `freezed` + JSON directly, with no separate DTOs | These preferences are local-only and the app owns their format, so a DTO copy would duplicate every field. Add DTOs in `data/models/` when a remote API shape differs. |
| No use-case classes for settings | Use cases would only pass calls through to the repository. Add them when there's real business logic. |
| Theme enums live in `shared/models/` | `AppThemeMode` and `AccentColorOption` are used by both the settings domain and the theme layer, and they must not import Flutter. |
| Modules not built yet are empty folders | Each one gets the `data/domain/presentation` layout when it's implemented. |
| Dashboard layout model lives in `shared/models/dashboard_layout.dart` | The settings domain persists it, so it can't live inside the dashboard feature without a cross-feature import. |
| `MapsApp` lives in `shared/models/maps_app.dart`; `NearbyKind` stays in `navigation/domain/nearby_kind.dart` | The settings domain stores the default maps app and the navigation feature opens it, so it can't live in either feature without a cross-feature domain import (as with `HomeStyle`). Stored values are unchanged (`googleMaps`, `waze`). |
| Location and power repositories live in the dashboard feature for now | The dashboard is their only consumer. Move them to their own feature (or `core/`) when navigation or vehicle need them. |
| The dashboard's mini player uses the media feature's `MediaPlayerCubit` | The dashboard composes modules. Its old `MediaSessionRepository`/`NowPlaying` stub was removed instead of being kept as a second copy of the media domain. |
| Media integration is a platform channel written in the app (`android/.../media/`), not a pub package | No maintained package reads *other* apps' sessions through `MediaSessionManager`. Packages like `audio_service` publish the app's own session, which VELTRIX doesn't have. |
| `DayNightCubit` takes `ThemeCubit`, and `MyVehicleCubit` is app-wide | The theme must follow the day/night setting and the saved vehicle on every screen, so both live above the router in `VeltrixApp`. `DayNightCubit` reads the day/night setting from `ThemeCubit` (the one source of theme preferences) instead of a second copy. |
| Maps hand-off opens apps by URI (`url_launcher`), Android only; other platforms open the Google Maps web link | VELTRIX never draws routes. App links use `LaunchMode.externalNonBrowserApplication`, because a `waze.com` link would otherwise open in a browser when Waze is missing and the fallback would never run. |
| The Status screen reuses Settings' `StatusPill` and `SettingsPillButton`, and the dashboard's `DemoBadge` and `DashboardFormat.cardinal` | Same mockup `.chip` pills and compass words; a second copy would drift. `DeviceStatusCubit` is app-wide (provided by `VeltrixApp`) because the status bar will read it too. |
| `GnssRepository` exposes `isSupported`, and the GPS page opens Location settings while location is available | `GpsStatusCubit` takes no `PlatformCapabilities` (brief), so the repository says whether satellites exist; `LocationRepository.openSettings(available)` now opens the system location screen instead of returning `false`. |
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
│   ├── driving/                  MovingDetector, app-wide DrivingStateCubit
│   ├── platform/                 PlatformCapabilities
│   ├── responsive/               breakpoints, ScreenInfo, ResponsiveValue, layout widgets
│   ├── storage/                  KeyValueStore, SecureStore + implementations
│   └── utils/                    Result, AppLogger
├── shared/
│   ├── components/               FeatureTile, VeltrixWordmark, VeltrixMark, HeroSurface, LauncherStatusBar
│   ├── models/                   theme options, dashboard layout, maps app
│   └── widgets/                  PlaceholderPage, ScreenInfoPanel
└── features/
    ├── startup/                  initialization screen + StartupCubit
    ├── settings/                 preferences (data/domain/presentation), ThemeCubit, UiPreferencesCubit, GeneralSettingsCubit, two-pane settings
                                  (`/settings/<group>`: appearance, driving, my-vehicle, about)
    ├── dashboard/                Home Dashboard (see below)
    ├── media/                    Media Center (see below)
    ├── connectivity/             Status and GPS status (see below)
    ├── vehicle/                  Garage (`/vehicle`): catalogue, saved vehicle (`settings.vehicle.v1`), own photo; app-wide MyVehicleCubit
    └── navigation, apps,
        voice_assistant, driving_mode, screen_saver   (empty, to be built)
assets/  images/ icons/ fonts/ wallpapers/ vehicles/ (catalogue) cars/ (dev-only photos, git-ignored)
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
| Battery | **Vehicle** 12 V voltage with health bands, once a vehicle data link exists. Until then the **device** battery (`battery_plus`), clearly labelled “Device battery”. Short landscape and portrait layouts only. | “No battery data” (most desktops) |
| Music | The device's active media session (any app), with its artwork and live progress. Controls appear only while there is a session, and only for the actions the app accepts. | “Nothing playing · Open <preferred player>” (or “Open Media”), or “Tap to connect your music” before notification access is granted |
| Navigation | Opens the navigation module. | — |
| Favorites | Large shortcuts to modules. Users choose and order them. Short landscape (chip strip) and portrait layouts only; wide Home has no user tiles (see *Wide Home*). | — |

### Status bar and navigation

On wide landscape screens Home sits under the **status bar** (`LauncherStatusBar`, 64 dp) and beside the fixed **rail**. Short landscape screens (shorter than 520 dp, mockup 25) have no status bar: the rail runs the full height with the VELTRIX mark at its top, and a one-line strip above the content shows "Good evening · Sat 12 Dec" and the clock (`HomeTopStrip`; tap toggles 12/24-hour; a 56 dp target).

- **Status bar:** the VELTRIX mark, the saved car's name (“VELTRIX” until one is saved) and the date; the clock (follows the 12/24-hour setting; tap toggles it); pills for Bluetooth and internet (open Status), GPS (opens GPS status), media volume (Android only, where it can be read; opens Media, which holds the volume control) and day/night (opens Settings › Appearance). The GPS pill follows the Status screen's GPS card: Ion with the satellites in the fix; Ion with the accuracy (`± 3 m`, or a check without one) when the fix is live but no satellite count exists (approximate location only, a network fix, or a platform without GNSS); `—` only when GPS isn't live. Every pill and the clock are at least 56 × 56 dp; when space runs out the pill labels ellipsise, the targets never shrink. After a pill opens its screen, taps are ignored for 0.8 s, so a double tap never stacks two pages. The bar reads only app-wide cubits; the screen passes the clock setting and volume.
- **Rail:** Home, Maps, Music, Phone, Radio, Apps, with Settings at the bottom, always in that order. Labels show on screens at least 1000 × 600; shorter screens show icons with tooltips. Phone and Radio open placeholders until their modules ship.
- **Phones:** a bottom bar with Home, Maps, Music, Apps and Settings.
- The rail can no longer be customised. `DashboardPreferences.dock` from older versions stays in storage, unused.

### Wide Home (mockups 02 and 05)

On wide landscape screens the hero holds only the drive: **"SPEED · GPS"** and the number top left, **Trip, Driving and Heading** top right (tap to reset the trip), the saved car large on its turntable (tap opens the Garage), then **"Where to?"** with a mic (opens the voice assistant) and Home and Work chips (from Settings › Places: a saved one hands its address to the maps app on tap; one not set says "Not set" and opens Places). The greeting, clock and weather are not in the hero: the clock and date are in the status bar. The right column is the **media** panel, a one-line **weather** card and the real **map** card (the same `MapCard` as Atlas: a tap hands the position to the maps app); the user tiles live on the other layouts (short head units as a chip strip, portrait as a grid).

### Home layouts: Hero, Atlas and Cockpit (mockups 02, 03, 04 and 25)

Settings › Appearance › Home layout (`DashboardPreferences.homeStyle`) chooses what fills the content area: **Hero** (car first, the default), **Atlas** (map first) or **Cockpit** (gauge first). The choice applies only where `HomeLayout.usesRail` is true (wide and short landscape). The status bar (wide) or greeting-and-clock strip (short) and the rail stay the same in every style. **Phones and other portrait layouts always show Hero**: the stored choice is kept for landscape, and Appearance says "Phones always use Hero". Home adopts a style (and clock or units) changed in Settings when the driver comes back to it (`DashboardCubit.reloadPreferences`).

- **Atlas** (map first): wide (mockup 03, columns 328 │ 476 │ 328 dp at 1280×720), a side card ("Where to?" with the mic, the Home/Work/Fuel/Parking quick places, GPS speed and trip) │ the map with the car card and "Open in Maps" │ the media panel in its tall banner variant (source label, wide art, progress without times, previous/play/next) over a weather strip. When the banner art would be under 90 dp tall, the panel uses the standard row layout and its eyebrow says "NOW PLAYING · <app>". Short screens: map │ quick places (right under "Where to?", stretched to at most 1.5× their height with any slack left at the bottom; a column too short for them scrolls) │ the narrow media panel, with the GPS speed in the centre of mockup 25's greeting-and-clock strip, the clock staying at the right (tap: driving mode).
- **Cockpit** (gauge first): the speed gauge beside the car on its ring with Trip, Driving and Weather, over a full-width now-playing strip (art, title, previous/play/next, media volume or playback progress). There is no tile area. Short screens: a smaller gauge, with the car stacked over the strip.

Honest states:
- No GPS fix: a muted `—`, the amber chip "No GPS fix · Check status ›" (opens Status), Trip and Heading `—`, Driving hidden. Denied or switched-off location keeps its own chip, which fixes it.
- Nothing playing: "Nothing playing · No controls until a player is active" in a dashed panel, with "Open <preferred player>" (or "Open Media" when no player app is known). No transport controls. The action pill always fits: the hint takes two lines where there is room, else one (ellipsised), else it is left out. The same applies to "Connect your music" (Allow access) and, off Android, "Media control unavailable" (Open Media).
- Weather offline: "Weather paused · No internet · last update 08:10, 24°" from the last reading; tap retries.
- Map (`MapCard`, in Hero's right column and Atlas's centre): with a fix, real OpenStreetMap tiles (live or cached) centred on it at street level, the Ion dot at the fix, "Your area · tap for Maps" and "© OpenStreetMap contributors", always. The tiles are restyled as plain street lines on the card's surface, as in the mockups: mid-blue on midnight at night, pale blue on near-white by day (`MapCard.streetMask` and `streetColours`, road colour `AppSemanticColors.mapRoad`). Without a fix: "No location yet · Searching for GPS…", or the permission reason with a tap that fixes it. When tiles can't load (3 failures in a row since the last tile loaded, so also after driving out of coverage, or every tile asked for failed before any loaded): "Map needs internet · Tap to retry"; the retried map recentres on the live fix. Never grey empty tiles, a placeholder grid or a made-up position. The map takes no gestures; a tap hands the position to the maps app.

### Maps hand-off

VELTRIX never draws routes or ETAs. It opens the driver's maps app with the destination, search or position already filled in (`MapsLauncher`, `handOffToMaps`):

- **Only on a tap.** Saved addresses leave the device only when the driver taps Home or Work; Fuel and Parking send only the search ("fuel station", "parking"); the map and "Open in Maps" send the current fix.
- **Fallback order:** the default maps app chosen in Settings › Driving (Google Maps or Waze, installed apps only), then the other one if it is installed, then the Google Maps web link in the browser. If nothing opens, a snackbar says "Couldn't open a maps app". If a fallback opened instead of the default, a one-line snackbar says so ("Couldn't open Waze — opened another maps option"; the launcher doesn't report which fallback opened).
- **Desktop** (macOS, Windows, Linux) opens the Google Maps web link.
- **Places privacy:** Home and Work are stored only on this unit (Settings › Places says so). They are sent to the maps app only when the driver starts a route.

Hardware integrations that belong to later modules sit behind interfaces, so those modules can plug in without touching the dashboard:

- `PowerRepository.vehicleVoltage()` returns `null` until the **vehicle** module (OBD2) provides bus voltage.
- Favorites store `module:<name>` ids. Installed-app ids (package names) can be added once the **apps** module can launch them; unknown ids are skipped.

### Short landscape Home (mockup 25)

In the Hero style (Atlas and Cockpit are under *Home layouts*), under the greeting-and-clock strip: the hero (car, speed, Heading/Trip/Drive time, "Where to?" with Home and Work) beside a narrow media panel, then a **chip strip** in mockup 25's order: battery (`82%`, or the car's voltage once OBD exists), weather (`29° Partly cloudy`), heading (`NE 45°` from the GPS course; opens Vehicle & device status, since short screens have no status pills), **Favourites** (opens a sheet with your shortcuts) and a dashed **Edit** chip (Customize home). Battery, weather and Favourites follow the tiles you show (Edit hides or shows them); heading is always there. Honest values: no battery reading, no chip; weather says "Weather…", "Weather needs location" (tap allows location) or "Weather offline · retry"; heading is `—` without a fix or while parked. Each chip is a 56 dp tall target around the slim pill; the strip scrolls sideways when it runs out of room, with Edit pinned at the end.

### Phone Home (mockup 26)

Above the bottom bar: "Good evening" and the clock (tap toggles 12/24-hour), the chamfered hero card (the car across the top; the speed and KM/H at the left; heading over "trip · drive time" at the right, `—` without a fix, tap to reset the trip), a large **"Where to?"** card that fills the space left (opens Navigation), and the media card. The user's tiles (mockup notes: "a grid on phones") follow below the fold. On short phones or with large text, "Where to?" keeps a 56 dp height and the page scrolls.

### Customization

Only on the layouts that show user tiles: short landscape head units (shorter than 520 dp, for example 1280×480 and 800×480: the **Edit** chip at the end of the chip strip) and portrait phones (below the fold) and tablets (the tile grid). Wide Home (mockups 02/05) has no Customize, Favorites or Battery tile; its right column is media, weather and map. A layout saved before the hero keeps only its tile widgets.

Tap **Customize** (or the **Edit** chip, or long-press any widget):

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
| Android | `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`. Media Center: a notification-listener service (the user grants access in Settings) and package-visibility `<queries>`; no new runtime permission |
| Android (Status) | `BLUETOOTH` with `maxSdkVersion="30"`: reading whether the adapter is on (Android 12+ needs no permission for it; nothing is scanned and no device names are read). `ACCESS_NETWORK_STATE` is merged from `connectivity_plus`. GNSS status uses the existing location permission |
| iOS | `NSLocationWhenInUseUsageDescription` |
| macOS | `NSLocationUsageDescription` and `NSLocationWhenInUseUsageDescription`, plus the `com.apple.security.personal-information.location` entitlement (Debug and Release) |

The dashboard asks for location permission when it first opens. When the app returns to the foreground it checks again, so a permission granted in system settings takes effect without a restart.

## Media Center

Route `/media`, opened from the Media favorite or the dashboard mini player. It controls whatever plays on the device (Spotify, YouTube Music, podcasts, a tuner app, a phone over Bluetooth) through Android's media sessions. **VELTRIX never plays, simulates or guesses audio.** Every state on screen comes from the app that owns the session, and every button sends a real command to that app.

| Feature | How it works | Without it |
|---|---|---|
| Now playing | `MediaSessionManager.getActiveSessions` + `MediaController.Callback`: title, artist, album, state, duration, position, errors. Updates are pushed, not polled. Shown as “PLAYING VIA <APP>”, the title and “Artist · Album”. | “Nothing playing” with an **Open <player>** button (the preferred player, else Spotify, YouTube Music, then any other player) instead of fake controls |
| Album artwork | The session's bitmap (or `content://` art URI) is downscaled to ≤640 px on a background thread and fetched once per image by a content hash. Web art URLs load directly. Shown at up to 300 dp with 20 dp corners. | Tinted tile with the source icon |
| Progress & duration | The platform's position is brought up to date when sent, then extrapolated in Dart; the UI wakes once per displayed second. Seeking is offered only if the app accepts `ACTION_SEEK_TO`. | Read-only bar, or **LIVE** for streams/radio |
| Play / Pause / Next / Previous | `TransportControls`. A button the app doesn't accept is **disabled**, not silently ignored. The play/pause icon changes only when the app reports the new state. Buffering shows a ring. | Disabled |
| Shuffle / Like | The app's own `PlaybackState.CustomAction`s, matched by id or label (“shuffle”; “like”, “thumbs up”, “favourite”, “heart”, never “dislike”). Like falls back to the session's rating (`setRating`, heart or thumb) when the app supports it. The heart fills only when the app reports the track as liked (its rating, or an action labelled “Remove from Liked songs”). | Disabled; on narrow screens they give way first |
| Several players | Sessions in system priority order; the one playing is shown. Tapping a source that has a session (playing badge) shows it in the player. A different app starting playback takes over again, like the system media controls. | — |
| Volume | `AudioManager` media stream: speaker −, slider (≤ 340 dp), speaker +, and a “Media volume 64%” chip that mutes. Hardware keys and steering-wheel buttons update it live (`VOLUME_CHANGED_ACTION`). | “Volume is set by the vehicle” (fixed-volume devices) |
| Bluetooth audio | Connected A2DP / LE Audio outputs (`AudioDeviceCallback`, no Bluetooth permission needed). A phone streaming *to* a head unit appears as a “Bluetooth audio” session and can be controlled. | “Not connected · Tap to pair” opens Bluetooth settings |
| FM Radio shortcut | Opens the first installed tuner app from `MediaCatalog.fmRadioPackages` (AAOS, MTC, FYT, AOSP, Qualcomm, Samsung, Xiaomi, …). Android has no standard radio intent, so add a head unit's package there if it is missing. | “No radio app found” (disabled) |
| Spotify / YouTube Music | Opens the app; if it is not installed, opens its Play Store page. | — |
| More media apps | Every installed app that exposes a `MediaBrowserService`, with its real icon. | — |
| Sources · installed | One row of 56 dp app squares: the preferred player (accent ring), sources with a session, Spotify, YouTube Music, FM, Bluetooth, then others. **＋** opens every source, including ones to install, and the preferred-player choice. Long-press a source to make it (or stop it being) the preferred player, stored in `settings.media.v1` (cleared by a settings reset). | — |
| Recently played | `ListeningHistoryRecorder` (started in bootstrap, so it runs whichever screen is open) records a track after **10 s** of real playback, so skipped tracks stay out. Stored locally (`media.recent_tracks.v1`, 30 entries). Tap to replay: the app's session `playFromMediaId`/`playFromSearch`, else the standard `MEDIA_PLAY_FROM_SEARCH` intent, else open the app; the snackbar says which. | “Songs you listen to for a while appear here” |
| Media notification controls | The controls act on the same sessions that apps publish with their media notifications, so anything with a media notification can be controlled from VELTRIX. VELTRIX posts no notification of its own: it plays nothing. | — |

### Notification access

Android shares other apps' media sessions only with apps that hold **notification access** (`MediaNotificationListener`, which reads no notification contents). The Media Center asks for it with an explanation and an **Allow access** button that opens the right settings screen. Access is re-checked when the app resumes and as soon as the system binds the listener, so nothing needs a restart.

On Android 13+, a **sideloaded** APK may show the switch greyed out (“restricted setting”). The user must first open *App info › ⋮ › Allow restricted settings*; the screen says so. Play Store installs are not affected. For development: `adb shell cmd notification allow_listener com.iroshana.veltrix/com.iroshana.veltrix.media.MediaNotificationListener 0`.

### Layout

Follows the Media screen of the UI/UX spec (`docs/superpowers/specs/2026-12-12-veltrix-ui-ux-design.md` §5.4):

- **Landscape** (≥ 640 px wide): the hero player panel (28 dp chamfered top-right corner, accent glow) on the left; a 400 dp column (≈300 dp below 1100 px) with *Sources · installed* over *Recently played*. Only the history list scrolls, so the controls never move. On short units the artwork and buttons shrink (Play never below 72 dp); below 360 px of height the right column scrolls as one, and below 340 px volume moves into it.
- **Portrait**: the same panels stacked: artwork, track, progress, transport and volume, then sources and history in one scroll.
- Rounded-square controls: 72 dp (radius 22), Play 92 dp (radius 28) in the accent colour with a glow. Every target is at least 56 dp. The artwork crossfade respects the system's reduce-motion setting.
- Not yet from the spec: the app-wide navigation rail and the spec's global palette and fonts belong to the shell and theme work; this screen uses the current theme's colour roles, so it follows them when they change.

### Native side

`android/app/src/main/kotlin/com/iroshana/veltrix/media/`

| File | Role |
|---|---|
| `MediaCenterPlugin.kt` | Registers the channels `com.iroshana.veltrix/media` (methods), `…/sessions` and `…/audio` (events) in `MainActivity` |
| `MediaSessionMonitor.kt` | Tracks sessions, sends commands (including custom actions and ratings), encodes artwork, replays history |
| `AudioMonitor.kt` | Media volume, mute and Bluetooth outputs |
| `MediaApps.kt` | Labels, icons, launching, Play Store pages, Bluetooth settings |
| `MediaNotificationListener.kt` | The notification-access grant |

The Dart side shares one native subscription per event channel (`SharedLatestStream`) between the dashboard, the Media Center and the history recorder. The manifest adds the listener service and `<queries>` for launcher activities, media browser services, play-from-search and `market://` (package visibility, Android 11+).

On iOS, macOS, Windows and Linux the Media Center says that media control needs Android: those platforms don't let an app read or control other apps' playback (`PlatformCapabilities.canControlMediaSessions`).

## Status

Route `/connectivity` (the Status screen, mockup 11) and `/connectivity/gps` (GPS status, mockup 12). Every card is real data or says why it isn't (spec §7). The app-wide `DeviceStatusCubit` (started in bootstrap, provided by `VeltrixApp`) derives one `SourceStatus` per source; the header counts the **live** ones ("4 of 6 sources available"). It re-derives every second without platform calls (so an old fix turns stale), re-checks location every 10 s and at once when the app resumes (`AppLifecycleObserver`), and after a GNSS permission refusal stops asking for satellites until location availability changes or the app resumes.

| Card | Source | Without it |
|---|---|---|
| GPS / Location | Fixes from `LocationRepository` (the shared geolocator stream) and satellites used from `GnssRepository`. Live while a fix is ≤ 10 s old: satellites used, accuracy, "Fix n s ago". | WAITING (searching / no fix), DENIED or OFFLINE with **Location settings**, NOT AVAILABLE |
| Compass | GPS course while moving (the repository drops headings below 1.5 m/s) | "—" and "Drive to show heading" |
| Bluetooth | Adapter on/off (`BluetoothStatePlugin`, `ACTION_STATE_CHANGED`). **Bluetooth settings** opens the system screen. | OFFLINE when off; NOT AVAILABLE with no adapter and off Android |
| Wi-Fi / internet | `connectivity_plus` link: Wi-Fi/wired or mobile data. It reports the link, not whether the internet answers. **Wi-Fi settings** (Android). | OFFLINE: "No internet. Weather and radio are paused." |
| OBD-II | Always NOT SET UP in phase 1 | — |
| Power | Car voltage once a vehicle link exists, else the device battery | NOT AVAILABLE ("No battery data") |

The GPS page shows accuracy, last fix, satellites used / heard, best signal (dB-Hz), speed, a plain-words health note and one bar per satellite heard (used in the Ion gradient, heard-only muted; satellites with no signal are left out). Off Android the chart says "Not available on this device". The header follows the Status card's rule: "Working · 15 satellites used" only with satellites in the fix; a fresh fix without any says "Working · ± 12 m" (never "0 satellites used" or "GPS is healthy"). When Android allows only approximate location, the receiver won't share satellites (`GnssPermissionMissing`): `GpsStatusState.gnssBlocked` makes the chart say "Satellite detail needs precise location", with a **Location settings** button; it clears as soon as satellites arrive (the page listens again on resume).

Honest departures from the mockups: no **Restart GPS** (an app can't restart the receiver) and no time-to-first-fix or restart counts (not reported to apps); Bluetooth shows only the adapter state, not a connected phone's name; Power shows the device battery or car voltage, not "Car power · head unit on ignition" (no API says so); OBD-II has no **Set up adapter** button until the OBD module exists. Below a card height that fits (head units under ~600 px tall, phones, 1.3× text) the grid scrolls instead of filling the screen.

Native side (`android/.../connectivity/`): `GnssStatusPlugin.kt` (`com.iroshana.veltrix/gnss`, `registerGnssStatusCallback`, payload `[{svid, constellation, cn0, used}]`; without the location permission it ends the stream and Dart listens again once granted), `BluetoothStatePlugin.kt` (`com.iroshana.veltrix/bluetooth`: `true`/`false`/`null`) and `ConnectivitySettingsPlugin.kt` (`com.iroshana.veltrix/connectivity`: `openSettings({panel: bluetooth|wifi})`). Each event channel has one native listener shared through `SharedLatestStream`. `PlatformCapabilities.canReadGnssStatus`, `canReadBluetoothState` and `canOpenConnectivitySettings` are Android-only.

## Phase 1 behaviour

### Moving and locks

`DrivingStateCubit` (`core/driving/`, app-wide, started in bootstrap) is the one source of "moving" (spec §8). It reads only a real speed source; `MovingDetector` adds hysteresis so stop-and-go traffic doesn't flicker.

| Rule | Value |
|---|---|
| Speed source | GPS ground speed from the shared `LocationRepository` stream. Every *Speedometer source* setting (Auto, GPS, Car computer) uses GPS in phase 1; Car computer is disabled until OBD-II exists. |
| Moving starts | Speed above **8 km/h** |
| Moving ends | Speed below **3 km/h** for **5 s** without interruption (creeping at 3–8 km/h keeps moving) |
| No speed source | Not moving: location denied, off or unavailable, a negative or missing speed, a stream error, or no fix for **10 s** (aged by the fix's own timestamp, so a replayed old fix doesn't count) |
| Location not available | Asked again every **10 s** (not every second), and at once after the stream drops |
| What locks while moving | **Nothing in phase 1.** Settings, the Garage, their pickers and dialogs stay usable (owner decision, 2026-12-13, overriding spec §8 and mockup 24). There is no `MovingLock`, moving banner or Moving chip. |

### Status sources at a glance

| Status-bar pill | Live | Otherwise |
|---|---|---|
| Bluetooth | Adapter on (muted icon, per mockups 02/05) | Crossed-out icon; the Status card says OFFLINE or NOT AVAILABLE |
| Internet | A Wi-Fi, wired or mobile link | Crossed-out icon; Status says OFFLINE |
| GPS | Satellites used in the fix, or the accuracy (`± 3 m`, or a check) when the fix is live without a satellite count (Ion) | `—` (semantics say why: "GPS: Searching", "GPS: Location denied"…) |
| Volume | Media volume (Android, where readable); opens Media | Hidden |
| Day/night | `Auto · Night`, `Day`, `Night` (Ion) | — |

The cards behind them are in *Status* above.

### Settings details

- **Full screen** is applied only once startup has loaded the stored value (`UiPreferencesCubit.loaded`), so a user who turned it off never sees the default's immersive mode flash at start.
- **Reset all settings** finishes even if the About pane closes meanwhile: `AboutCubit.resetAll` returns the outcome, and the pane hands the defaults to the app-wide theme, display and general cubits it captured before the dialog, so the live app always matches the cleared storage.

### Verification (Task 11, 2026-12-13)

- `flutter analyze`: no issues. `flutter test`: all pass.
- **Mockup comparison** with the render harness at 1280×720, 1280×480 and 390×844 (mockups 02, 05, 06, 11, 12, 17, 18, 20, 23, 25, 26), plus a macOS run at 1280×720 with real fonts.
- **800×480** (no mockup at this size; compared with the closest one): Home with and without data, Garage, Settings › Appearance, Driving, My vehicle and About, Status and GPS status, rendered as `renders/800x480-*.png` by the harness. Fixed: the Home stats row ran its values together ("0.0 km0 min"); the values now keep an 8 dp gap. What remains is in the gaps table below. The harness draws button labels as boxes; on macOS and Android the real labels render (for example "Open Media", "Open YouTube Music", "Save vehicle").
- **Fixed during verification:** the Home media panel's action pill was clipped at 1280×720 whenever its hint wrapped to two lines (seen on macOS). The panel now measures its text (see *Wide Home*).
- **Android emulator** (`emulator-5554`, Android 16, landscape ≈1029×480 dp):
  - Full screen hides the status and navigation bars.
  - The GPS status chart draws live bars from the real `GnssStatus` callback. The emulator simulates 6 satellites heard at 30 dB-Hz and flags none as used for the fix.
  - The Bluetooth pill and card follow the adapter (`cmd bluetooth_manager disable|enable`): OFFLINE "Bluetooth off", then LIVE again.
  - Airplane mode shows Wi-Fi / internet **OFFLINE** ("No internet. Weather and radio are paused"). The Bluetooth card also turns OFFLINE, because airplane mode switches the radio off. Both return to LIVE when airplane mode is off.
  - Not verifiable on an emulator: a real sky view (satellite counts, signal changes while driving) and a real Bluetooth adapter or phone. Check these on a head unit.
- **Release build:** `unzip -l app-release.apk | grep -c assets/cars` → `0`. The debug APK has 10 entries (the dev-only photos), as intended.

### Known gaps against the mockups

Phase 1 leaves out, on purpose (spec §10, later phases): the Home layout picker (Atlas, Cockpit); the Settings groups Media & start-up, Places and Status & permissions; the rows in mockups 17, 18, 20 and 23 that need those modules (speed-coloured gauge, live car motion, Welcome screen, auto Driving mode, compass on Home, OBD warnings, default maps app, trip resets, speed-limit chime, OBD/TPMS/camera rows, Documents, Fuel QR, Places, What's new, Send feedback, Check for updates); the reminder badge and camera pill in the status bar. Phase 2 has since added the Home layout picker, Places, the default maps app and the speed-coloured gauge (see *Home layouts*).

Visible differences that stay:

| Screen | Difference | Why |
|---|---|---|
| Home 02/05 | Status bar shows the saved car's name (or VELTRIX), not "Good afternoon" | Plan IA; the greeting moved to portrait Home |
| Home 02 | Weather card has no sunset or chevron (the map card draws real streets since phase 2's `MapCard`) | Sunset not in the weather model yet |
| Home 02/05 | Home and Work chips always show, with "Not set" | They are the entry point to set places; mockup 05 hides them |
| Home 25 (1280×480) | The rail keeps all 7 entries (the mockup shows 4) at 56 dp; the hero keeps the saved-car caption, the Heading/Trip/Drive-time row and both Home and Work; the greeting strip is 56 dp tall so the clock is a full target; no status pills on short screens (the heading chip opens Status instead, as does the hero's reason chip without a fix) | Spec IA (7 entries), 56 dp rule; final-review ruling: the top strip and chip strip follow mockup 25 literally |
| Home 26 (phone) | The media card keeps its NOW PLAYING header; the user's tiles follow below the fold | The shared media panel's honest states; mockup notes put "a grid on phones" |
| Garage 06 | The rail is the fixed launcher rail (no Garage item selected); a reset icon top right; the colour disclaimer can wrap | Fixed rail since phase 1; reset is the only way to empty the Garage |
| Settings 17 | Full screen sits alone in the grid's first cell; the header adds the group name | The other cells are later-phase rows |
| Status 11 | Bluetooth shows the adapter state, Power the device battery or car voltage, OBD-II has no Set up button | Honest data: no API for a phone's name or ignition; no OBD flow yet |
| GPS 12 | No Restart GPS, time to first fix or restart count | Not available to apps |
| Home 02/05 | No Customize, Favorites or Battery tile on wide Home: the right column is media → weather → map. Customize is on short landscape and portrait layouts | Task 10 ruling, mockups 02/05 literal; **pending owner sign-off** |
| Home at 800×480 | The car name and the "Drive time" label ellipsise; the chip strip scrolls sideways (the last chips sit behind the Edit chip until scrolled) | Narrow hero beside the media panel; every target stays 56 dp |
| Garage at 800×480 | Long paint names ellipsise under the medallions; the picker scrolls to the rest of the paints and the buttons stay pinned | Four 56 dp+ medallions per row fit only with short labels |
| Settings › Appearance at 800×480 | The day/night segment wraps "Always night" to a second row; the accent chips take two rows | The pane is ~500 dp wide; segments keep 56 dp targets instead of shrinking |
| Settings › Driving and Status at 800×480 | The pane and the card grid scroll | Cards keep a readable height on 480-tall screens |
| GPS 12 at 800×480 | The satellite chart scrolls sideways (about 15 of 27 bars visible) with no scroll hint | Bars keep a 16 dp minimum width |
| Moving (spec §8) | `DrivingStateCubit` runs app-wide but no screen reads it yet | Settings and the Garage never lock (owner); it is kept for Driving mode and later typing screens |
| GPS 12 (emulator) | "Working · ± n m" with "No satellites are in this position yet" when the receiver reports a fix but flags no satellites as used | The emulator never flags satellites as used; real receivers do |

## Responsive system

Width classes follow Material 3: compact < 600, medium < 840, expanded < 1200, large < 1600, extraLarge ≥ 1600. Height is classified separately, because head units are often wide but short (for example 1280×480 or 1024×600).

- `ScreenInfo` provides the size class, orientation, aspect ratio, `isUltraWide`, `isShortLandscape`, `pageGutter`, `maxContentWidth` and `gridColumns()`.
- `ResponsiveBuilder` measures the **parent constraints**, so layouts adapt inside split views and panes.
- `ResponsiveLayout` builds a different layout for each class. `ResponsiveValue<T>` resolves values with a mobile-first fallback.
- `ResponsiveContent` sets an adaptive gutter and caps content width, so 24"/32" monitors don't stretch the phone layout.

## Theme system

`AppTheme.build(mode:, accent:, accentArgb:)` supports three modes: **Midnight** (`automotive`, the default night style), **Graphite** (`dark`, the other night style) and **Daylight** (`light`, white cards on `#EEF2F7` as in the day mockups). The accent is one of the 7 mockup-17 colours (Ion `#00D1FF` default, Blue, Teal, Green, Amber, Red, Violet) or "Match my car". A stored accent from before phase 1 still loads: the retired Ember (`orange`) becomes Red, and any unknown value becomes Ion. Stored `mode: "light"` opens in daylight (Always day, with Midnight as the night style), and `reduceMotion: true` becomes Reduced motion. On Daylight surfaces the theme uses a contrast-safe tone of the accent and dark ink on it.

**Day and night.** The night style (`ThemePreferences.mode`: Midnight or Graphite) shows at night; the Daylight theme shows by day. The app-wide `DayNightCubit` (`features/settings/presentation/bloc/`) decides:

| Setting | Decision (`DayNightBasis`) |
|---|---|
| Always day / Always night | `fixed` |
| Auto, with a GPS fix since launch | `sun`: sunrise and sunset at the last known position (NOAA sunrise equation, zenith 90.833°, `domain/services/solar_calculator.dart`). Polar day and polar night stay all day or all night. Losing the fix keeps deciding from the last position, so the theme never jumps to the clock mid-drive. |
| Auto, never a fix (no permission, GPS off, desktop) | `clockFallback`: day from 06:00 to 18:00 local time |
| Follow car | Auto's rules (`sun` or `clockFallback`), with `DayNightState.carSignalUnavailable` set: no unit can read the car's light signal yet (`PlatformCapabilities.canReadCarIllumination` is `false`; there's no generic Android API). The flag and the basis together let the UI say truthfully whether it is using sunset and sunrise or the clock. |
| Before stored preferences load | `pending`: night, so the startup screen never flashes the day theme. It decides once `ThemeCubit.isLoaded`. |

It re-decides every minute (aligned to the minute), on a setting change and on every fix. It never asks for location permission itself; it uses location once Home's permission flow has granted it (re-checked every minute). If the fix stream fails or ends, or the availability check throws, it keeps the last fix and tries again on the next tick. `GeolocatorLocationRepository.watch()` shares one provider subscription between all consumers through `SharedLatestStream`, and late listeners get the latest fix at once. `SharedLatestStream` now also ends its listeners when the upstream ends, and reconnects for the next listener.

**Match my car.** With `matchVehicle` on and a saved vehicle with a paint, the accent is the paint colour (`vehicleAccentArgb`, `domain/services/vehicle_accent.dart`). Paints too neutral to be an accent (HSL saturation below 0.25, lightness above 0.85 or below 0.15) use Ion. On the night styles (Midnight, Graphite) `AppTheme` raises the paint's lightness, keeping its hue, until it reads at least 4.5:1 on the surface (`AppTheme.readableOn`), because the accent colours labels a driver glances at; dark paints such as Blue Metallic `#1F4FB8` (2.6:1 as painted) come out lighter. Daylight already derives a contrast-safe tone. With no vehicle or no paint, the chosen accent applies. `MyVehicleCubit` is one app-wide instance provided by `VeltrixApp`, so a Garage save updates the accent and Home together. Because it lives as long as the app, Home calls its `refresh()` on every visit and on resume: this retries a catalogue that failed to load and re-resolves the vehicle for the current year.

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

`MAP_TILE_URL` (a `{z}/{x}/{y}` raster tile template, read into `AppConfig.mapTileUrl`) sets where the Home map card loads tiles:

```bash
flutter run --dart-define=MAP_TILE_URL=https://tiles.example.com/{z}/{x}/{y}.png
```

It defaults to `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, **for development only**. Tile requests send `User-Agent: VELTRIX/<version> (car launcher)` and nothing personal; the map shows "© OpenStreetMap contributors" whenever it is on screen. With no GPS fix the card says "No location yet"; if tiles cannot load it says "Map needs internet" (tap to retry). The restyling expects a standard light OSM-style raster tile; another style may need its colours checked.

**Open item for the owner (before a public release):** the OpenStreetMap volunteer tile servers don't allow heavy use by distributed apps. Pick a commercial or free-tier tile provider with an API key (for example MapTiler or Stadia Maps), or run your own tile server, and set `MAP_TILE_URL` to it. The code doesn't change either way.

## Code generation

```bash
dart run build_runner build     # one-off
dart run build_runner watch     # while developing
```

Run code generation after you change any `@freezed`, `@JsonSerializable`, `@injectable`, `@lazySingleton` or `@module` class. Generated files (`*.freezed.dart`, `*.g.dart`, `injection.config.dart`) are excluded from analysis.

## Build commands

> Profile and release builds on every platform drop the dev-only car photos in `assets/cars/` (Android Gradle filter, an Xcode build phase running `tool/strip_dev_car_assets.sh` on iOS/macOS, a CMake install step on Windows/Linux); debug builds keep them.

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
# Screenshots for comparing with the mockups by eye (not part of `flutter test`):
flutter test tool/render_screens/render_screens_test.dart
```

| Area | File |
|---|---|
| App initialization, theme application (day/night, Match my car), Full screen applied only once stored prefs load (no immersive flash), responsive no-overflow at 7 screen sizes | `test/app/app_test.dart` |
| Dashboard: every widget at every size on 16 screens (phones, tablets, iPads, head units, POS, laptop, desktop), light theme, 1.3× text, data flows, permission flow, customization; Hero layout (mockups 02/05) and its honest states; the media panel's action pill is never clipped; the short-unit stats keep a gap between values; Atlas and Cockpit on every media screen × 3 theme modes (+ 1.3× text), portrait stays Hero, Atlas's speed in the short top strip, a style changed in Settings reaches Home | `test/features/dashboard/home_dashboard_page_test.dart` |
| Dashboard layout engine, catalog, grid metrics | `test/features/dashboard/dashboard_layout_test.dart` |
| Dashboard state and persistence | `test/features/dashboard/dashboard_cubit_test.dart` |
| GPS telemetry, trip computer, geolocator mapping, one shared position stream with replay | `test/features/dashboard/telemetry_test.dart` |
| Weather (WMO mapping, Open-Meteo parsing, coordinate rounding, refresh policy, rain icon distinct from snow) | `test/features/dashboard/weather_test.dart` |
| Startup flow | `test/features/startup/startup_cubit_test.dart` |
| Dependency injection | `test/core/di/injection_test.dart` |
| Media Center: every state (needs access, unsupported, nothing playing, playing, long text with artwork and several players, live radio) on 16 screens, 1.3× text, light theme, fixed volume; commands, seek, player switching, access flow, volume, shortcuts, Bluetooth, history | `test/features/media/media_center_page_test.dart` |
| Media domain (position extrapolation, capabilities, primary session, inventory, history JSON, formatting) | `test/features/media/media_domain_test.dart` |
| Media platform channel: payload parsing, method contract, error handling, artwork cache, one shared native listener, non-Android behaviour | `test/features/media/media_platform_test.dart` |
| Listening history (10 s rule, skips, several apps), history storage, player/volume/library cubits | `test/features/media/media_state_test.dart` |
| Atlas widgets: MapCard states (no fix, no permission, needs internet, needs internet again after tiles had loaded, tap to retry recentres on the live fix, attribution, zoom 15 and no gestures, live-fix hand-off, follow every 5 s, default network tiles with the VELTRIX User-Agent, no placeholder grid), the street styling in all three theme modes, QuickPlaces (saved / "Tap to set", hand-offs, the fallback snackbar, Places settings, 1.5× stretch cap with the grid top-aligned, short-column fallback, 1.3× text) | `test/features/dashboard/atlas_widgets_test.dart` |
| Atlas and Cockpit content on their own: columns, honest no-data states, Open in Maps, unbroken one-word addresses, short landscape, the banner media and its "NOW PLAYING · app" fallback, Cockpit strip slots, the fit matrix on every media screen × 3 modes × 1.3× text | `test/features/dashboard/atlas_cockpit_content_test.dart` |
| Speed gauge: true number with a clamped needle, dash and muted needle with no source, amber only after 2 s of real acceleration, mph scale, heading pill, 1.3× text | `test/features/dashboard/speed_gauge_test.dart` |
| Places: save, watch, clear, blank addresses rejected, corrupt storage, reload after a reset; About › Reset deletes a saved place: Home's chip says "Not set" and a tap hands nothing to the maps app | `test/features/places/places_test.dart` |
| Settings › Places pane: set / not set, editing while moving, Use current location only from a live fix, failed saves, fit matrix | `test/features/settings/places_pane_test.dart` |
| Maps hand-off: URIs and encoding for Google Maps and Waze, fallback order (preferred, other app, web, failed), throwing launches, desktop web link, installed apps | `test/features/navigation/maps_launcher_test.dart` |
| Routing | `test/app/router/app_router_test.dart` |
| Moving detection: starts above 8 km/h, parked at 7, stop-and-go below the hold time stays moving, stops after 5 s below 3 km/h, no speed source never moves | `test/core/driving/moving_detector_test.dart` |
| Driving state: m/s → km/h, missing/negative speed, location unavailable (rechecked every 10 s, not every second), stream error, a silent stream ends moving, speed aged by the fix's own time | `test/core/driving/driving_state_cubit_test.dart` |
| Status bar: car name, clock (12/24 h, tap toggles), pill routes (volume opens Media), GPS pill from the GPS status (count, accuracy on macOS and with approximate location on Android, `—` and its reason), double tap opens one page, volume hidden where not controllable, muted Bluetooth/network, 56 × 56 dp targets at 1× and 1.3×; short screens show the greeting strip instead | `test/shared/launcher_status_bar_test.dart` |
| Hero panel surface: Daylight soft shadow, flat night panels, accent wash | `test/shared/hero_surface_test.dart` |
| Garage: per-screen composition and fit (every theme, 1.3× text), mockup 06 structure (round 90 dp medallions, ON tag, Custom colour last), choose/colour/save, pickers keep working while moving, unsaved-changes prompt, reset, own photo, catalogue failure, missing photo falls back to the illustration | `test/features/vehicle/garage_page_test.dart` |
| Vehicle domain: bundled catalogue, parser, model years, profile resolution, storage, GarageCubit, app-wide MyVehicleCubit | `test/features/vehicle/vehicle_domain_test.dart` |
| Dashboard formatting (time, date, units, heading, trip, voltage bands, shortcuts) | `test/features/dashboard/dashboard_format_test.dart` |
| Demo data: only when requested and never in production, demo repositories, DEMO DATA badge | `test/features/dashboard/demo_data_test.dart` |
| Device status rules (OBD not set up, offline with reason, denied, live count, desktop Bluetooth, stale fix, compass, power) and formatting | `test/features/connectivity/device_status_test.dart` |
| GPS status cubit and page: tiles, chart, legend, health note, unavailable chart off Android ("Working · ± 3 m"), approximate location only on Android (`gnssBlocked`, "Satellite detail needs precise location" with Location settings), never "0 satellites used", Location settings; fit matrix (also approximate location at 1.3×) | `test/features/connectivity/gps_status_test.dart` |
| Connectivity channels: GNSS payload parsing, adapter state, network kind, method contract, errors, one shared native listener, non-Android behaviour | `test/features/connectivity/connectivity_platform_test.dart` |
| Status page: six cards with honest pills, actions, denied and desktop states; fit matrix in Midnight/Graphite/Daylight at 1.3× text | `test/features/connectivity/status_page_test.dart` |
| Settings shell: wide two-pane vs portrait push, URL follows the group, never locked while moving, every screen × Midnight/Graphite/Daylight, 1.3× text | `test/features/settings/settings_page_test.dart` |
| Appearance pane: day/night (honest Follow car / clock notes), Home layout cards (Hero/Atlas/Cockpit, phones always Hero, a failed save says so), Match my car (neutral paint → Ion; at night lifted to read on the surface), speed-coloured gauge, full screen; fit matrix | `test/features/settings/appearance_pane_test.dart` |
| Driving pane: units, speed source (Car computer disabled: needs OBD-II), density, motion (Reduced/Off disable animations); persistence; Default maps app picker (installed apps only, right column of row three); fit matrix | `test/features/settings/driving_pane_test.dart` |
| My vehicle pane: saved car card (make, model, years, paint · finish) opens the Garage; "Set up your car" with none; header version; fit matrix | `test/features/settings/my_vehicle_pane_test.dart` |
| About pane: version matches pubspec, platform name, licences, privacy sheet, Reset all settings (keeps the car unless "Also forget my car"), live defaults after reset (also when the pane closed mid-reset), failed reset; fit matrix | `test/features/settings/about_pane_test.dart` |
| Settings row widgets: switch row, segment (sublabels, disabled reason, locked dimming), status pill tones | `test/features/settings/settings_rows_test.dart` |
| Theme configuration; Match my car at night: every coloured catalogue paint reaches 4.5:1 on the Midnight and Graphite surfaces, hue kept | `test/app/theme/app_theme_test.dart` |
| Day/night (solar calculator, polar day/night, location loss, clock fallback, Follow car) and the Match-my-car accent | `test/features/settings/day_night_test.dart`; app-level theme wiring in `test/app/app_test.dart` |
| Responsive utilities | `test/core/responsive/responsive_test.dart` |
| Storage services | `test/core/storage/storage_test.dart`, `test/features/settings/settings_test.dart` |
| Network layer | `test/core/network/network_test.dart` |
| Release and profile builds leave out the supplied car images (Android profile and release filters, the iOS/macOS strip phase placed before embedding, the Windows/Linux install step; none tracked by git) | `test/app/release_assets_test.dart` |
| Mockup screenshots (run on its own): real fonts, icons and car photos; Toyota Aqua in Gray Metallic with a live fix and music playing; Home at 1280×720, 1280×480 and 390×844, Garage, Settings › Appearance and › Driving, Status and GPS status (15 of 27 satellites, network offline), plus every phase-1 screen at 800×480 (`800x480-*`), written as `<mockup-number>-<screen>.png` to `.superpowers/sdd/2026-12-12-veltrix-phase-1/renders/` | `tool/render_screens/render_screens_test.dart` |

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
- Dashboard: vehicle voltage needs the OBD2 module (see *Home Dashboard*). GPS speed and heading need a sky view: in tunnels the last values stay on screen. Desktop location (macOS/Windows/Linux) usually comes from Wi-Fi positioning, so speed and heading are often missing there, while weather still works.
- Media Center: Android only (see above). Volume controls the device's media stream; a cast/remote session's own volume is not controlled yet. Some apps keep a session open after playback ends; sessions with no track are hidden. Apps decide what “previous” and replaying a track do, and some ignore replay requests; history keeps no artwork.
- The auth interceptor is ready, but there is no auth API yet, so a 401 only clears stored tokens. Token refresh will go in `AuthTokenProvider`.
- Car pictures: the Garage, Home and the model selector show each model's side photo, recoloured through its paint mask, as in the mockups. The photos in `assets/cars/` are for development and the mockups only (spec 6.6): they are git-ignored (only `.gitkeep` is committed) and Android release APKs and app bundles leave them out (`android/app/build.gradle.kts`). Without them, as in a clean checkout or a release build, every car surface falls back to the code-drawn car. Every profile and release build leaves them out: Android drops them in `copyFlutterAssetsRelease` and `copyFlutterAssetsProfile`; iOS and macOS run `tool/strip_dev_car_assets.sh` in a "Strip development car images" build phase after Flutter builds `App.framework` and before it is embedded (re-signing it if it was signed); Windows and Linux remove `data/flutter_assets/assets/cars` in a CMake install step outside Debug. Debug builds keep them. Verified on a real macOS release and profile build and an Android profile APK (0 car files each; debug has 10); the Windows and Linux steps are untested here (no Windows/Linux host).
- **Home layouts, known gaps against the mockups (phase 2)**, each with its cause and owner:
  - The wide status bar is phase 1's design in every style: car name and date on the left, the clock centred, a volume pill. Mockup 03 has a letter-spaced "TOYOTA AQUA" with the time and date side by side; mockup 04 has "Good afternoon" and fewer pills. Short screens use mockup 25's greeting-and-clock strip in every style. Owner: phase 1 (`LauncherStatusBar`).
  - The street map keeps OSM's own detail at street level (side streets, building outlines where they are white, faint label halos). The mockups draw a few clean roads. Main roads come out slightly lighter than white side streets, the reverse of mockup 03. Cause: a colour filter over standard raster tiles. A styled vector or custom tile source would match more closely. Owner: later phase, with the tile-provider choice.
  - The media art shows the honest note tile when the player sends no artwork; the mockups show a gradient. Owner: honest data.
  - Cockpit's DRIVING shows `—` and the trip `0.0 km` until there is trip history (the mockup shows 0:42 and 12.4 km). Hero's Driving and Drive time follow the same rule (`DashboardFormat.tripTime`), so all three layouts show `—`, not "0 min". Owner: honest data.
  - Atlas weather says "Rain" for Open-Meteo's rain codes where mockup 03 says "Showers". Cause: the shared `weatherConditionLabel` mapping. Owner: phase 1 (weather).
  - The map always shows "Your area · tap for Maps" and the OSM credit; mockup 03 has neither. The credit is required by the tile licence. Owner: honest data.
  - Cockpit's now-playing controls sit about 15 dp left of mockup 04's, and its buttons are 58 / 74 dp where the mockup draws 60 / 74. Owner: phase 2, minor, left as is.
  - Cockpit's car is drawn a little smaller and lower than mockup 04's (about x 645–1150 with the roof at 222, against 620–1170 and 207 at 1280×720). Cause: the shared `VehiclePreview` insets the photo inside its 3:1 box, where the mockup's car fills the column. Changing it would move the car on Hero and the Garage too. Owner: phase 1 (`VehiclePreview`).
  - Hero's Home and Work chips are about 110 dp wide against mockup 02's 82, so "Where to?" is narrower. Cause: phase 1's chip sizing (16 dp padding, 16 px label, room for "Not set"). Owner: phase 1.
  - Atlas on short screens has no mockup (mockup 25 shows Hero). Its speed sits in the centre of the greeting-and-clock strip, between the greeting and the clock, and the quick places are one column below 290 dp. Owner: design.
  - Settings › Appearance lacks mockup 17's "Live car motion" and "Welcome screen" rows; Settings lacks "Media & start-up" and "Status" groups. Owner: later phases.
  - Settings › Places (mockup 21) has only the Home and Work cards and the stored-on-this-unit footnote:
    - The **WEATHER PLACE** segment ("My location / A fixed place") is left out. Cause: phase 2's plan scope; weather always follows the live fix, and a fixed place would need geocoding, which VELTRIX doesn't have (addresses are free text that the maps app resolves). Owner: later phase, with a geocoding source.
    - The **QUICK PLACES ON HOME** chip row (Home, Work, Fuel, Parking, Coffee, Hospital) is left out. Cause: phase 2's plan scope; Home's places are fixed (Hero: Home and Work; Atlas: Home, Work, Fuel, Parking), and choosing them needs a stored chip list. Owner: later phase.
    - "Use current location" appears only once a place is set, beside "Change", as on mockup 21's set card; a place not set offers only "Add address". Cause: the mockup draws it only on the set card. Owner: design (mockup 21).
- No custom font is bundled. Add one under `assets/fonts/`, then set `AppTypography.fontFamily`.
