# Changelog

All notable changes to the ShiftTracker project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2024-10-29

### Added
- Initial Flutter project setup with iOS and Android targets
- Clean architecture folder structure with feature-first approach
- State management using Riverpod 2.x with code generation
- Navigation setup using go_router 14.x
- Theme system with light/dark mode support
- Theme persistence using SharedPreferences
- Material Design 3 implementation
- Custom color palette and typography system
- Localization support for Russian (default) and English
- ARB file-based internationalization
- Environment configuration for dev/staging/prod
- Supabase client initialization
- Core error handling (Failures and Exceptions)
- Reusable widgets (LoadingIndicator, ErrorView, CustomButton)
- Responsive helper utilities
- Home screen with theme toggle demonstration
- Comprehensive README documentation
- Frontend setup guide in docs/frontend/setup.md
- Example environment configuration file
- Widget test suite
- Git ignore configuration for Flutter projects

### Technical Details
- Flutter SDK: 3.35.7
- Dart SDK: 3.9.2
- State Management: Riverpod with AsyncValue for async operations
- Navigation: Declarative routing with go_router
- Backend Integration: Supabase Flutter SDK
- Local Storage: Hive, flutter_secure_storage, shared_preferences
- Code Generation: build_runner for Riverpod providers
- Testing: Flutter test framework with widget tests

### Project Structure
```
lib/
├── app/                    # Application-level configuration
│   ├── app.dart           # Root MaterialApp widget
│   ├── router.dart        # Navigation configuration
│   └── theme/             # Theme system
├── config/                # Environment configuration
├── core/                  # Shared infrastructure
│   ├── constants/         # App-wide constants
│   ├── errors/            # Error handling
│   ├── network/           # Network clients
│   ├── utils/             # Utility functions
│   └── widgets/           # Reusable widgets
├── features/              # Feature modules
│   └── home/              # Home screen feature
└── l10n/                  # Localization files
```

### Dependencies Highlights
- flutter_riverpod: ^2.6.1
- riverpod_annotation: ^2.6.1
- go_router: ^14.6.2
- supabase_flutter: ^2.9.1
- hive: ^2.2.3
- flutter_secure_storage: ^9.2.2
- shared_preferences: ^2.3.3
- intl: ^0.20.2
- geolocator: ^13.0.2
- permission_handler: ^11.3.1

### Notes
- Project initialized with null safety enabled
- Clean architecture layers ready for feature implementation
- Placeholder home screen demonstrates theming and localization
- Supabase initialization handles connection failures gracefully
- Ready for subsequent feature development

---

## [Unreleased]

### Planned Features
- Authentication module (login, register, password reset)
- Employee check-in/check-out functionality
- Shift scheduling interface
- Calendar views for shifts
- Profile management
- Admin dashboard
- Employee management for admins
- Shift request system
- Reporting and analytics
- Push notifications
- Offline mode with sync queue
- Biometric authentication
- Real-time updates via Supabase
