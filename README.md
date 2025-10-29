# ShiftTracker - Flutter Application

A comprehensive shift management application built with Flutter, designed to streamline employee time tracking, shift scheduling, and workforce administration.

## 🚀 Features

- ✨ Modern Flutter UI with Material Design 3
- 🎨 Light/Dark theme support
- 🌍 Multi-language support (Russian, English)
- 🏗️ Clean Architecture implementation
- 🔄 State management with Riverpod
- 🗺️ Navigation with go_router
- ☁️ Supabase backend integration
- 💾 Local storage with Hive
- 🔐 Secure storage for sensitive data
- 📱 Responsive design

## 📋 Prerequisites

Before you begin, ensure you have the following installed:

- Flutter SDK (3.35.7 or later)
- Dart SDK (3.9.2 or later)
- Android Studio / Xcode for mobile development
- Git

## 🛠️ Getting Started

### 1. Clone the Repository

```bash
cd shift_tracker
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Configure Environment

Update the Supabase configuration in `lib/config/env_config.dart`:

```dart
factory EnvConfig.dev() {
  return const EnvConfig(
    environment: Environment.dev,
    supabaseUrl: 'YOUR_SUPABASE_URL',
    supabaseAnonKey: 'YOUR_SUPABASE_ANON_KEY',
    enableLogging: true,
  );
}
```

### 4. Generate Code

Generate localization and Riverpod code:

```bash
# Generate localization files
flutter gen-l10n

# Generate Riverpod providers
dart run build_runner build --delete-conflicting-outputs
```

### 5. Run the Application

```bash
# Run on connected device or emulator
flutter run

# Run on specific device
flutter run -d <device_id>

# Run in release mode
flutter run --release
```

## 📁 Project Structure

```
lib/
├── app/                        # Application-level configuration
│   ├── app.dart               # Root MaterialApp widget
│   ├── router.dart            # Go_router configuration
│   └── theme/                 # Theme configuration
│       ├── app_colors.dart
│       ├── app_theme.dart
│       ├── app_text_styles.dart
│       └── theme_provider.dart
├── config/                     # Environment configuration
│   └── env_config.dart
├── core/                       # Shared infrastructure
│   ├── constants/
│   │   └── app_constants.dart
│   ├── errors/
│   │   ├── exceptions.dart
│   │   └── failures.dart
│   ├── network/
│   │   └── supabase_client.dart
│   ├── utils/
│   │   └── responsive_helper.dart
│   └── widgets/
│       ├── custom_button.dart
│       ├── error_view.dart
│       └── loading_indicator.dart
├── features/                   # Feature modules (clean architecture)
│   ├── auth/
│   ├── employee/
│   ├── admin/
│   ├── shared/
│   └── home/
│       └── home_screen.dart
├── l10n/                       # Localization files
│   ├── app_en.arb
│   └── app_ru.arb
└── main.dart                   # Application entry point
```

## 🏛️ Architecture

The project follows **Clean Architecture** principles with a **feature-first** approach:

### Layers

1. **Presentation Layer**: UI components, screens, and widgets
2. **Domain Layer**: Business logic, entities, and use cases
3. **Data Layer**: Data sources, repositories, and models

### Key Principles

- **Separation of Concerns**: Each layer has distinct responsibilities
- **Dependency Rule**: Inner layers know nothing about outer layers
- **Feature-First**: Code organized by features rather than technical layers
- **Testability**: Business logic is easily testable

## 🎨 Theming

The app supports light and dark themes that can be toggled at runtime:

- Access theme toggle from the app bar menu
- Themes persist across app restarts
- System theme mode available

## 🌍 Localization

Currently supported languages:

- Russian (ru) - Default
- English (en)

### Adding New Translations

1. Create a new ARB file in `lib/l10n/` (e.g., `app_es.arb`)
2. Add translations using the same keys as existing files
3. Update `supportedLocales` in `lib/app/app.dart`
4. Run `flutter gen-l10n` to generate the code

### Using Translations in Code

```dart
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

final l10n = AppLocalizations.of(context)!;
Text(l10n.welcome);
```

## 🔧 Development Scripts

### Code Generation

```bash
# Watch for changes and auto-generate
dart run build_runner watch --delete-conflicting-outputs

# One-time generation
dart run build_runner build --delete-conflicting-outputs
```

### Testing

```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Run specific test file
flutter test test/path/to/test_file.dart
```

### Code Quality

```bash
# Analyze code
flutter analyze

# Format code
dart format .

# Check for outdated packages
flutter pub outdated
```

### Build

```bash
# Build APK (Android)
flutter build apk

# Build App Bundle (Android)
flutter build appbundle

# Build iOS
flutter build ios
```

## 📦 Key Dependencies

| Package | Purpose |
|---------|---------|
| flutter_riverpod | State management |
| riverpod_annotation | Code generation for Riverpod |
| go_router | Navigation and routing |
| supabase_flutter | Backend services |
| hive | Local database |
| flutter_secure_storage | Secure credential storage |
| shared_preferences | User preferences |
| intl | Internationalization |
| geolocator | Location services |
| permission_handler | Runtime permissions |

## 🔐 Environment Configuration

The app supports multiple environments:

- **Development**: `EnvConfig.dev()`
- **Staging**: `EnvConfig.staging()`
- **Production**: `EnvConfig.prod()`

Set the environment in `lib/main.dart`:

```dart
void main() async {
  EnvConfig.current = EnvConfig.dev(); // or .staging() or .prod()
  // ...
}
```

## 🧪 Testing Strategy

### Unit Tests
Test business logic in isolation (use cases, providers)

### Widget Tests
Test UI components and interactions

### Integration Tests
Test complete user flows

## 📱 Platform Support

- ✅ iOS
- ✅ Android
- 🚧 Web (future)
- 🚧 Desktop (future)

## 🚀 CI/CD

(To be configured)

- Automated testing on PR
- Code quality checks
- Build verification
- Deployment pipelines

## 🤝 Contributing

1. Create a feature branch from `main`
2. Follow the existing code structure and conventions
3. Write tests for new features
4. Ensure all tests pass
5. Submit a pull request

## 📝 Code Style

- Follow [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines
- Use `dart format` for consistent formatting
- Run `flutter analyze` before committing
- Add meaningful comments for complex logic
- Use descriptive variable and function names

## 🐛 Troubleshooting

### Build Runner Issues

```bash
# Clean and rebuild
flutter clean
flutter pub get
dart run build_runner clean
dart run build_runner build --delete-conflicting-outputs
```

### Localization Not Working

```bash
# Regenerate localization files
flutter gen-l10n
flutter clean
flutter pub get
```

### Supabase Connection Issues

- Verify your Supabase URL and keys in `env_config.dart`
- Check network connectivity
- Review Supabase project status

## 📚 Additional Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Riverpod Documentation](https://riverpod.dev/)
- [Supabase Documentation](https://supabase.com/docs)
- [Project Architecture Document](../docs/architecture.md)

## 📄 License

[Add your license information here]

## 👥 Team

[Add your team information here]

## 📧 Support

For issues and questions, please create an issue in the repository.

---

Built with ❤️ using Flutter
