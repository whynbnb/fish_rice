# Development

[简体中文](development.zh-CN.md) · English

## Requirements

- Flutter **3.50+**
- Dart **3.14+**
- Platform toolchains for the targets you build: Xcode (macOS / iOS), Visual Studio (Windows), Android SDK (Android)

## Run

```bash
flutter pub get

flutter run -d macos
flutter run -d windows      # on Windows
flutter run -d android
```

## Build

```bash
flutter build macos
flutter build windows        # on Windows
flutter build apk --release
flutter build web            # tier 2
flutter build linux          # on Linux
flutter build ios            # Xcode + signing
```

### Android

- The Android Gradle setup prefers Aliyun Maven mirrors and falls back to Google Maven.
- For distribution, copy `android/key.properties.example` to `android/key.properties` and fill in the keystore details.
- Without `key.properties`, release builds fall back to the debug signature, which is only suitable for local testing.

## Test

```bash
flutter test
flutter analyze
```

`flutter test` covers the calculation engine, state, quota logic, scenarios and UI smoke tests.

## Icons

The icon source is `assets/icon/app_icon_source.png`. Regenerate all platform icons with:

```bash
dart run tool/gen_icons.dart
```

The script:

1. Crops the illustration to its content bounds.
2. Generates platform masters with safe-area padding.
3. Runs `flutter_launcher_icons` for Android, iOS, macOS, Windows and Web.
4. Rewrites the Web maskable icons with a smaller safe area.
5. Writes a multi-size Windows ICO.
6. Produces a 256px PNG for the Linux window icon.

Safe-area ratios:

| Target | Artwork size |
| --- | --- |
| Android adaptive foreground | 56% (keeps the calculator inside the visible circle) |
| iOS / Android legacy / Windows / Web | 80% |
| Web maskable | 62% (fits the 80% safe circle) |
| macOS tile | 82% tile, 66% artwork |
| Linux window icon | 80% |

## Project layout

```text
lib/
  core/            number / token / money formatting
  data/            OpenCode model price snapshot
  logic/           budget, quota and multiplier engine
  models/          models, currencies, planner config
  services/        shared_preferences storage
  state/           global AppState
  ui/
    pages/         planner / scenarios / compare / models / settings
    widgets/       brand art, glass cards, inputs
    theme.dart     ocean + rice theme
```

## Design notes

- Deep-sea blue is the primary color, rice white is the light background, orange represents the fish.
- Desktop uses a sidebar + two-column layout; mobile uses bottom navigation + a single column.
- Numbers use tabular figures; budgets and tokens animate with a rolling count.
- Brand illustrations are drawn by `CustomPainter`; app icons are generated from a separate source image.

## Local data

- Storage: `shared_preferences`, key `fish_rice.data.v3`.
- The app is local-first and does not call a network API for prices or plans.
- Incompatible or corrupt data is ignored and the app falls back to defaults.
- There is no migration layer: the project has not been released, so old formats are discarded.
