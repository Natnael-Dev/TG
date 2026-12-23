# QA report (2026-12-23)

## Simulator release (current)

A second independent pass covered the two-sided simulator. `flutter analyze`: no issues. `flutter test`: 232 passed. Android APKs build in CI. **Nothing has run on a device or emulator**, so cameras, pickers, permission prompts, recording and playback are tested only against fakes. A "restart" in tests is a new store over mocked preferences.

Fixed: passcode bypass after using a system picker; attachment lost when Android killed the app during a pick; two crashes (New Message, search with emoji); story likes and the blocked list lost; unreadable saved data overwritten; several smaller display errors.

Still open: media files are never deleted (also not by log out or "Remove sample data"); backups omit media; Android system backup is on and would include the plain-text passcode; only chat attachments are recovered after a killed pick; a scheduled incoming call is lost on restart; documents cannot be opened.

---

The sections below are the earlier review of the first build.

Independent review of the code. **All testing was automated (Flutter widget and unit tests on Linux). No device or emulator was available**, no APK or iOS build was made, and nothing was compared with a running Telegram.

## What was tested

| Area | How |
|---|---|
| Static analysis | `flutter analyze` |
| Behaviour and screen renders | `flutter test` (goldens compared, not updated) |
| Layout | 41 screens at 320x568 (text 1.0 and 1.5, with and without keyboard), 568x320 and 1280x800, with seed and empty data |
| Sheets and menus | drawer, selection, attachment tabs, message menu, emoji panel, chat search at 320x568 and 568x320 |
| State | passcode with app lifecycle, log out with a chat open, delete while open, pending timers, restart |
| Contrast | WCAG ratios computed from the theme colours |
| Performance | time to serialise and save the store on the test host |
| Code reading | all of `lib/` for dead controls and navigation |

The layout and state probes were temporary; the regressions are kept in `test/unit/review_test.dart`.

## Results

`flutter analyze`: no issues. `flutter test`: 149 passed (136 existing, 13 new). No golden changed.

## Fixed in this review

1. **Passcode bypass:** a story finishing as the app resumed called `pop()` and closed the lock screen.
2. Chat content was built and visible for a moment before the launch passcode screen; snack bars (with Undo) could sit on top of the lock.
3. A typed draft survived log out and reappeared in the reset data.
4. Deleting a chat with the emoji panel open left a "chat no longer exists" screen.
5. Messages still "sending" at shutdown stayed that way after restart.
6. Replies still arrived after blocking the contact or deleting the chat.
7. The "Badge Counter" switch did nothing; it now hides the tab badge.
8. Overflows: login code boxes, reaction bar, background swatches, empty states, pinned message bar (large text), emoji panel (landscape).

## Unresolved, by severity

### High
1. **Never run on real hardware.** Gestures, keyboard behaviour, haptics, system back, lifecycle, frame rate, fonts and emoji are unverified.
2. **Saving does not scale.** Every change (including each delivery tick and each text-size slider step) re-encodes and writes the whole state on the UI thread. Measured: 1.3 ms with seed data, 5 ms with 1,000 extra messages, 56 ms with 10,000 (phones will be slower). Needs a database, or at least debounced writes.

### Medium
3. **Passcode is a demo only.** Stored in plain text in preferences; Android backup is not disabled; unlimited attempts with no delay; no `FLAG_SECURE`, so the recent-apps preview can show chats.
4. **Landscape phones:** search, stories and folder tabs do not scroll away, so at 320 px height the chat list has almost no visible space.
5. **Low contrast**, mostly inherited from the reference palette (WCAG asks 4.5 for small text). Light: time in bubbles 2.2-2.4, white on muted badge 1.8, secondary text 3.2-3.7, accent text and unread badge 3.0, destructive 4.1. Dark: white on unread badge 2.2, outgoing time 3.2, incoming time and secondary text about 4.3.
6. **Settings without effect:** notification switches other than Sounds and Badge Counter, all Power Saving switches, download preferences, privacy rules. Some screens say so; the in-app notification switches are only covered by a general note.
7. **Large text** is only partly verified. Tab labels and badges ignore text scaling, and fixed-height rows may clip without raising an error. Text scale 2.0 was not tested across screens.

### Low
8. System back can be swallowed once after leaving Contacts search or a chat selection open on another tab; back during Settings search goes to Chats instead of closing the search.
9. "Message" on a profile pushes a new chat on top, so Chat, Info, Chat... can stack without limit.
10. A chat hidden under another screen still marks new replies as read.
11. "Lock now" followed by backgrounding stacks two lock screens (passcode asked twice).
12. Voice "recording" keeps counting while the app is in the background.
13. Recently used emoji survive log out until the app restarts.
14. (Fixed) Stories and story likes now survive restarts.
15. A partly unreadable saved state can leave old settings mixed with re-seeded chats.
16. CI runs only `test/unit`, so screen renders are not checked there. The release APK is signed with the debug key and uses the default launcher icon.

## Coverage against the feature list

See the totals at the top of `FEATURE_MATRIX.md`: of 174 rows, 7 are Done, 3 Simulated, 78 Partial and 86 Not started. This is a demo of the main flows, not a full reproduction of Telegram.
