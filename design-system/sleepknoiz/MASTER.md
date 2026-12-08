# Sleepknoiz design system: Graphite

Source of truth for the look and feel. Code tokens: `Shared/Graphite.swift` (colors, shared with the widget) and `Sleepknoiz/DesignSystem/Theme.swift` (spacing, radius, type, motion). Views use tokens, never raw numbers.

## Direction (unslop pass, 2026-12-08)

- **Product:** offline sleep sounds you layer into a mix and let fade out on a timer, for people falling asleep and for parents.
- **Character:** hushed, nocturnal, exact.
- **World:** a bedroom with the lights off: moonlight on graphite, the dim display of a bedside sound machine.
- **Moments:** the sounds that are playing (one surface step up with an accent hairline), and a running timer set in large tabular figures like a bedside clock.
- **Signature:** `VolumeLine`, a 2 pt line under each playing sound showing its volume. Accent while playing, muted while paused. Nowhere else.

## Color

| Token | Dark | Light | Use |
|---|---|---|---|
| `background` → `backgroundTop` | #0B0C0E → #16181C | #F2F4F7 → #F9FAFB | screen tone shift, never moves |
| `surface` | #1A1C20 | #FFFFFF | tiles, cards, bars at rest |
| `Theme.surfaceRaised` | #24272C | #E8EBF0 | playing tile, active mix, secondary buttons |
| `border` / `Theme.hairline` | #E2E8F0 at 8–10 % | #1E293B at 12–14 % | 1 pt borders |
| `accent` | #FFFFFF | #334155 | playing state, volume line, the one primary button per screen |
| `textPrimary` / `textSecondary` / `Theme.textTertiary` | #F2F4F7 / #A1A8B3 / #7E8590 | #111418 / #4B5563 / #6B7280 | three text roles |
| `glow` | #CBD5E1 | #475569 | reserved; no current use in chrome |

Text on the accent uses `background`. Contrast is tested in `PaletteContrastTests`.

**Never:** hue gradients, radial washes, glows or colored shadows, frosted glass, drifting background blobs. Depth on dark comes from surface steps and hairlines; the mini player keeps one soft neutral shadow because it floats.

## Type

- Interface: SF Pro, weights 400 and 500 only. Hierarchy from size and color.
- Titles: New York regular (`Font.display`), for screen and section titles only.
- Figures: `.monospacedDigit()` for the timer and percentages.
- Sentence case, no trailing periods on labels, no greeting headline (home title is "Sounds").

## Shape and spacing

- 4 pt grid: 4, 8, 12, 16, 20, 28, 40.
- Radius: controls 10, tiles and cards 16, the mini player and sheets 20. Round only for 44 pt icon buttons.
- Icons: SF Symbols, outline in chrome, in the text role color. No icon wells, no icons before section titles.

## Motion

- One curve: `timingCurve(0.22, 1, 0.36, 1)`. 150 ms press, 200 ms exit, 300 ms state. No bounce, no loops, no wiggle.
- Press: scale 0.97 and a slight fade. Reduce Motion: crossfades only.

## Components

- **SoundTile:** outline symbol, name (2 lines reserved), `VolumeLine` (space reserved). Off: `surface` + hairline. On: `surfaceRaised` + accent hairline at 50 %. Locked: 62 % opacity and a lock glyph.
- **MiniPlayer:** solid `surface`, hairline, small neutral shadow; accent play button, quiet stop.
- **TimerMenu:** quiet row; a running countdown in `.title2` tabular figures.
- **Store:** bundle card on `surfaceRaised` with the only accent button; pack cards on `surface` with secondary buttons; saving as quiet text.
- **AppMark:** white moon.stars glyph on a graphite tone shift; the app icon, the About logo and the lock-screen artwork.
