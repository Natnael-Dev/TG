# TG

A native mobile messenger (Flutter, Android and iOS targets) modelled on Telegram's mobile UI.

**It is a local simulation.** Nothing connects to Telegram or any server. Accounts, contacts, messages, replies, delivery ticks, calls and stories are demo data on the device. Sign-in accepts any phone number of the right length and any 5-digit code.

Not affiliated with Telegram. It uses original artwork and is for private use.

## Run

Requires Flutter 3.50.4.

```sh
flutter pub get
flutter run                 # on a connected Android device or emulator
flutter build apk --release # needs the Android SDK
```

Every push to `main` builds an APK in GitHub Actions: open the run under **Actions → build** and download the `tg-apk` artifact. The APK is signed with the debug key, so it is for testing only.

The iOS project is generated but has not been built (needs macOS and Xcode).

## Test

```sh
flutter analyze
flutter test                    # behaviour tests and screen renders
flutter test --update-goldens   # regenerate screenshots/
```

Screen renders are compared pixel by pixel and were produced on Linux; other platforms may differ slightly. Emoji need `fonts-noto-color-emoji`.

## Documents

SPEC.md · ARCHITECTURE.md · DESIGN_SYSTEM.md · FEATURE_MATRIX.md · ROADMAP.md · QA_REPORT.md · DECISIONS.md
