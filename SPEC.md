# Specification

## Goal
A native app that follows Telegram's mobile UI and behaviour as closely as practical, with all server features simulated on the device.

## Sources, in order of precedence
1. The owner's HTML reference (layout ideas: tabs, stories, folders, drawer, backgrounds).
2. The official Android client source, for measurements and colours (DESIGN_SYSTEM.md).
3. Recordings of Telegram in `21ar/open-ui`, for motion.

## Scope
The screen and feature list with status is FEATURE_MATRIX.md.

## Functional classes
| Class | Meaning | Examples |
|---|---|---|
| Implemented | Works fully on the device | Chat list actions, sending and editing, reactions, polls, search, folders, themes, text size, passcode, persistence |
| Simulated | Looks and behaves like the feature; no real transport or hardware | Sign-in, delivery and read ticks, typing and replies, calls, voice recording, photos, location, stories |
| Needs a backend | Not available | Real messaging and accounts, sync between devices, push notifications, secret chats, payments, bots |

A real backend would need a Telegram API id and hash, TDLib, and Telegram's API terms to be followed.

## Non-goals
Publishing as, or passing for, the official Telegram app.
