# VELTRIX UI/UX Design: Hybrid Hero Launcher

- **Date:** 2026-12-12 (revised after the v4/v5 mockup rounds)
- **Status:** Draft for approval
- **Inputs:**
  - [veltrix_original_ui_ux_direction.md](../../veltrix_original_ui_ux_direction.md).
  - The existing Flutter foundation on branch `dev`.
  - The owner's Drive Launcher screenshots, used for inspiration only.
  - The brainstorm mockups.
- **Mockups:** local only, in `.superpowers/mockups/`, which git ignores. Open `all-screens.html` for all 26 screens, numbered in app order. [CLAUDE.md](../../../CLAUDE.md) makes following them a standing rule.
- **Agent record:** the builder-check conversation is in [veltrix-ui-ux_agent_log.md](../../veltrix-ui-ux/veltrix-ui-ux_agent_log.md).

---

## 1. Intent

VELTRIX is a premium Android launcher for car head units. It should offer the feature depth of commercial launchers such as Drive Launcher, but with its own look. A driver should be able to glance at it and understand it immediately. It should feel like the car's own display, not a phone app scaled up.

The owner drives a Toyota Aqua with a Lenovo 10" landscape head unit, which has a 16:9 screen. They want:

- their real car on screen, recolourable to match it;
- the everyday tools they use today: document reminders, fuel QR, car health, and grouped apps;
- all of it inside a UI that is clearly VELTRIX and not a copy of the reference app.

### Goals

- **Home:**
  - one launcher with **three Home layouts** that share one visual system: **Hero** (car first), **Atlas** (map and places first) and **Cockpit** (speed gauge first);
  - all three share a **status bar** and a **left rail**.
- **Garage:** pick your car from a catalogue and recolour it live from a palette of round **paint medallions**. The choice appears on every screen that shows the car.
- **Vehicle tools:**
  - OBD-II car health;
  - document expiry reminders;
  - an offline fuel QR;
  - a tyre-pressure kit and a camera app link.
- **Other screens:** Settings, Media, Navigation hand-off, Apps, Status, GPS status, Welcome, Driving mode and Screen saver, all in the same visual system.
- **Responsive layouts:** separate layouts for each class of screen. Layouts are rearranged for each size, never stretched.
- **Honest data:** every value is real, or clearly marked unavailable or demo.

### Non-goals

- Turn-by-turn navigation inside VELTRIX. It hands off to Google Maps or Waze.
- Live ETAs in v1.
- Reading engine data without a real OBD-II adapter, or using anything beyond the standard PIDs.
- Phone sync, accounts and licence checks. Everything is local; sync would need a backend.
- Android Automotive OS certification. This is a third-party launcher.

### Anti-goals (failure even if it works)

- Looking like a reskin of the reference app (see 3.4).
- A simulated speed, track or engine value that looks live.
- Typing or multi-step configuration while the car is moving.
- A tile grid that reads as "phone widgets" rather than a car display.
- Shipping the reference app's car renders.

---

## 2. Approaches considered

| Approach | Trade-off | Outcome |
|---|---|---|
| **A. Fixed composed hero screen** | Most premium, but no layout freedom, and the existing tile grid would be thrown away | Rejected |
| **B. Keep the free tile grid, add a vehicle tile** | Least rework, but reads as widgets and has no identity | Rejected |
| **C. Hybrid: fixed hero + media panel + small customisable tile area** | Clear identity, and the grid code survives in a smaller role | **Chosen by the owner** |

After seeing more references, the owner extended C into **three selectable Home layouts**:

- Hero is approach C.
- Atlas and Cockpit swap the hero's main content for a map card or a gauge.
- All three keep the rail, the status bar, the media panel and the small tile area.

For vehicle artwork, line-art silhouettes were mocked first. The owner chose real side-profile pictures, recoloured with per-image paint masks. Section 6.6 covers the shipping question.

---

## 3. Visual identity

### 3.1 Colour

Midnight-navy surfaces with one signature accent, **Ion**. Ion is already the default `AccentColorOption.cyan`.

| Token | Night (Midnight) | Day (Daylight) | Use |
|---|---|---|---|
| `bg` | `#060A12` | `#EEF2F7` | Screen background |
| `s1` | `#0B111C` | `#F7F9FC` | Rail, side panels |
| `s2` | `#111A28` | `#FFFFFF` | Panels, tiles |
| `s3` | `#182335` | `#E6EBF2` | Inputs, buttons, chips |
| `line` | `#22304A` | `#D3DBE6` | Borders |
| `tx` / `tx2` | `#E8EEF7` / `#8A9AB3` | `#0E1620` / `#5A6778` | Primary / secondary text |
| `ion` | `#00D1FF` | `#0096C7` | Accent, selection, primary action |
| status | `#3DDC84` ok, `#FFB300` warn, `#FF4D57` error | darker variants for contrast | Status pills |

- **Builder:** retune the existing `AppColors.automotive` (night) and `light` (day) palettes toward these values. Don't add parallel palettes.
- Other accents stay selectable. Orange is never the default.
- **Match my car** (Appearance) takes the accent from the Garage paint. It falls back to Ion when the paint is too pale or grey to read.

### 3.2 Shape, type and motion

- **Signature shape:** hero panels have one angled top-right corner (a 28–30 dp chamfer). Other panels use the radius scale (16–24 dp).
- **Numbers:** a condensed display face for large numerals, such as Barlow Condensed (OFL). Body text uses the existing sans.
- **Touch targets:** minimum 56 dp. Primary media and driving buttons are 72–96 dp.
- **Motion:** subtle cross-fades and the paint transition (about 300 ms).
  - Respect `UiPreferences.reduceMotion`.
  - "Live car motion" and the speed-coloured gauge react **only to real sensor or GPS data**.
  - There is no decorative motion in Driving mode.

### 3.3 Vehicle stage ("turntable")

The car always sits on an original VELTRIX platform:

- a soft shadow;
- an Ion floor glow;
- 2–3 concentric rings in perspective (the outer ring faint, the inner ring dashed).

In the Garage, the stage glow takes the selected paint colour. The car is never boxed.

### 3.4 Kept deliberately different from the reference app

| Reference app | VELTRIX |
|---|---|
| Orange accent | Ion cyan |
| City-skyline / road backdrop | Navy stage with ring turntable; map card in Atlas |
| Rectangular colour cards | Round paint medallions |
| Orange ellipse under the car | Ion ring platform |
| Its settings list layout and wording | VELTRIX groups (4.2), its own rows and status pills |
| Its car renders | Section 6.6 |

Do not copy its labels, iconography, theme names, settings layout or artwork.

---

## 4. Navigation and information architecture

### 4.1 Shell

**Status bar** (64 dp, every screen except Welcome, Driving mode and Screen saver):

- **Left:** the VELTRIX mark and the car name.
- **Centre:** a large clock and the date.
- **Right:** tappable pills:
  - Bluetooth, which opens Status;
  - Wi-Fi, which opens Status;
  - GPS satellite count, which opens GPS status;
  - volume;
  - day/night mode, which opens Appearance;
  - a camera button, which opens the chosen camera app;
  - a reminder badge, shown only when a document is due.

**Rail** (wide and short landscape), from top to bottom:

- Home, Maps, Music, Phone, Radio, Apps, then a spacer, then Settings.
- Items are 56 dp with icon and label. The label is hidden on short screens.
- **Phone** opens the head unit's dialler or Bluetooth phone app, chosen in Settings › Media & start-up. VELTRIX has no Phone screen of its own.
- **Radio** opens VELTRIX's internet radio when it is set up, or the unit's FM app.

**Portrait phones:** a bottom bar with Home, Maps, Music, Apps and Settings.

There is no rail item for Garage or Status:

- **Garage** opens when you tap the car anywhere it is shown, and from Settings › My vehicle.
- **Status** opens from the status-bar pills.

### 4.2 Routes

- **Existing:** `/` Home, and `/media`, which comes from the in-progress media module.
- **`FeatureDestination` placeholders to replace:**
  - `/navigation`
  - `/apps`
  - `/vehicle` (Garage)
  - `/connectivity` (Status)
  - `/driving-mode`
  - `/screen-saver`
- **New routes:**
  - `/vehicle/health` (OBD)
  - `/vehicle/documents`
  - `/vehicle/fuel-qr`
  - `/connectivity/gps`
  - `/welcome`
- **`/settings` groups:**
  - Appearance: absorbs the old "customization" destination.
  - Driving.
  - Media & start-up.
  - My vehicle.
  - Places.
  - Status & permissions.
  - About.

---

## 5. Screens

The mockup file is given in brackets for each screen.

### 5.1 Home: three layouts (`veltrix-v4.html`)

All three layouts share the status bar and rail. Each one has a right-hand column with a **media panel** and a **small tile area**. The tile area accepts `weather`, `battery`, `favorites` and future kinds.

**Hero** (default):

- **Chamfered hero panel:**
  - a "SPEED · GPS" block;
  - trip distance and driving time;
  - heading;
  - the Garage car on the turntable, with model and paint shown under it;
  - a "Where to?" bar with Home and Work shortcuts.
- **Right column:** the media panel, plus weather or a small map tile.

**Atlas** (map first):

- **Left column:** "Where to?", then quick places (Home, Work, Fuel, Parking). Tapping a place hands off to Maps or Waze with the search already filled in. Speed sits under the quick places.
- **Centre:** a **map card** showing where you are, with a car card under it ("Open in Maps").
  - The map is a real OpenStreetMap view with attribution, live when online or from cache.
  - Without a fix or a cache, it shows a muted placeholder and "No location yet".
  - Tapping it opens the maps app.
- **Right column:** media and weather.

**Cockpit** (gauge first):

- a large circular **speed gauge**, which can be speed-coloured;
- the car next to the gauge, with trip, time and temperature;
- a now-playing strip along the bottom.

**Behaviour shared by all layouts:**

- **Choosing a layout:** in Settings › Appearance, with thumbnail cards.
- **Short landscape** (`home-v2.html`, height under 480 dp):
  - the greeting folds into the status bar;
  - the car is smaller;
  - the tile area becomes a chip strip.
- **Portrait phone** (`home-v2.html`): stacked in this order: header, hero, "Where to?", media, then tiles in two columns. Only Hero has a phone layout; Atlas and Cockpit fall back to Hero on phones.
- **Migration:**
  - The hero owns clock, speed, compass, trip, vehicle and search.
  - Filter those hero-owned kinds out of the stored `DashboardPreferences.layout`.
  - A `null` layout means a default of Battery and Weather.

### 5.2 Welcome (`veltrix-v4.html#welcome`)

- **When:** shown on start-up for 2–3 s, and skippable by tap. It can be turned off in Appearance.
- **Content:**
  - the car on the ring platform;
  - a greeting ("Good afternoon"), which uses the owner's name only if they enter one;
  - the VELTRIX mark.

### 5.3 Garage (`garage-v3.html`)

- **Stage (left):**
  - "MY VEHICLE", the paint name and "Model (years) · Finish";
  - the car scaled to fill the stage (about 120%) on the turntable;
  - the approximate-colour disclaimer;
  - a "✓ Shown on dashboard" chip.
- **Picker (right, about 500 dp):**
  - a model selector with a thumbnail, which opens a catalogue list or search;
  - "PAINT · n" and a Finish control (Gloss, Metallic, Matte);
  - a 4-column grid of **round 90 dp medallions**. Each one shows the model in that paint on a paint-coloured glow, with the name below.
    - The selected medallion gets an Ion ring, a slight scale-up and an "ON" tag.
    - The last medallion is **Custom colour**.
  - "Use my own photo" and "Save vehicle".
- **Behaviour:**
  - Tapping a medallion recolours everything live.
  - Changing the model redraws the medallions and selects the model's first paint.
  - Changes are saved only when you tap Save.
  - The Garage is read-only while moving.
- **Phone:** preview, then selector, then a 4-wide grid, then Save.

### 5.4 Settings (`veltrix-v4.html#look`, `veltrix-v5.html#veh`, `veltrix-v6.html#s-driving` … `#s-about`, `#locked`)

- **Wide:** a group list (about 270 dp, icon tiles) next to a detail pane.
- **Phone:** list, then pushed screens.
- **Appearance:**
  - **Day/Night**, with four options:
    - **Auto:** sunset/sunrise at your location, and says so.
    - **Follow car:** the head unit's illumination signal. It is best effort; where the firmware hides the signal, the option explains that and Auto is used instead.
    - **Always day.**
    - **Always night.**
  - **Home layout:** Hero, Atlas or Cockpit.
  - **Style:** Midnight, Graphite or Daylight. These rename the existing `automotive`, `dark` and `light` modes.
  - **Accent swatches,** plus "Match my car".
  - **Toggles:**
    - speed-coloured gauge;
    - live car motion;
    - welcome screen;
    - full screen.
  - "Arrange tiles".
- **Driving:**
  - units;
  - speedometer source: Auto, Car computer or GPS;
  - density (Comfort or Compact);
  - motion (Full, Reduced or Off);
  - auto Driving mode;
  - default maps app;
  - OBD warnings while driving.
- **Media & start-up:**
  - preferred player;
  - volume shortcut;
  - launch on boot;
  - restore last screen;
  - Phone and Radio app choices.
- **My vehicle** (`veltrix-v5.html#veh`):
  - **Car card:** shows the car and has an **Open Garage** button.
  - **Connected to your car:**
    - OBD-II adapter (Bluetooth ELM327), with a state pill;
    - tyre pressure (TPMS) kit, with a state pill;
    - camera app (360° or reverse), chosen from installed apps.
  - **Reminders:** Documents and Fuel QR.
- **Places:**
  - Home and Work addresses, used by "Where to?" and the quick places;
  - weather place: my location, or a fixed place.
- **Status & permissions:** location, notification access (for media), Bluetooth, and what is stored on the device. A warning dot appears when something needs action.
- **About:**
  - version;
  - "Check for updates", which opens the install source. There is no self-updater in v1.
  - licences;
  - reset all settings, with a confirmation.
- **While moving:** a banner explains the locks. Locked rows are dimmed with a lock icon.

### 5.5 Documents and Fuel QR (`veltrix-v5.html#docs`)

**Documents** (left), one row per document:

- **Defaults:** revenue licence, insurance and emission test. You can add more.
- **Each row:**
  - a **countdown ring** of days left;
  - the name;
  - the expiry date;
  - the reminder schedule;
  - a state pill: VALID, DUE SOON (30 days or less), EXPIRED or NOT SET.
- **Ring colours:** green when valid, amber at 30 days or less, red when expired, dashed when not set.
- **Reminders:** local notifications at 30, 7 and 1 days before expiry, plus a status-bar badge while something is due.
- **Data:** dates only. A photo of the document is optional.

**Fuel QR** (right):

- the QR on white, with the plate number;
- **Replace QR**, which imports from a photo or screenshot and decodes it on the device;
- **Full screen**, which brightens the screen to full while open.

The QR is stored on the unit, works offline and is never uploaded.

### 5.6 Car health, OBD-II (`veltrix-v5.html#obd`)

- **Header:**
  - a connection pill: LIVE, CONNECTING, NOT SET UP or LOST;
  - the speedometer-source selector.
- **Reading tiles:** speed (with the GPS value alongside), coolant, 12 V battery and engine load. More standard PIDs, such as RPM, can be added the same way.
- **Fault codes:**
  - a "No fault codes" or fault list, with **Scan again**;
  - clearing codes needs a confirmation, because it resets the check-engine light.
- **Warnings while driving:** a toggle. Overheating, low voltage or a new code shows one short banner.
- **Not connected:** every tile shows "—" with "Connect an OBD-II adapter to see car data". Speed falls back to GPS.
- **Hybrids:** engine-off readings are expected and explained.

### 5.7 Media (`veltrix-v6.html#media`)

- **Hero panel:**
  - 300 dp art, the source, title and artist;
  - progress;
  - 72–92 dp controls;
  - a volume slider, where the platform allows it.
- **Right column:** installed media sources and Recently played.
- **Empty state:** "Nothing playing", with "Open \<preferred app\>".
- Builds on the in-progress `features/media` module.

### 5.8a Radio (`veltrix-v6.html#radio`)

- Internet radio: a now-playing card and favourite stations by category, plus "Add station".
- An "Open FM radio app" button for the head unit's own tuner.
- Offline: stations show "no connection"; the FM button stays available.

### 5.8 Navigation hand-off (`veltrix-v6.html#maps`)

- "Where to?" with a GPS accuracy chip, and search: voice while moving, keyboard when parked.
- Home and Work cards, quick places, and recent destinations.
- An "Open route in" panel: Google Maps or Waze.
- **No ETAs in v1.** The cards show the address only.

### 5.9 Apps (`veltrix-v5.html#apps`)

- **Top:** search; the app count; category chips with counts (All, VELTRIX, My apps, Car, Tools); a "Show system apps" switch, off by default.
- **VELTRIX tools** appear as apps with their own icons:
  - Documents;
  - Fuel QR;
  - Car health;
  - Internet radio;
  - Garage.
- **Car apps** come from the head unit: FM radio, Bluetooth, car settings, AV IN and so on.
  - **Builder:** classify them with a known-package list plus the user's own moves. Long-press offers "Move to…".
- **Pinned apps** feed the Favourites tile.
- **Icons:** 76 dp; 8 per row on wide screens, 4 on phones.
- **Capability:** uses `PlatformCapabilities.canListInstalledApps`. Desktop builds show VELTRIX tools only.

### 5.10 Vehicle and device status (`veltrix-v6.html#status`) and GPS status (`veltrix-v4.html#gps`)

**Status:**

- a summary chip ("4 of 6 sources available");
- cards for GPS, Compass, Bluetooth, Wi-Fi, OBD-II and Power. Each card shows a state pill, values, a one-line reason and one fixing action.

**GPS status:**

- accuracy, fix age, satellites used and in view;
- a per-satellite signal bar chart from Android's GNSS status;
- a plain-words explanation ("GPS is healthy…");
- "Location settings".

Where the platform hides GNSS detail, the chart is replaced by "not available on this device".

### 5.11 Driving mode (`veltrix-v6.html#drive`)

- **Left (chamfered):**
  - the time;
  - a 220 px speed and its source;
  - heading, trip and driving time;
  - a small car.
- **Right:** now playing, then two rows of 96 dp buttons:
  - prev, play/pause, next;
  - Home, Voice, Exit.
- No lists, no typing, no decorative motion.
- **Entry:** manual. It can also turn on automatically, but only with a real speed source.

### 5.12 Screen saver (`veltrix-v6.html#saver`)

- A dim clock and date, plus a weather and now-playing line.
- A faint car silhouette.
- The clock drifts each minute to prevent burn-in.
- It never runs while moving. The timeout uses `screenSaverTimeoutSeconds`.

---

## 6. Vehicle catalogue and recolouring

### 6.1 Catalogue entry

A catalogue entry is local, bundled data. Each entry holds:

- `id`, make, model, a `years` label and body type;
- `image`: a transparent side profile facing right, about 2100×720;
- `baseImage?`: a variant with the body lifted to near-white, for mid-tone cars;
- `paintMask`: the same size as the image, with alpha marking the body panels only;
- `paints[{name, argb}]`, with the first entry as the default.

The development catalogue has four cars:

| Car | Years shown |
|---|---|
| Toyota Aqua | 2011–2014 |
| Honda Vezel Hybrid | 2014–2021 |
| Toyota Raize | 2019– |
| Toyota Vitz Hybrid | 2014–2019 |

### 6.2 Rendering

Use one reusable `VehicleView(entry, paint, finish)` widget, stacked in this order:

1. The base image.
2. The paint, blended **multiply** and clipped to the mask. In Flutter that means a `CustomPainter` or `ShaderMask` with the mask as `dstIn`.
3. A finish filter:
   - **Gloss:** none.
   - **Metallic:** contrast ×1.12, saturation ×1.1, brightness ×1.04.
   - **Matte:** contrast ×0.86, saturation ×0.85.

"Original" is always available.

The same widget is used in Home (all layouts), Welcome, the Garage stage and medallions, the model selector, Settings › My vehicle, Driving mode and the Screen saver.

### 6.3 Masks and paint lists (owner's pick: **the builder makes them**)

- Masks start from the threshold script (bright, low-saturation pixels, minus the wheel discs) and need a **manual cleanup pass**.
- The builder drafts each model's paint list. **The owner verifies the paint names** before release.

### 6.4 User photo

"Use my own photo" replaces the car image everywhere. It has no mask, so the palette is disabled with an explanation.

### 6.5 Persistence

Add a `VehiclePreferences` group to `AppSettings`:

- `catalogueId`
- `paintArgb`
- `finish`
- `customPhotoPath?`
- `plate?`, used by Documents and Fuel QR

It follows the rule that every field has a default and unknown values fall back. Changes are saved when the user taps Save.

### 6.6 Shippable artwork (owner's pick)

- The four supplied car images visually match the reference app's renders, and that app watermarks them. They are for **development and mockups only and must never ship.**
- Release builds ship **original VELTRIX-drawn side profiles** with their own paint masks, made for the same four models. They use the same pipeline and the same `VehicleView`.
- Release builds also keep **"Use my own photo"**.
- Until the drawn art exists, release builds must not bundle the development images. **Builder:** keep them in a dev-only asset folder, excluded from release.

---

## 7. Honest data rules

| Situation | Display |
|---|---|
| No GPS fix / no speed source | `— km/h` muted, plus a "No GPS fix · Check status" chip |
| Map with no location or cache | Muted placeholder, "No location yet" |
| Offline | Weather marked paused; Wi-Fi `OFFLINE` with the reason |
| Nothing playing | "Nothing playing" + "Open \<app\>"; never fake controls |
| No OBD-II | `NOT SET UP` / "—" on every reading; speed from GPS |
| No TPMS kit | `NOT SET UP`; no pressures anywhere |
| GNSS detail hidden | "Not available on this device" instead of the chart |
| Document date not set | Dashed ring, `NOT SET` |
| Demo/mock repositories | Amber **DEMO DATA** badge on every affected panel |
| Paint preview | "Preview colour is approximate — not an exact factory paint match" |

---

## 8. Safety while moving

**What counts as moving:**

- A real speed source must report above a small threshold, using hysteresis. The builder chooses values around 8 km/h to start and 3 km/h for 5 s to stop.
- The speed source can be GPS or OBD, as set in Settings › Driving.
- With no speed source, nothing is locked.

**While moving:**

- the Garage is read-only;
- text entry becomes voice;
- configuration settings are locked;
- Documents and Fuel QR are view-only;
- Fuel QR full screen stays allowed;
- the screen saver is suppressed;
- Driving mode may turn on automatically.

---

## 9. Architecture fit

- **Feature modules:**
  - `vehicle`: catalogue, Garage, `VehicleView`, health/OBD, documents, fuel QR.
  - `navigation`.
  - `apps`.
  - `connectivity`: Status and GPS.
  - `driving_mode`.
  - `screen_saver`.
  - `welcome`.
  - `media` continues as it is.
  - Each follows the existing data → domain → presentation layout, with Cubits.
- **Home:** restructure into `StatusBar` + `Rail` + one of `HeroLayout`, `AtlasLayout` or `CockpitLayout`, with shared `MediaPanel` + `TileArea`. Reuse `DashboardGridView` inside `TileArea`.
- **Platform access** stays behind `PlatformCapabilities` and platform services:
  - installed apps;
  - media sessions;
  - the illumination signal;
  - GNSS status;
  - Bluetooth OBD;
  - local notifications.
  - Other targets compile and show unavailable states.
- **New dependencies** (builder's choice; must be licensed and offline-capable):
  - an OSM map tile renderer;
  - a QR decoder;
  - a local-notifications plugin;
  - a Bluetooth serial plugin for ELM327.
- **Responsive:** use the existing `Breakpoints` width and height classes.
  - **Primary target:** **1280×720** (16:9).
  - **Also verify:** **853×480** and 1280×480 (short landscape), portrait phone, and desktop.

---

## 10. First release scope (owner's pick)

**Phase 1:**

- **Home:** the Hero layout, with the status bar, rail, media panel and tile area.
- **Garage**, with `VehicleView` and recolouring.
- **Settings:** Appearance, Driving, My vehicle (car card and links), and About.
- **Status**, with GPS status.

**Later phases**, in suggested order:

1. Atlas and Cockpit layouts.
2. Apps by category.
3. Documents and Fuel QR.
4. Car health (OBD).
5. Navigation hand-off screen.
6. Driving mode.
7. Screen saver.
8. Welcome.
9. TPMS.

Media continues on its existing track.

---

## 11. Calls made during review (check these)

These came from the builder check and the mockup rounds. They are my calls, not the owner's.

- **Navigation:** hands off to Maps or Waze, with no live ETAs in v1.
- **Moving signal:** GPS speed counts, with hysteresis.
- **Follow car:** best effort. Auto falls back to sunset/sunrise.
- **Rail:** Home, Maps, Music, Phone, Radio, Apps, Settings. The Garage opens by tapping the car; Status opens from the status-bar pills.
- **Customization:** folds into Appearance.
- **Atlas and Cockpit on phones:** fall back to Hero.
- **Updates:** "Check for updates" opens the install source; there is no self-updater.
- **Car apps:** grouped by a known-package list plus the user's own moves.
- **Phone sync and licence screens:** left out.

## 12. Left to the builder

- **Font:** the condensed display font, which must be licensed.
- **Icons:** the icon set.
- **Polish:** tablet and desktop spacing; animation curves.
- **Garage on phones:** how the model list is presented.
- **Masks:** the cleanup tooling.
- **Sunset/sunrise:** the calculation method.
- **Dependencies:** the exact packages for maps, QR, notifications and Bluetooth (see 9).
- **Moving thresholds:** the exact values.
