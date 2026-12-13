# VELTRIX — project instructions

## UI must follow the approved mockups

Every screen, panel or widget you build or change must follow the VELTRIX mockups. Match their layout, structure, colours, spacing, type, states and behaviour notes. Don't invent a different look, and don't fall back to a generic Material layout.

**Where to see them:**

- **Live overview:** http://localhost:59361/ (the brainstorm preview server). The all-screens page shows all 26 screens, numbered in the order a driver meets them. Click a screen to open it full size.
- **Files (always available):** `.superpowers/mockups/`. The folder is git-ignored and local only.
  - `all-screens.html`: the overview page.
  - `veltrix-v4.html`: the Home layouts (Hero, Atlas, Cockpit), Welcome, GPS status and Settings › Appearance.
  - `garage-v3.html`: the Garage, with round paint medallions.
  - `veltrix-v5.html`: Settings › My vehicle, Documents & Fuel QR, Car health (OBD-II) and All apps.
  - `veltrix-v6.html`: Maps, Music, Radio, Vehicle & device status, Driving mode, Screen saver; Settings › Driving, Media & start-up, Places, Status & permissions and About; Home with nothing available; Settings locked while moving (superseded: Settings never lock, see below).
  - `other-screens.html`: older 1440×540 drafts, replaced by `veltrix-v6.html`. Don't build from it.
  - `home-v2.html`: Home on short screens (1280×480) and phones.
- **If the server isn't running,** start it:
  - `bash ~/.claude/plugins/cache/claude-plugins-official/superpowers/*/skills/brainstorming/scripts/start-server.sh --project-dir "$PWD" --foreground`. Run it in the background.
  - Copy `.superpowers/mockups/*` into the `content/` folder it prints. Copy `all-screens.html` last so it is the page shown.
  - Or open the HTML files directly. Car images load only through the server.

**Rules:**

- **Primary target:** a 16:9 landscape head unit at 1280×720. Also check 1280×480 / 853×480 short landscape, portrait phones and desktop, as in `home-v2.html` and the responsive rules in the spec.
- **Mockups vs the spec:** the written spec is [docs/superpowers/specs/2026-12-12-veltrix-ui-ux-design.md](docs/superpowers/specs/2026-12-12-veltrix-ui-ux-design.md). The newer mockup wins (v6 > v5 > v4 > others). Only the screens on the numbered overview page count.
- **Where a mockup is silent:** use the design system (`flutter-design-system` skill) and the closest mockup screen. Note the gap in your summary.
- **If a mockup asks for something the code can't honestly do** (fake data, unsupported platform), keep the honest-data rule. Show `—`, NOT SET UP, or the DEMO DATA badge, and say so.
- **When a mockup changes:** update `.superpowers/mockups/` and the overview page together.

## Never copy the reference app

The owner's Drive Launcher screenshots are inspiration only. Never copy its layout, orange palette, typography, icons, labels, settings layout, artwork or car renders. VELTRIX keeps:

- the Ion accent `#00D1FF`;
- midnight-navy surfaces;
- the chamfered top-right hero corner;
- the ring turntable under the car;
- round paint medallions.

The four car images in the mockups match that app's renders. They are for development and mockups only and **must never ship** in a release build.

## Honest data and driving safety

- Every live value is real, or clearly marked unavailable or demo.
- **Settings and the Garage never lock while driving** (owner decision, 2026-12-13). Every setting, the Garage pickers and their dialogs stay usable while the car is moving. Don't add `MovingLock`-style locks, a "locked while you drive" banner or a Moving chip to them. This overrides mockup 24 and the moving-lock rules in spec section 8 for these screens.

See the spec, sections 7 and 8.
