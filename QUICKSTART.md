# ShiftTracker - Quick Start Guide

Get up and running with ShiftTracker in 5 minutes!

## Prerequisites

✅ Flutter SDK 3.35.7 or later installed  
✅ Dart SDK 3.9.2 or later (comes with Flutter)  
✅ Android Studio or Xcode for mobile development  
✅ A code editor (VS Code or Android Studio recommended)

## Installation Steps

### 1. Get Dependencies

```bash
flutter pub get
```

### 2. Generate Required Code

```bash
# Generate localization files
flutter gen-l10n

# Generate Riverpod providers
dart run build_runner build --delete-conflicting-outputs
```

### 3. Configure Supabase (Optional for now)

Edit `lib/config/env_config.dart` and add your Supabase credentials:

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

> **Note**: The app will run without Supabase configured, but backend features won't work.

### 4. Run the App

```bash
# List available devices
flutter devices

# Run on default device
flutter run

# Run on specific device
flutter run -d <device-id>
```

## First Launch

When you first run the app, you'll see:

- 🏠 A home screen with the ShiftTracker logo
- 🎨 A theme toggle button in the app bar (try switching between light/dark!)
- ✅ Status indicators showing:
  - Flutter Project Initialized
  - Theme System Active
  - Localization Configured
  - Supabase Ready

## Exploring the App

### Toggle Theme

Tap the theme icon in the app bar to switch between:
- ☀️ Light mode
- 🌙 Dark mode
- 🔄 System default

Your choice is saved automatically!

### Check Localization

The app currently displays Russian text by default. You can:
- View Russian translations in `lib/l10n/app_ru.arb`
- View English translations in `lib/l10n/app_en.arb`
- Add more languages by creating new ARB files

## Development Workflow

### Making Changes

1. Edit your Dart files
2. Save (hot reload happens automatically)
3. See changes instantly in the running app!

### Adding New Features

Follow the clean architecture structure:

```
lib/features/your_feature/
├── data/
│   ├── datasources/
│   ├── models/
│   └── repositories/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
└── presentation/
    ├── providers/
    ├── screens/
    └── widgets/
```

### Common Commands

```bash
# Hot reload (press 'r' in terminal)
r

# Hot restart (press 'R' in terminal)
R

# Check for issues
flutter analyze

# Format code
dart format .

# Run tests
flutter test

# Clean build
flutter clean && flutter pub get
```

## Next Steps

Now that your app is running, you can:

1. ✨ **Add Authentication**: Implement login/register screens
2. 👤 **Create User Profiles**: Add profile management
3. ⏰ **Build Check-in Feature**: Add shift tracking
4. 📅 **Design Schedule Views**: Create calendar interface
5. 📊 **Add Reports**: Implement analytics

## Project Structure Overview

```
lib/
├── app/                    # App configuration & theme
├── config/                 # Environment settings
├── core/                   # Shared code (widgets, utils, errors)
├── features/               # Feature modules (add yours here!)
│   └── home/              # Example home screen
├── l10n/                  # Translations
└── main.dart              # App entry point
```

## Getting Help

- 📖 Read the full [README.md](README.md)
- 🏗️ Check the [architecture docs](docs/architecture.md)
- 🔧 See [setup guide](docs/frontend/setup.md)
- 📝 Review the [CHANGELOG.md](CHANGELOG.md)

## Troubleshooting

### Build Errors?

```bash
flutter clean
flutter pub get
dart run build_runner clean
dart run build_runner build --delete-conflicting-outputs
```

### Localization Issues?

```bash
flutter gen-l10n
flutter clean
flutter pub get
```

### Can't Run on Device?

```bash
# Check connected devices
flutter devices

# Check Flutter setup
flutter doctor -v
```

## Happy Coding! 🚀

You're all set to start building features for ShiftTracker!

Remember to:
- ✅ Run `flutter analyze` before committing
- ✅ Write tests for new features
- ✅ Follow the existing code structure
- ✅ Keep commits small and focused

---

**Need help?** Create an issue in the repository or check the documentation.
