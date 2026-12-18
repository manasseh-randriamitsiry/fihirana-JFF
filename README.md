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
updates. The APK is built on GitHub Actions. Users get a bug fix without a new
store review.

- Console: <https://console.shorebird.dev/orgs/66325/apps>
- App ID: `29c4d336-cb04-40b0-8c4f-dfe24ba59ada` (in `shorebird.yaml`)
- Flutter version for releases and patches: `3.35.7` (in `shorebird.yaml`)

The `shorebird.yaml` file is bundled as an asset from `pubspec.yaml`. It holds
the app ID only and is safe to commit. The app ID is not a secret.

### One-time setup

Add the Shorebird API key to GitHub: **Settings → Secrets and variables →
Actions → New repository secret**, name `SHOREBIRD_TOKEN`.

On the free Hobby plan, use a personal API key:

1. In the [Shorebird Console](https://console.shorebird.dev), open the account
   menu and click **API keys**.
2. Click **Create API key**, choose the **Release and patch only** permission,
   and copy the key. Copy it one time only.

On a team plan, you can use a service account instead: open the organization
**Settings → Service accounts**, create an account with the **Developer** role,
and click **Create key**.

The other secrets (`KEYSTORE_BASE64`, `KEY_ALIAS`, `KEY_PASSWORD`,
`KEY_STORE_PASSWORD`, `GOOGLE_JSON_BASE64`) are already used by the release
workflow.

### Release

`.github/workflows/release.yml` runs `shorebird release android --artifact apk`
and attaches the APK to the GitHub release. It runs on a push to `master` or
`develop` only when these paths change: `android/`, `ios/`, `pubspec.yaml`,
`pubspec.lock`, `shorebird.yaml` or `assets/`. You can also start it by hand
(**Actions → Create Release → Run workflow**). Each release has the `version`
from `pubspec.yaml`. It is the base for future patches.

A push that changes only Dart files in `lib/` does not create a release and does
not bump the version.

### Patch

For a Dart code change (bug fix, screen, text, logic):

1. Push the change to `master` (or a branch). The version in `pubspec.yaml`
   stays the same, so no new release runs.
2. In GitHub, open **Actions → Shorebird Patch → Run workflow**. Pick the
   branch, the release version (or `latest`), and the track (`stable`).

Users get the patch the next time they open the app. The release version does
not change. Do not run the release workflow for a Dart-only change, and do not
change `version` in `pubspec.yaml` for a patch.

### Release vs patch

- A patch can ship Dart code only.
- A new release is needed for native code (Kotlin, Java, Swift, files under
  `android/` or `ios/`, a new plugin with native code), Flutter version
  upgrades, new fonts or launcher icons. Images and other assets also need a new
  release here, because the release uses Flutter 3.35.7. Asset patches need
  Flutter 3.50.2 or newer.
- A patch must be built with the same Flutter version and the same version in
  `pubspec.yaml` as its release.

Read the docs at <https://docs.shorebird.dev>.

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
