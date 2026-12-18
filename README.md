# Fihirana — Jesosy Famonjena Fahamarinantsika

An offline-first Android and iOS app for the Fihirana hymnal and the Malagasy
Bible: sing along with audio, follow the reading, highlight and share a passage,
record a song, keep playlists, and get a daily verse. The interface is available
in Malagasy, French and English, and every screen runs on twelve switchable
colour schemes and eight selectable reading fonts, on phones and tablets.

## Requirements

- Flutter 3.44 or newer (the app is built and tested on 3.44.2 stable)
- Dart 3.2 or newer, pulled in by the Flutter SDK
- Android SDK 24+ for an Android build, or Xcode 15+ for iOS
- ~40 MB of bundled assets: the hymnal, the full Malagasy Bible, fonts and animations

## Installation

```bash
git clone https://github.com/manasseh-randriamitsiry/fihirana-JFF.git
cd fihirana-JFF

flutter pub get                       # dependencies
flutter gen-l10n                      # regenerate lib/l10n from the .arb files
flutter pub run build_runner build    # generate the JSON serialisers
flutter run                           # on the connected device or emulator
```

To ship a release build:

```bash
flutter build apk          # Android, build/app/outputs/flutter-apk/app-release.apk
flutter build ios --release
```

## Shorebird code push

The app uses [Shorebird](https://shorebird.dev) for over-the-air Dart code
updates. This lets you ship a fix to Dart code without a new store review for
Android and iOS.

- Console: <https://console.shorebird.dev/orgs/66325/apps>
- App ID: `29c4d336-cb04-40b0-8c4f-dfe24ba59ada` (stored in `shorebird.yaml`)

The `shorebird.yaml` file is bundled as an asset from `pubspec.yaml`. It holds
the app ID only and is safe to commit.

Install the Shorebird CLI and sign in once on your machine:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/shorebirdtech/install/main/install.sh | sh
export PATH="$HOME/.shorebird/bin:$PATH"   # add this line to ~/.zshrc
shorebird login
shorebird doctor                          # check the setup
```

Use Shorebird commands instead of `flutter build` for store builds and updates:

```bash
shorebird release android          # first store release with Shorebird
shorebird release ios
shorebird patch android            # push Dart code changes to the current release
shorebird patch ios
shorebird preview android          # run the latest release on a device
```

A release is needed before any patch. Patches apply to Dart code only; changes
to native code, assets or plugins need a new release. Read the docs at
<https://docs.shorebird.dev>.

## Firebase

Firebase backs sync, sign-in and crash reporting (`cloud_firestore`,
`firebase_auth`, `firebase_crashlytics`). The config files are gitignored: for
Android, place your own `android/app/google-services.json`, and for iOS your own
`ios/Runner/GoogleService-Info.plist`. The app also works with no
Firebase project at all: the hymnal, the Bible and the player are bundled and
run entirely offline.

## Tests

```bash
flutter analyze --no-fatal-infos
flutter test
dart run tool/design_guard.dart        # no new off-system values
```

`tool/design_guard.dart` reads the source and reports colours, font sizes,
radii, font families and controller colour reads that bypass
`lib/core/design_system/`. It is a ratchet: the counts in
`tool/design_baseline.json` are today's, a pull request may not add to them, and
`dart run tool/design_guard.dart --update` records the lower count after a
migration. `test/theme_contrast_test.dart` holds every switchable palette to a
4.5:1 text floor.

`test/design_goldens_test.dart` renders the screens the design system is judged
on; regenerate them with
`flutter test --update-goldens test/design_goldens_test.dart` after an intended
visual change.

## Project layout

- `lib/features/<feature>/` — one folder per feature: `data`, `domain`, `presentation`
- `lib/core/design_system/` — the tokens (`AppSurfaces`, `AppScale`, `AppTypography`) and the shared components every screen is built from
- `lib/l10n/` — the three translation catalogs
- `assets/` — the hymnal, the Bible corpus, fonts, images and animations

## Open source

This is an open source project: read it, run it, fork it and send changes back.
No LICENSE file has been added to the repository yet, so all rights are
currently reserved by the author — open an issue if you need a licence for your
own use, or a pull request with one you would like to see adopted.
