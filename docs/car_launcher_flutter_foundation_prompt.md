# Project: Automotive Car Launcher – Flutter Foundation

Act as a Senior Flutter Software Architect.

I want to build a premium Automotive Car Launcher application using Flutter.

> **Important:** Do not start developing the Home Dashboard or any individual application features yet. First, create the complete project foundation with a scalable architecture.

## 1. Technology Stack

Use:

- Flutter and Dart
- BLoC / Cubit for state management
- Dio for HTTP networking
- GoRouter for navigation
- GetIt for dependency injection
- Injectable where appropriate
- SharedPreferences for simple local preferences
- Flutter Secure Storage for sensitive local data
- Freezed and JSON Serializable for models
- Pretty Dio Logger for development logging

Use stable, mutually compatible package versions.

## 2. Architecture

Implement a feature-first Clean Architecture structure.

Each feature should have:

```text
feature_name/
├── data/
│   ├── datasources/
│   ├── models/
│   └── repositories/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
└── presentation/
    ├── bloc/
    ├── pages/
    └── widgets/
```

Create shared application-level layers:

- `app/`
- `core/`
- `shared/`
- `features/`
- `assets/`

Keep features independent and maintainable. Avoid unnecessary abstractions.

## 3. Recommended Project Structure

```text
car_launcher/
├── android/
├── ios/
├── macos/
├── windows/
├── linux/
├── assets/
│   ├── images/
│   ├── icons/
│   ├── fonts/
│   └── wallpapers/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── router/
│   │   ├── theme/
│   │   └── config/
│   ├── core/
│   │   ├── constants/
│   │   ├── errors/
│   │   ├── network/
│   │   ├── di/
│   │   ├── storage/
│   │   ├── extensions/
│   │   ├── utils/
│   │   └── responsive/
│   ├── shared/
│   │   ├── widgets/
│   │   ├── models/
│   │   └── components/
│   └── features/
│       ├── dashboard/
│       ├── media/
│       ├── navigation/
│       ├── connectivity/
│       ├── vehicle/
│       ├── apps/
│       ├── customization/
│       ├── voice_assistant/
│       ├── driving_mode/
│       ├── settings/
│       └── screen_saver/
├── test/
├── pubspec.yaml
└── README.md
```

Adjust this structure when there is a clear technical reason, and document the reason.

## 4. Responsive Architecture

The application should support, where the target platform permits:

- Android phones
- Android tablets
- iPads
- Android head units
- POS displays
- Laptop screens
- Desktop monitors, including 24-inch and 32-inch displays
- macOS, Windows and Linux

Requirements:

- Portrait and landscape orientations.
- Responsive breakpoints.
- Adaptive layouts based on available screen dimensions.
- Support different screen aspect ratios and pixel densities.
- Avoid fixed dimensions for primary layouts.
- Do not simply stretch mobile layouts on desktop.
- Create reusable responsive utilities and layout components.

Keep platform-specific functionality isolated so unsupported platform features do not break other builds.

## 5. Theme System

Create a centralized theme architecture.

Support:

- Dark theme
- Light theme
- Automotive dark theme as the default
- Configurable accent colors
- Typography system
- Spacing system
- Border-radius system
- Reusable button styles
- Reusable card styles
- Reusable input styles

Keep the design system consistent across all features.

## 6. Network Layer

Configure Dio centrally.

Implement:

- Base URL configuration
- Connection, send and receive timeouts
- Request and response interceptors
- Centralized error handling
- Authentication interceptor structure, ready for future use
- Request logging in debug mode only
- Consistent API response handling

Do not hardcode API URLs, credentials or secrets. The application must work without a backend initially.

## 7. Dependency Injection

Configure GetIt.

Register:

- Dio
- Network services
- Local storage services
- Repositories
- Application services
- Feature dependencies

Keep dependency registration centralized and testable. Use code generation only where it provides a clear benefit.

## 8. Routing

Configure GoRouter.

Create:

- Application entry route
- Initial loading route
- Settings placeholder route
- Placeholder routes for future features

Use a scalable route organization. Do not implement feature screens yet.

## 9. Local Storage

Create reusable storage services.

Support persistence for:

- Theme preferences
- Dashboard preferences
- User interface preferences
- Favorite application settings
- General application settings

Use secure storage only for sensitive information. Keep storage implementations behind abstractions where appropriate.

## 10. Application Foundation

Implement:

- `main.dart`
- Application initialization
- Dependency initialization
- Global error handling
- Theme initialization
- Router initialization
- Application lifecycle handling
- Logging configuration

Create a minimal initialization screen that demonstrates application startup, theme loading, routing and responsive behavior. Do not build the actual Home Dashboard yet.

## 11. Code Quality

Requirements:

- Null safety
- Strong typing
- SOLID principles where appropriate
- Clean Architecture
- Reusable components
- No unnecessary abstractions
- No duplicate code
- Meaningful naming
- Proper error handling
- Unit-testable business logic

## 12. Testing

Create initial tests for:

- Application initialization
- Dependency injection
- Routing
- Theme configuration
- Responsive utilities
- Storage services

Mock external dependencies in unit tests.

## 13. Documentation

Create `README.md` containing:

- Project overview
- Technology stack
- Architecture explanation
- Folder structure
- Installation instructions
- Build commands
- Code generation commands
- Testing instructions
- Supported platforms and known platform limitations

## 14. Execution Rules

1. Inspect the existing repository before making changes.
2. If the repository is empty, initialize the Flutter project.
3. Do not overwrite existing working configurations unnecessarily.
4. Create the complete foundation before implementing features.
5. Run `flutter pub get`.
6. Run code generation where required.
7. Run `flutter analyze`.
8. Run available tests.
9. Fix compilation and analysis errors.
10. Report completed work and remaining limitations.

## Out of Scope for This Phase

Do not implement:

- Home Dashboard functionality
- Music Player
- Navigation functionality
- OBD2 functionality
- Voice Assistant
- Connectivity controls
- Other individual Car Launcher features

The objective is to deliver a clean, scalable, responsive Flutter foundation using **BLoC and Dio**, ready for future Car Launcher modules.
