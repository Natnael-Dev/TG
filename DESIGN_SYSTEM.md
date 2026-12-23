# DESIGN_SYSTEM — Telegram mobile look and behaviour (factual values)

Source: DrKLO/Telegram `4a0740d` (13.4.6 / 7421, 2026-12-08). Values were read from source, not measured on a device. Only facts are recorded; no GPL code or assets may be copied.
Paths are relative to `TMessagesProj/src/main/`. `UI/` = `java/org/telegram/ui/`. Colours are **AARRGGBB** (Flutter `Color(0x…)`). Units: dp = logical px; text sizes listed as dp/sp map to Flutter `fontSize`.

## 1. Themes and colour resolution
- Light default = theme "Blue", `assets/bluebubbles.attheme`, default accent id 99 (no recolour). `UI/ActionBar/Theme.java` (`defaultTheme`, `DEFALT_THEME_ACCENT_ID`).
- Default night theme = "Dark Blue", `assets/darkblue.attheme` (`currentNightTheme`). "Night" (neutral black/grey) = `assets/night.attheme`.
- Resolution: .attheme value, else fallback key (`Theme.fallbackKeys`), else `UI/ActionBar/ThemeColors.createDefaultColors` (`defaultColors[key_X]`).
- Unverified: night themes have selectable accents that may recolour values at runtime (`Theme.ThemeAccent.fillAccentColors`); tables show raw file values. `†` = not in the night file, light default applies.

## 2. Colours (theme key without `key_`)
| Key | Light | Dark Blue | Night |
|---|---|---|---|
