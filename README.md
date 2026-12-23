# TG

A conversation simulator for Android, built with Flutter, with a Telegram-style mobile UI. You write both sides of every chat and control everything that appears.

**It is a local simulation.** Nothing connects to Telegram or any server. Accounts, contacts, messages, replies, delivery ticks, calls and stories are made up and stored on the device; the app itself sends nothing. Sign-in accepts any phone number of the right length and any 5-digit code.

| Chats | Conversation | Group, dark theme | Simulator controls |
|---|---|---|---|
| ![Chat list](screenshots/home_chats_light.png) | ![Private chat](screenshots/chat_private_light.png) | ![Group chat](screenshots/chat_group_dark.png) | ![Simulator sheet](screenshots/chat_sim_sheet_light.png) |

## Install on Android

1. Download `TG.apk` from the newest build under [Releases](../../releases).
2. Open it on the phone and allow installs from that source, or install it from a computer as below.

### Install over Wi-Fi with adb

Needs Android 11 or later, [platform-tools](https://developer.android.com/tools/releases/platform-tools) on the computer, and both devices on the same network.

1. On the phone, turn on **Developer options** (tap **Build number** seven times in Settings), then turn on **Wireless debugging** inside it.
2. Tap **Pair device with pairing code**. Pair using the address and code shown there:

   ```sh
   adb pair PHONE_IP:PAIRING_PORT
   ```

3. Connect using the address on the main Wireless debugging screen. Its port is different from the pairing port:

   ```sh
   adb connect PHONE_IP:PORT
   ```

4. Install:

   ```sh
   adb install -r TG.apk
   ```

With a USB cable and USB debugging on, only step 4 is needed.

### Updates

These are test builds signed with a debug key. If the key ever changes, Android refuses the update: export a backup, uninstall the app (this erases its data), then install the new build.

## Using the simulator

| To | Do this |
|---|---|
| Switch who is writing | Tap a name in the row above the message box |
| Change any message: text, sender, time, ticks, reactions | Long-press it, then **Customize** |
| Set the time of new messages, add notices, show "typing" or "recording", auto-reply, replay the chat, hide the controls for screenshots | Chat menu, then **Simulator** |
| Change names, pictures, bios, online or last seen | Open the profile and edit |
| Create people, groups and channels | New Message, or the drawer |
| Change dates | Tap a date pill (that day, or the whole chat) or a message's time |
| Quickly change someone's name, photo or status | Tap their picture in the chat header, or hold it in the chat list |
| Add, edit or simulate calls | Menu (drawer or ⋮), then Calls |
| Clear the sample data, export or import a backup | Settings, then **Simulator** |

Backups contain conversations and profiles but **not** attached photos, videos, recordings or files.

Realistic screenshots can be mistaken for real conversations. Do not use them to impersonate or mislead anyone.

## Known limits

- Testing so far is automated only; the app has not been checked on a real phone.
- Android's system backup is not disabled, so app data, including the passcode, may be copied to your backup account.
- The passcode is a demo, not protection: it is stored as plain text. Do not keep sensitive content in the app.
- Many Telegram features are partial or missing. See [FEATURE_MATRIX.md](FEATURE_MATRIX.md) for the list and [QA_REPORT.md](QA_REPORT.md) for open issues.
- The iOS project is generated but has never been built (it needs macOS and Xcode).

## Build from source

Requires Flutter 3.50.4.

```sh
flutter pub get
flutter run                 # on a connected Android device or emulator
flutter build apk --release # needs the Android SDK
```

Every push to `main` builds `TG.apk` in GitHub Actions and publishes it under Releases. The debug signing key is kept in the Actions cache and changes if that cache expires. An APK you build yourself has a different key, so it will not install over a released one.

## Test

```sh
flutter analyze
flutter test                    # behaviour tests and screen renders
flutter test --update-goldens   # regenerate screenshots/
```

Screen renders are compared pixel by pixel and were produced on Linux; other platforms may differ slightly. Emoji need `fonts-noto-color-emoji`.

## Documents

- [SPEC.md](SPEC.md): goal and scope
- [ARCHITECTURE.md](ARCHITECTURE.md): code layout and state
- [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md): measurements and colours
- [FEATURE_MATRIX.md](FEATURE_MATRIX.md): feature status
- [ROADMAP.md](ROADMAP.md): what is next
- [QA_REPORT.md](QA_REPORT.md): test results and open issues
- [DECISIONS.md](DECISIONS.md): design decisions

## Disclaimer

Not affiliated with or endorsed by Telegram. The artwork is original.
