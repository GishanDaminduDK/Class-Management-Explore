# Class Register

An offline Sinhala and English teacher register for iOS 18.0+ and Android API 24+. The app starts empty. It uses a local SQLite database through Drift and does not require a login or internet connection.

## Marking a class

1. Tap **Create class**, choose the weekday and save. Choose the language on the first screen or later in **Settings**.
2. Open the class and use **Add student**. New students are enrolled from the start of this month (or the class start date), so every lesson this month can be marked.
3. **Mark** shows one lesson at a time. Choose the date at the top. Each student has three buttons: **Attendance**, **Homework** and **Fee** (for the whole month). Tap once for present / complete / paid, again for absent / incomplete / unpaid, and a third time to clear. The undo arrow at the top reverses the last change. **Mark rest present** fills in everyone still unmarked.
4. Tap a student's name to choose a mark from a list instead.
5. Students who joined after the chosen lesson are listed below it. **Include** moves their joined date back so they can be marked.
6. Coming lessons cannot be marked. If the class was held early, choose **Class was held today**.
7. **Month** shows every week together, with filters for unpaid fees and missing marks.
8. Share icon → **Monthly report** → **Save to Files**. The report includes everyone enrolled that month.

CSV is UTF-8 with BOM and CRLF, ordered by name and stable ID. Phone numbers are optional. Import phone cells as **Text** in spreadsheets to keep leading zeros. Potential formula prefixes including +94 receive an apostrophe for spreadsheet safety. JSON retains original phone strings. A CSV cannot recover the database.

## Keep a safe copy

Use **Back up all data** regularly and before deleting the app, changing phones or restoring. Losing the device or uninstalling can lose every record. Save JSON privately and keep an independent protected copy. JSON contains all phone numbers, archived classes and history. Anyone receiving either export can read it.

On the other phone open **Settings → Restore backup**, select the JSON and check the date and counts. Save the current data first. Confirm replacement only if intended. A temporary database checks the file before the live replacement transaction. Use the same backup format on either platform. The native import limit is 64 MiB. No legacy or CSV import.

To remove a student, edit the directory entry, set the final day and save. Past students remain available in the directory. Remove the end date to reverse a mistaken removal. Use a separate entry after a real gap. Rename or archive via the class menu. Restore archived classes after resolving name conflicts. Weekly marks lock the recurring schedule. Undo explicit moves or skips before changing an unlocked schedule.

## Development

Install Flutter stable with Dart and Git. Run from the project folder with network access for initial development dependencies. The app itself works offline.

```sh
flutter doctor -v
flutter pub get
flutter gen-l10n
dart run tool/sync_name.dart
dart format lib test integration_test tool
flutter analyze
flutter test
flutter devices
flutter test integration_test/workflow_test.dart -d DEVICE_ID
```

Replace DEVICE_ID with an identifier from flutter devices. Use a clean test installation. Integration tests use an isolated temporary database. The v1 schema and migration are in lib/data/schema.dart and lib/data/db.dart. Drift uses custom SQL and needs no build_runner. The versioned SQLite fixture is test/fixtures/v1.sqlite. Change appName in lib/main.dart and run the name sync command for both launchers.

### iPhone from a Windows PC (no Mac)

Apple only allows iPhone apps to be compiled on macOS, so neither Windows nor WSL can do it. `.github/workflows/ios.yml` builds the app on a Mac hosted by GitHub instead.

1. Create a **private** repository on github.com and push this folder to its `main` branch.
2. Open **Actions → iPhone app**, wait for the green tick, then download **Class-Register-iPhone** and unzip it to get `Class-Register-unsigned.ipa`.
3. Install [Sideloadly](https://sideloadly.io) on the PC. Connect the iPhone by USB, drop in the `.ipa`, enter an Apple ID and press Start.
4. On the iPhone, turn on **Settings → Privacy & Security → Developer Mode**, then trust the Apple ID under **Settings → General → VPN & Device Management**.

With a free Apple ID the app stops opening after 7 days until it is installed again the same way; do not delete it first, as that erases the records. A paid Apple Developer membership extends this to a year and allows TestFlight.

### iPhone testing on a Mac

A ZIP or unsigned IPA sent on WhatsApp cannot install this app on an iPhone. A developer can receive the source ZIP. Install Flutter, Xcode with iOS support and any prerequisites shown by flutter doctor. Open Xcode once to complete setup. In Terminal run `bash tool/prepare_iphone.command` from the unzipped folder or follow the manual commands below.

```sh
flutter pub get
flutter gen-l10n
flutter build ios --simulator
flutter build ios --release --no-codesign
open ios/Runner.xcworkspace
```

In Xcode select Runner → Signing & Capabilities, choose the development team, use a unique bundle ID and automatic signing. Keep the deployment target at 18.0. Pair the phone, enable Developer Mode if prompted, select the iPhone and run. For an independent offline relaunch use a development-signed release build via `flutter run --release -d DEVICE_ID`. Check the iPhone 11 Pro on iOS 18.6.1 in airplane mode, then save to Files.

For remote testers, an authorized Apple Developer Program member can archive and upload through Xcode to App Store Connect, complete TestFlight setup and any required review, then share a TestFlight public invitation link via WhatsApp. No upload or distribution is automated. See [Flutter iOS deployment](https://docs.flutter.dev/deployment/ios) and [Apple TestFlight](https://developer.apple.com/testflight/).

### Android on Windows or macOS

Install Android Studio, its JDK and the Android SDK components reported by flutter doctor. Use API 36, platform tools, build tools, and NDK 28.2.13676358 for Flutter 3.50.4. Configure ANDROID_HOME to the SDK folder. Review Android SDK licenses via `flutter doctor --android-licenses`. Connect an authorized Android device or start an emulator.

```sh
flutter build apk --release
flutter run -d DEVICE_ID
```

The APK is generated at build/app/outputs/flutter-apk/app-release.apk. It is signed with this PC's debug key (`~/.android/debug.keystore`) so that it updates earlier installs without losing data. Keep a copy of that file: a build signed with another key cannot update the app. Configure a private release key before publishing on Google Play.

## Storage and limits

The iOS database and sidecars live under Application Support/Register, with backup exclusion and protection until first user authentication after boot. Android uses noBackupFilesDir plus backup and extraction exclusions. These controls reduce automatic backup and cannot guarantee exclusion from every OS migration. The app relies on device protection and has no separate encryption password.

File pickers may offer third-party destinations. The teacher chooses where data goes. iOS removes temporary exports after picker or share completion and cleans abandoned files at startup. Android grants read access only to the exported cache file. The share chooser does not report when a recipient finishes reading. Old files are cleaned at launch after a one-hour grace period. The app never infers a successful save from opening the share sheet.
