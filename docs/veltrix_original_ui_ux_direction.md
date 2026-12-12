# VELTRIX — Original Automotive Launcher UI/UX Direction

## Project Context

Build **VELTRIX**, an original premium automotive launcher using Flutter, BLoC and Dio.

The attached Drive Launcher screenshots are **visual references for the type of experience and feature depth only**. They are from a third-party commercial application. Use them to understand the desired automotive infotainment experience, but do not reproduce that application's interface.

The goal is to create a distinct VELTRIX identity that feels polished, practical and suitable for a real vehicle head unit.

## 1. Design Goals

Create an automotive-first interface that is:

- Premium, modern and visually distinctive.
- Easy to understand at a glance.
- Optimized primarily for landscape Android head-unit displays.
- Responsive on phones, tablets, POS displays and desktop-sized screens.
- Configurable without overwhelming the driver.
- Consistent across dashboard, settings and feature screens.

Do not treat this as a generic mobile app enlarged to fit a car display.

## 2. Reference-Inspired Capabilities

Use the screenshots as inspiration for the following capability groups. Design each one with VELTRIX's own layout, visual language and interaction patterns.

### Main dashboard

Consider including:

- Greeting and date/time.
- A vehicle identity area with selected car model and a vehicle illustration.
- Speed display, with units and a clear unavailable state when no reliable speed source exists.
- Trip distance and elapsed driving time when available.
- Compass heading when location/sensor permission is available.
- Weather summary when configured and online.
- Current media information and large playback controls.
- Navigation search and saved destinations.
- Quick access to frequently used launcher sections.
- Customizable bottom or side navigation appropriate to screen size.

Prioritize essential information. Do not cram every available widget onto one screen.

### Vehicle appearance / garage

Create a vehicle personalization experience where users can:

- Select a vehicle make, model and year from a structured catalogue.
- Select a supported exterior color.
- Preview the selected vehicle in the dashboard.
- Use a user-provided vehicle image where supported.
- Reset or change the selected vehicle.

Use original, licensed or user-provided vehicle artwork. Do not extract or reuse vehicle renders from the reference application. Do not imply that a color preview is an exact factory paint representation unless verified.

### Appearance and themes

Provide a dedicated appearance area with:

- Automatic theme.
- Follow supported vehicle/head-unit day-night signals where the platform exposes them.
- Always Day.
- Always Night.
- Original VELTRIX visual styles.
- Accent color selection.
- Dashboard background selection.
- Widget visibility and arrangement preferences.

Create original theme names and visual treatments. Do not reuse the reference application's style names or copy its exact theme previews.

### Driving preferences

Consider settings for:

- Speed unit (km/h or mph).
- Distance unit.
- Compass and trip display preferences.
- Dashboard information density.
- Safe, restrained motion effects.
- Full-screen mode where supported.
- Driving-focused simplified interface.

Any animated vehicle movement or driving visualization must be clearly decorative unless driven by real sensor/vehicle data. Never present simulated values as live vehicle information.

### Music and startup

Consider:

- Preferred media application.
- Media controls and current playback information.
- Media volume shortcut where supported.
- Startup behavior preferences.
- Optional restore-last-screen behavior.

Use Android media sessions and supported platform APIs for actual playback state. Do not create fake media controls.

### Vehicle and device status

Consider dedicated status screens for:

- GPS/location permission and signal availability.
- Location accuracy and last update time when available.
- Sensor availability.
- Bluetooth and Wi-Fi status.
- OBD-II connection status when an adapter is configured.
- Diagnostics and clear explanations when a data source is unavailable.

Do not claim to read vehicle ECU information unless a real compatible data source is connected. Do not expose privileged system controls that Android does not permit.

### Settings information architecture

Create an original settings experience with clear groups, for example:

- Appearance
- Driving
- Media and startup
- My vehicle
- Connectivity
- Permissions and privacy
- Application

These are suggested groups, not a requirement to imitate the reference application's settings screen.

## 3. Original Visual Identity

Create a new visual system for VELTRIX.

Suggested direction:

- Brand: VELTRIX
- Product descriptor: Automotive Launcher
- Mood: premium, precise, confident and modern
- Base surfaces: deep graphite / midnight navy, with a carefully designed light theme
- Accent: choose a distinctive VELTRIX palette; do not copy the reference application's orange accent
- Typography: highly legible, clear numeric hierarchy and restrained use of condensed display typography
- Shapes: a consistent original corner-radius and panel system
- Icons: use a consistent licensed icon set or original icons
- Motion: subtle, purposeful and configurable

Do not copy the reference screenshots pixel-for-pixel. In particular, do not reproduce their exact screen composition, widget positions, color palette, typography, icons, illustrations, logo, product name, labels, settings layout, car artwork, radio artwork or background imagery.

Create a recognizable VELTRIX interface rather than a reskin of the third-party app.

## 4. Responsive Layout Requirements

Design around available logical screen size and aspect ratio, not device marketing labels.

Provide deliberate layouts for:

- Wide landscape head units.
- Compact landscape displays.
- Portrait phones.
- Tablets.
- POS and desktop-sized displays.

Requirements:

- Use adaptive breakpoints and layout constraints.
- Keep essential controls within comfortable touch targets.
- Avoid tiny text and tightly packed controls.
- Reflow or rearrange dashboard sections instead of stretching them.
- Support safe areas, cutouts and system insets.
- Ensure settings remain usable on both wide and narrow screens.
- Test multiple aspect ratios and display densities.

Landscape automotive head-unit mode is the primary design target, but it must not break other supported form factors.

## 5. Interaction and Safety

- Keep frequently used actions easy to reach.
- Avoid complex multi-step interactions on the driving dashboard.
- Provide clear selected, disabled, loading and unavailable states.
- Use confirmation for destructive or consequential settings.
- Do not encourage text entry or complex configuration while driving.
- Respect Android permissions, background execution limits and platform restrictions.
- Clearly distinguish real, estimated, demo and unavailable data.

Follow applicable car-interface safety guidance. For example, Google's Android for Cars visual principles emphasize glanceable content, legible text and large touch targets. Validate the requirements for the actual deployment model; a third-party Android launcher is not automatically an Android Automotive OS app.

## 6. Flutter Implementation Constraints

The application uses:

- Flutter and Dart.
- BLoC/Cubit for state management.
- Dio for HTTP networking.
- GoRouter for navigation.
- GetIt for dependency injection.

Implementation expectations:

- Keep UI, state management and data access separated.
- Build reusable dashboard panels, status indicators, controls and settings components.
- Keep feature modules independent.
- Use mock/demo repositories only for development previews, and label demo data clearly.
- Do not put business logic inside widgets.
- Do not add a backend dependency for features that can work locally.
- Keep Android-specific integrations behind platform services so other Flutter targets can compile where supported.

## 7. Suggested Design and Delivery Workflow

1. Inspect the existing VELTRIX Flutter foundation before changing files.
2. Extract the user's functional goals from the reference screenshots.
3. Propose an original VELTRIX information architecture.
4. Define design tokens: colors, typography, spacing, radii, elevation and touch targets.
5. Create wireframes for the wide landscape dashboard and settings.
6. Create responsive variants for compact and portrait screens.
7. Implement the UI using reusable Flutter components and BLoC/Cubit.
8. Connect only data sources that are genuinely available.
9. Test layouts at multiple sizes and aspect ratios.
10. Run `flutter analyze` and tests, then report limitations and unfinished integrations.

## 8. Acceptance Criteria

The result is acceptable when:

- It clearly feels like a premium automotive launcher.
- It captures the desired feature richness without copying the third-party interface.
- VELTRIX has its own recognizable visual identity.
- The wide landscape dashboard is polished and usable.
- Settings and vehicle personalization are coherent and responsive.
- All displayed live values come from real sources or are explicitly marked as demo/unavailable.
- Unsupported platform capabilities fail gracefully with clear explanations.
- The implementation fits the existing Flutter + BLoC + Dio project architecture.

## Important Final Instruction

Treat the attached screenshots as **inspiration, not a UI template**. Do not trace, clone, recreate or closely imitate the third-party product. Design a new, original VELTRIX automotive launcher with comparable usefulness and polish.
