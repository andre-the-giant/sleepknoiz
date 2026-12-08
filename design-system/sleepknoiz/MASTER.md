# Sleepknoiz design system: Graphite

> 2026-12-08: the warm Ember palette was replaced by cool graphite neutrals. Current values live in `Shared/Graphite.swift`; the table below is being revised.

Source of truth for the look and feel. Code tokens: `Shared/Graphite.swift` (colors, shared with the widget) and `Sleepknoiz/DesignSystem/Theme.swift` (spacing, radii, type, motion). Views use tokens, never raw values.

## Idea
A candle in a dark room. Warm, low blue light, quiet. Premium through restraint: few elements, generous spacing, soft depth, motion only when it means something.

## Color (dark)
| Token | Value | Use | Contrast on surface |
|---|---|---|---|
| `Graphite.background` → `backgroundTop` | #0E0B09 → #1A1410 | screen gradient | |
| `Graphite.surface` | #1F1813 | tiles, cards, bars | |
| `Theme.surfaceRaised` | #2A2019 | icon wells, chips, secondary buttons | |
| `Graphite.border` / `Theme.hairline` | warm white 8–10 % | 1 pt borders | |
| `Graphite.accent` | #E8A25C | active state, primary buttons, icons | 8.1:1 |
| `Graphite.glow` | #F2C38B | ambient light | |
| `Graphite.textPrimary` | #F4ECE4 | titles, active labels | 15.0:1 |
| `Graphite.textSecondary` | #B8A99A | body, idle labels | 7.7:1 |
| `Theme.textTertiary` | #8A7B6E | counts, hints only | 4.3:1 |

Text on the accent uses `Graphite.background` (9.1:1).

**Light values** (Settings → Appearance → System): background #F6EFE7 → #FBF6F0, surface #FFFBF7, raised #EFE4D8, accent #9A5212 (5.1:1), glow #E8A25C, text #2B2018 / #5E4D3F, tertiary #7D6A5A. `PaletteContrastTests` checks both appearances.

## Type
- Display: New York semibold (`Font.display`): greeting, pack titles, sheet titles.
- UI: SF Pro Rounded (`Font.ui`): everything else.
- Only system text styles, so Dynamic Type works everywhere. Sizes that must scale use `@ScaledMetric`.

## Space and shape
- 4-point rhythm: 4, 8, 12, 16, 20, 28, 40. Screen gutters are 20.
- Radii (continuous corners): tile 22, card 18, bar 26.
- Depth: soft black shadows at rest. A playing tile glows amber instead of casting a shadow.

## Motion
- UI 150–300 ms springs (`Motion.tap`, `Motion.state`), exits faster (`Motion.exit`). Ambient changes up to 600 ms.
- Nothing pulses unless it is playing (variable-color symbol effect on playing tiles only).
- Pressed feedback scales to 0.96 without moving the layout.
- Haptics: selection on toggle, light impact on play / pause and on locked taps, warning when the limit is reached (step 7), success on purchase (step 12).
- Reduce Motion: crossfades only, still ambient background, no wiggle, no symbol effects.
- Reduce Transparency: solid surfaces instead of materials.

## Components
- **SoundTile**: icon in a round well, name below (2 lines reserved). States: off, playing (amber border, top glow, animated icon), paused (amber, still), locked (62 % opacity, lock badge, wiggle on tap). VoiceOver: "Rain, playing, volume 70 percent", "Thunder, locked, in the Rain & Storm pack".
- **Pack section**: symbol + serif title, "Locked" label on paid packs not owned.
- **MiniPlayer**: floating bar in the bottom safe area, stacked sound chips, names, 44 pt play / pause (accent) and stop.
- **AmbientBackground**: three slow amber glows on a Canvas, at most 20 fps, paused when inactive or with Reduce Motion.

## Pre-delivery checklist (UI UX Pro Max pro-rules, per screen)
- Touch targets ≥ 44 pt, 8 pt or more between them.
- Text contrast ≥ 4.5:1 (secondary ≥ 3:1). Color is never the only signal (traits, icons, motion).
- Every icon-only button has an accessibility label. Focus order matches the visual order.
- Works at the largest Dynamic Type size, with Reduce Motion and with Reduce Transparency.
- Safe areas respected; scroll content never hidden behind the mini player.
- One icon family (SF Symbols), no emoji. Tokens only, no ad-hoc colors.
