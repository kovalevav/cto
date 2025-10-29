# ShiftTracker Frontend Setup Guide

## Overview

This document provides detailed setup instructions for the ShiftTracker Flutter mobile application.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Initial Setup](#initial-setup)
3. [Development Environment](#development-environment)
4. [Project Structure](#project-structure)
5. [Configuration](#configuration)
6. [Running the Application](#running-the-application)
7. [Development Workflow](#development-workflow)
8. [Troubleshooting](#troubleshooting)

## Prerequisites

### Required Software

- **Flutter SDK**: Version 3.35.7 or later
  - Installation: https://docs.flutter.dev/get-started/install
- **Dart SDK**: Version 3.9.2 or later (included with Flutter)
- **Git**: Latest version
- **IDE**: Visual Studio Code or Android Studio
  - VS Code Extensions:
    - Flutter
    - Dart
    - Flutter Riverpod Snippets
  - Android Studio Plugins:
    - Flutter
    - Dart

### Platform-Specific Requirements

#### For iOS Development
- macOS
- Xcode 15.0 or later
- CocoaPods
- iOS Simulator or physical iOS device

#### For Android Development
- Android Studio
- Android SDK 21 or later
- Android Emulator or physical Android device

## Initial Setup

### 1. Clone the Repository

```bash
git clone <repository-url>
cd shift_tracker
```

### 2. Install Flutter Dependencies

```bash
flutter pub get
```

### 3. Verify Flutter Installation

```bash
flutter doctor -v
```

Address any issues reported by `flutter doctor`.

### 4. Generate Required Code

```bash
# Generate localization files
flutter gen-l10n

# Generate Riverpod and other code
dart run build_runner build --delete-conflicting-outputs
```

## Development Environment

### IDE Configuration

#### Visual Studio Code

1. Install recommended extensions
2. Add to `.vscode/settings.json`:

```json
{
  "dart.lineLength": 80,
  "editor.rulers": [80],
  "editor.formatOnSave": true,
  "[dart]": {
    "editor.formatOnSave": true,
    "editor.selectionHighlight": false,
    "editor.suggest.snippetsPreventQuickSuggestions": false,
    "editor.suggestSelection": "first",
    "editor.tabCompletion": "onlySnippets",
    "editor.wordBasedSuggestions": "off"
  }
}
```

#### Android Studio

1. Enable Dart Analysis
2. Set code style to follow Dart guidelines
3. Enable auto-import for Dart files

## Project Structure

```
shift_tracker/
├── android/                    # Android platform code
├── ios/                        # iOS platform code
├── lib/
│   ├── app/                    # App-level configuration
│   │   ├── app.dart           # Root widget
│   │   ├── router.dart        # Navigation config
│   │   └── theme/             # Theme configuration
│   ├── config/                # Environment config
│   ├── core/                  # Shared utilities
│   │   ├── constants/
│   │   ├── errors/
│   │   ├── network/
│   │   ├── utils/
│   │   └── widgets/
│   ├── features/              # Feature modules
│   │   ├── auth/
│   │   ├── employee/
│   │   ├── admin/
│   │   ├── shared/
│   │   └── home/
│   ├── l10n/                  # Localization files
│   └── main.dart              # Entry point
├── test/                      # Test files
├── assets/                    # Static assets
│   ├── images/
│   └── icons/
├── docs/                      # Documentation
├── pubspec.yaml               # Dependencies
└── README.md                  # Project README
```

## Configuration

### Environment Configuration

Update `lib/config/env_config.dart` with your Supabase credentials:

```dart
factory EnvConfig.dev() {
  return const EnvConfig(
    environment: Environment.dev,
    supabaseUrl: 'https://your-project.supabase.co',
    supabaseAnonKey: 'your-anon-key-here',
    enableLogging: true,
  );
}
```

### Supabase Setup

1. Create a Supabase project at https://supabase.com
2. Copy your project URL and anon key
3. Update the configuration in `env_config.dart`
4. Configure Row Level Security policies as per backend requirements

### Platform-Specific Configuration

#### Android

Update `android/app/build.gradle`:

```gradle
android {
    compileSdkVersion 34
    
    defaultConfig {
        applicationId "com.shifttracker.shift_tracker"
        minSdkVersion 21
        targetSdkVersion 34
    }
}
```

#### iOS

Update `ios/Runner/Info.plist` for permissions:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs your location to verify shift check-ins</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>This app needs your location to track shifts</string>
```

## Running the Application

### Development Mode

```bash
# Run on connected device
flutter run

# Run on specific device
flutter devices  # List available devices
flutter run -d <device-id>

# Run with hot reload enabled (default)
flutter run
```

### Debug vs Release

```bash
# Debug mode (default)
flutter run

# Profile mode (for performance testing)
flutter run --profile

# Release mode
flutter run --release
```

### Device Selection

```bash
# List connected devices
flutter devices

# Run on Android emulator
flutter run -d emulator-5554

# Run on iOS simulator
flutter run -d iPhone

# Run on physical device
flutter run -d <device-id>
```

## Development Workflow

### 1. Code Generation

When adding new Riverpod providers:

```bash
# Watch mode (auto-regenerate on file changes)
dart run build_runner watch --delete-conflicting-outputs

# One-time generation
dart run build_runner build --delete-conflicting-outputs
```

### 2. Localization

When adding new translations:

1. Update ARB files in `lib/l10n/`
2. Run: `flutter gen-l10n`
3. Restart the app

### 3. Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test
flutter test test/features/auth/auth_test.dart
```

### 4. Code Quality

```bash
# Analyze code
flutter analyze

# Format code
dart format .

# Check for outdated packages
flutter pub outdated

# Update packages
flutter pub upgrade
```

### 5. Building

```bash
# Android APK
flutter build apk

# Android App Bundle (for Play Store)
flutter build appbundle

# iOS (requires macOS)
flutter build ios

# Build with flavor
flutter build apk --flavor dev
```

## Development Scripts

Create these helper scripts in the project root:

### `scripts/generate.sh`

```bash
#!/bin/bash
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
echo "Code generation complete!"
```

### `scripts/clean.sh`

```bash
#!/bin/bash
flutter clean
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
echo "Clean build complete!"
```

### `scripts/analyze.sh`

```bash
#!/bin/bash
echo "Running Flutter analyze..."
flutter analyze

echo "Running Dart format check..."
dart format --set-exit-if-changed .

echo "Analysis complete!"
```

Make scripts executable:

```bash
chmod +x scripts/*.sh
```

## Troubleshooting

### Common Issues

#### 1. Build Runner Conflicts

**Problem**: "Conflicting outputs" error

**Solution**:
```bash
dart run build_runner clean
dart run build_runner build --delete-conflicting-outputs
```

#### 2. Localization Not Working

**Problem**: AppLocalizations not found

**Solution**:
```bash
flutter clean
flutter pub get
flutter gen-l10n
```

#### 3. Supabase Connection Failed

**Problem**: Cannot connect to Supabase

**Solutions**:
- Verify URL and anon key in `env_config.dart`
- Check internet connectivity
- Verify Supabase project is active
- Check for typos in configuration

#### 4. iOS Build Fails

**Problem**: CocoaPods or iOS build errors

**Solutions**:
```bash
cd ios
pod install
pod update
cd ..
flutter clean
flutter build ios
```

#### 5. Android Build Fails

**Problem**: Gradle or Android build errors

**Solutions**:
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter build apk
```

#### 6. Hot Reload Not Working

**Problem**: Changes not reflecting

**Solutions**:
- Press 'R' in terminal for hot reload
- Press 'Shift + R' for hot restart
- Restart the app completely
- Check for syntax errors

### Performance Issues

#### Slow Build Times

1. Enable Gradle daemon
2. Increase heap size in `gradle.properties`:
   ```
   org.gradle.jvmargs=-Xmx4096m
   ```
3. Use `flutter run --profile` for testing

#### App Running Slow

1. Use release mode for testing: `flutter run --release`
2. Profile the app: `flutter run --profile`
3. Use DevTools for profiling

## Best Practices

### Development

1. Always run `flutter analyze` before committing
2. Use `dart format` to maintain code style
3. Write tests for new features
4. Update documentation as you go
5. Use feature branches for development
6. Keep dependencies up to date

### Code Organization

1. Follow the clean architecture pattern
2. Place files in appropriate feature folders
3. Keep business logic separate from UI
4. Use providers for state management
5. Create reusable widgets in core/widgets

### Git Workflow

1. Create feature branches: `feature/your-feature-name`
2. Commit frequently with clear messages
3. Keep commits atomic and focused
4. Run tests before pushing
5. Create pull requests for review

## Additional Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Dart Language Tour](https://dart.dev/guides/language/language-tour)
- [Riverpod Documentation](https://riverpod.dev/)
- [Go Router Documentation](https://pub.dev/packages/go_router)
- [Supabase Flutter SDK](https://supabase.com/docs/reference/dart/introduction)

## Support

For issues and questions:
- Check this documentation
- Review existing GitHub issues
- Create a new issue with detailed information
- Contact the development team

---

Last Updated: 2024
Version: 1.0.0
