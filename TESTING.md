# Verification report

## Version 1.1.0, 24 December 2026

Redesigned marking screen, new colours and icon. Analysis reported no issues and all 22 Flutter tests passed, including new tests for notifications closing by themselves and by hand, changing language inside a class, tap-to-mark with undo, including late joiners, and holding a coming class today (with a backup check). Screens were rendered at 375 x 812 in English and Sinhala, light and dark, at 1.0x and 1.6x text. The iPhone workflow has not been run, and no phone or emulator was connected.

## Version 1.0.0

Windows x64, 24 December 2026. Flutter stable 3.50.4, Dart 3.14.4, Drift 2.36.0, sqlite3 3.9.4, material_ui 1.14.0. The application lockfile records the complete resolution. No production database or real student information was used.

- Flutter project creation, pub get, gen-l10n, Dart formatting and launcher name synchronization succeeded. The schema uses Drift custom statements, so no build runner is required.
- Flutter analysis reported no issues. All 16 Flutter tests passed, including nine database/calendar tests and seven widget or file-channel tests.
- The v1 SQLite fixture passed integrity and foreign key checks. Tests open a copy, refuse a later version and compare the saved bytes. A fresh file is created per database test. Drift emits an instance warning in debug tests when an isolated validation database or fixture exists alongside the live connection. These use distinct executors.
- Storage tests cover class identity and conflicts, phone validation, Unicode, leap years, four and five lesson months, filtering, both weekly fields, clearing and correcting marks, serialized actions, advance fees, eligibility, cross-month moves, skip and undo. Reopening uses a file on disk. The tests simulate failures with SQLite triggers and verify transaction rollback.
- Reports are parsed with an independent CSV reader. The suite covers commas, quotes, embedded line breaks, spreadsheet formula prefixes, leading zeros and +94 numbers. A full JSON round trip, malformed files, duplicate records, incorrect associations and unsupported schema versions are exercised.
- Widget tests cover the first class and student, marking, corrections, paying and exporting while filtered. A mock document channel checks save payloads and cancellation. A 375 × 812 logical viewport exercises a 200-student roster in English and Sinhala, light at 1.0× and dark at 1.8×. Widget tests do not establish native glyph fidelity, performance or screen reader behavior.
- The ARM64 Flutter bundle and `flutter build apk --debug --no-pub` succeeded with API 36, NDK 28.2.13676358, Gradle 9.5.0 and JDK 21. The debug APK passed apksigner v2 verification and ZIP integrity checks. Android badging reports minimum API 24, target 36 and Class Register 1.0.0. The APK contains SQLite on arm64-v8a, armeabi-v7a and x86_64 plus Noto Sans Sinhala. The debug framework includes development networking support. Use only test data in this build.
- Flutter doctor and flutter devices detected Windows, Chrome and Edge. No mobile device was attached. Flutter doctor reported some unaccepted Android licenses and an incomplete Windows desktop workload. Neither prevented this APK build. Review licenses before installing additional SDK components.
- The source ZIP passed integrity checks. XML and plist documents parsed successfully and the project contains no absolute path to the machine's Flutter SDK. The deployment target and framework minimum are 18.0. This does not verify Swift compilation.

## Outstanding device checks

Run the commands in README.md. Use an empty test installation, test records and a local destination.

1. On macOS with Xcode run the iOS simulator and unsigned release builds, then sign and run on an iPhone 11 Pro with iOS 18.6.1. These builds cannot be executed on the Windows host.
2. Connect an Android API 24+ device or emulator and run the integration test on each platform using its device ID. Use the native picker, cancel once, then save and share. Check the recipient can open the complete file and see the original filename.
3. Repeat with airplane mode, an actual force-close, relaunch, a device timezone change, midnight rollover, large text, both themes, Sinhala shaping, VoiceOver and TalkBack. Review long labels and minimum target sizes. Verify a physical low-storage failure as distinct from simulated SQLite aborts.
4. Save JSON on one platform and restore on the other with explicit confirmation. Verify enrollment, exceptions and all fields, including archived classes. Inspect backup exclusions and file protection with platform tooling. Test before relying on the app for the only copy of real records.
