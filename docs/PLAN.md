# Sleepknoiz — v1 plan

Status: **APPROVED 2026-12-07.** Decisions are in §12. Progress is tracked in §13. Read that section first when you start a new session.

---

## 1. Principles

- Simple, honest, offline. No account, no subscription, no ads, no analytics, no network calls apart from StoreKit.
- Native only: Swift 6 (strict concurrency), SwiftUI, iOS 17.0+, no third-party dependencies.
- Light on the battery: the audio graph does the least work it can, and the engine stops when nothing is playing.
- Data-driven: sounds, packs and products come from one catalog file. Adding a sound means adding a file, a catalog entry and a license line. No code change.
- Testable: audio and StoreKit sit behind protocols. The core logic is a local Swift package that runs `swift test` on the Mac in seconds.

## 2. Repository layout

```
Sleepknoiz.xcodeproj            native project, Xcode 16+ synchronized folders (no generator)
Config/
  Base.xcconfig                 APP_DISPLAY_NAME, BUNDLE_ID_PREFIX, APP_GROUP_ID, DEVELOPMENT_TEAM, versions
Packages/SleepknoizKit/         local Swift package (not a third-party dependency)
  Sources/SleepknoizCore/       pure Swift, no UIKit/AVFoundation/StoreKit
    Catalog/                    Catalog models, CatalogLoader, SoundCatalog
    Mixer/                      MixerState (rules: max 5, volumes), Mix, MixItem
    Timer/                      SleepTimer (deadline, pause, fade gain curve)
    Store/                      Entitlements (product IDs → unlocked packs), ProductID
    Persistence/                MixStore, AppState (JSON in App Group container)
    Licenses/                   LicenseTable (parses docs/SOUND_LICENSES.md)
    DSP/                        NoiseGenerator (white/pink/brown), LoopCrossfader
  Tests/SleepknoizCoreTests/
Sleepknoiz/                     app target
  App/                          SleepknoizApp, AppModel (composition root), AppInfo
  Audio/                        AVAudioEngineService, AudioSessionController, NowPlayingController
  Store/                        StoreKitPurchaseService, PreviewPlayer
  Features/                     Sounds/, Mixer/, Timer/, Mixes/, Store/, Settings/
  DesignSystem/                 Theme tokens, typography, motion, reusable components
  Resources/                    Assets.xcassets, Localizable.xcstrings, InfoPlist.xcstrings,
                                Catalog.json, Sounds/*.m4a, PrivacyInfo.xcprivacy
Shared/                         compiled into app + widget: App Intents, MixEntity
SleepknoizWidget/               widget extension (interactive, iOS 17)
SleepknoizTests/                app-hosted tests: bundle license check, StoreKitTest
Products.storekit               StoreKit configuration file (all 5 products, Family Sharing on)
scripts/
  check-sound-licenses.sh       build-phase gate (shell + awk, no Python)
  make-loops.sh + loops/        source recordings → seamless, level-matched loops (manifest.tsv)
  install-loops.sh              copies the chosen loops into the app, writes SOUND_LICENSES.md (loops/install.tsv)
  audio-size.sh                 reports total bundled audio size
docs/  PLAN.md, SOUND_LICENSES.md, PRIVACY.md
CLAUDE.md                       short pointer for new sessions (→ this file, §13)
```

**Display name in one place:** `APP_DISPLAY_NAME` in `Config/Base.xcconfig` feeds `CFBundleDisplayName` for the app and the widget. In-app text reads it through `AppInfo.displayName`. Localized strings that contain the name take it as a `%@` argument, so the name never appears in a translation.

## 3. Architecture

Plain SwiftUI with small `@Observable` models on `@MainActor`, wired together by hand in `AppModel`. No DI framework.

```
            ┌────────────── AppModel (composition root) ───────────────┐
 Views ───▶ │ PlayerModel   MixesModel   StoreModel   SettingsModel     │
            └────┬──────────────┬────────────┬─────────────────────────┘
                 │              │            │
        AudioEngineService   MixStore   PurchaseService ── Entitlements ── SoundCatalog
          (protocol)                     (protocol)
           │                               │
   AVAudioEngineService            StoreKitPurchaseService
   AudioSessionController          (Transaction.updates, currentEntitlements, AppStore.sync)
   NowPlayingController
```

- **SoundCatalog** loads `Catalog.json` and answers: all sounds by pack, a sound by id, the pack of a sound, and whether a sound is locked given an `Entitlements` value.
- **PlayerModel** owns `MixerState` (active sounds, per-sound volume, master volume, playing or paused) and a `SleepTimer`. It is the only thing that talks to `AudioEngineService`. Rules live in `MixerState`, which is pure and tested. The model just applies the results.
- **AudioEngineService** (protocol): `start(sound:volume:)`, `stop(soundID:)`, `setVolume(_:for:)`, `setMasterVolume(_:)`, `pause()`, `resume()`, `stopAll()`, plus an event stream (interrupted, resumed, routeLost, mediaReset). Tests use `FakeAudioEngine`.
- **PurchaseService** (protocol): `products(ids:)`, `purchase(id:)`, `currentEntitlements()`, `updates` stream, `restore()`. Tests use `FakePurchaseService`. StoreKitTest covers the real implementation.
- **Entitlements** (pure): a set of verified, non-revoked product IDs → a set of unlocked pack IDs. The bundle unlocks every pack it includes. Family-shared transactions count.

## 4. Audio design

**Graph:** one `AVAudioEngine`. Each active sound gets one source node connected to `mainMixerNode`:
- Generated sound → `AVAudioSourceNode` with a real-time-safe render block (no allocation, no locks, no Swift runtime calls; state lives in a preallocated `@unchecked Sendable` box).
- Recorded sound → `AVAudioPlayerNode` that plays a preloaded `AVAudioPCMBuffer` with `.loops`, which loops without gaps.
- Per-sound volume uses `AVAudioMixing.volume` on the node. Master volume uses `mainMixerNode.outputVolume`.

**Noise generators** (in `SleepknoizCore/DSP`, unit-tested on raw buffers):
- White: xorshift128+ PRNG, uniform → scaled. The two stereo channels are decorrelated.
- Pink: Paul Kellet's refined 7-pole filter on white (−3 dB/octave within ±0.5 dB over the audible range).
- Brown: leaky integrator on white (−6 dB/octave) with a DC-blocking leak, so it never drifts.
- Each one is normalized to a similar RMS level, so switching between them does not jump in loudness.
- Tests check the spectral slope with a simple band-energy comparison, and check for no NaN, no clipping and no DC drift over 10 minutes of samples.

**Seamless loops:** `LoopCrossfader` runs once when a file loads. It blends the last F frames into the first F frames with an equal-power curve (F = 1 s by default, at most 25% of the length) and drops the tail. Any file you supply then loops without a click, with no manual editing. The decoded buffer is cached while the sound is active and released when it stops.

**Memory budget:** a decoded 60 s stereo 44.1 kHz float loop is about 21 MB. Recommendation: loops of 30–60 s, mono where it does not hurt (fan, dryer, heartbeat), stereo for rain, ocean and forest. Worst case with 5 long stereo loops is about 100 MB, which is fine on supported devices.

**File format:** AAC-LC in `.m4a`, 44.1 kHz, 96 kbps stereo or 64 kbps mono, made with `afconvert`. Estimate: 22 recorded loops × ~45 s ≈ **10–14 MB** of audio. `scripts/audio-size.sh` reports the real figure at each step.

**Audio session** (`AudioSessionController`):
- Category `.playback`, mode `.default`, not mixable, so it plays with the screen locked and the silent switch on, and owns Now Playing.
- Interruption began → pause and remember. Interruption ended with `.shouldResume` → resume.
- Route change `.oldDeviceUnavailable` (headphones unplugged, Bluetooth lost) → pause.
- `mediaServicesWereReset` → rebuild the engine and restore the mix.
- `AVAudioEngineConfigurationChange` → restart the engine and reattach the nodes.
- `UIBackgroundModes = audio`.

**Battery:**
- `setPreferredIOBufferDuration(~0.1 s)` → fewer wake-ups per second.
- Use the hardware sample rate (no resampling).
- Pause → `engine.pause()`. After 60 s idle → `engine.stop()` and deactivate the session.
- No timers on the audio thread. The UI stops refreshing when the screen is locked.
- Target: **< 5% of one CPU core with 5 sounds, screen locked**, on an A15-class device. Measured with Instruments (Time Profiler / CPU Usage over Wi-Fi debugging). A debug-only `CPUMeter` also logs process CPU every 10 s to `os.Logger`, so you can read it in Console.app with the screen locked. I will report numbers from the simulator; the device numbers need your iPhone.

## 5. Features and their rules

**Sound grid:** sections by pack. Tap → play or stop. Long-press → volume. Locked tiles show a small lock and open the pack sheet. The grid columns adapt to Dynamic Type.

**Mixer:**
- At most 5 active sounds. A 6th tap is refused with a short, polite inline message and a haptic. Previews do not count toward the 5.
- Each sound has a volume from 0 to 1 (default 0.7). A master volume sits above them (default 1.0).
- The mixer is a sheet that opens from a persistent mini player at the bottom.

**Sleep timer:**
- Presets: 15 / 30 / 45 / 60 / 90 min, custom (5 min – 12 h), and "Play until I stop" (the default).
- It works from a wall-clock deadline (`ContinuousClock`), so it stays accurate in the background.
- Fade: the master gain follows an equal-power curve over the last 30 s. A timer shorter than 30 s fades over its whole length.
- At zero: stop everything, restore the master volume for next time, clear the timer.
- Pause freezes the remaining time. Resume extends the deadline by the same amount.
- An interruption (call) does not move the deadline: you still want the sound to stop at the time you chose.
- The logic is a pure struct `SleepTimer(now:)` that returns `gain`, `remaining` and `isFinished`. It is tested with an injected clock.

**Mixes:**
- `Mix { id, name, items: [MixItem(soundID, volume)], masterVolume, isFavorite, isBuiltIn, createdAt }`.
- Saved as JSON in the App Group container (shared with the widget).
- Built-in mixes use free sounds only and cannot be deleted. Their names are localized:
  1. Rainy Night / Nuit pluvieuse: rain 0.8 + brown 0.25
  2. Soft Static / Souffle doux: pink 0.6 + white 0.15
  3. Deep Rumble / Grondement profond: brown 0.7 + rain 0.3
- If a saved mix contains a sound that is now locked (for example after a refund), the free part plays and the locked sound shows its lock.
- The last played mix (or the last free-form mix) is stored as `lastMix` for the widget.

**Store screen:**
- Lists the packs with localized prices from StoreKit (`Product.displayPrice`), the bundle with the saving it offers, and Restore purchases.
- Preview: plays a locked sound alone for 10 s (fade in and out over 1 s), pausing and then resuming the current mix.
- The bundle is hidden once you own every pack. Non-consumables have no upgrade pricing, so if you already own some packs the bundle stays at full price; the screen says so plainly.
- Entitlements are cached in App Group defaults, so launch and the widget work offline straight away. StoreKit stays the source of truth.

**Lock screen / Control Center:**
- `MPNowPlayingInfoCenter`: title = mix name or "Custom mix"; artist = sound names ("Rain · Brown noise"); album = display name; artwork = app artwork. With a timer running, `playbackDuration` and elapsed time show the countdown.
- `MPRemoteCommandCenter`: play, pause, togglePlayPause. Everything else is disabled.

**Widget** (small and medium, interactive):
- Buttons use `PlayMixIntent: AudioPlaybackIntent`. The system runs that intent in the app's process, starting the app in the background, so sound starts with no UI.
- The configuration (`AppIntentConfiguration`) picks "Last mix" (the default) or a specific favorite mix (`MixEntity`).
- The medium widget shows the last mix plus up to 3 favorites, and a stop button while playing.
- Bonus at almost no cost: an App Shortcut, "Play my last mix in Sleepknoiz", for Siri and Spotlight.

**Settings:**
- Appearance: Dark (default) or System.
- Language: follows the system, with a link to iOS Settings for this app.
- About (version, short manifesto).
- Sound credits: built from `SOUND_LICENSES.md`, which is bundled as a resource and parsed by `LicenseTable`.
- Privacy (text from `PRIVACY.md`).
- Restore purchases.

## 6. Catalog format (`Sleepknoiz/Resources/Catalog.json`)

```json
{
  "version": 1,
  "packs": [
    { "id": "free",      "nameKey": "pack.free",      "symbol": "gift",           "productID": null },
    { "id": "rainstorm", "nameKey": "pack.rainstorm", "symbol": "cloud.bolt.rain", "productID": "com.yourwebsquad.sleepknoiz.pack.rainstorm" }
  ],
  "bundle": { "productID": "com.yourwebsquad.sleepknoiz.pack.all", "nameKey": "pack.all",
              "includes": ["rainstorm", "nature", "home", "baby"] },
  "sounds": [
    { "id": "white", "nameKey": "sound.white", "symbol": "waveform",  "source": { "generated": "white" }, "pack": "free" },
    { "id": "rain",  "nameKey": "sound.rain",  "symbol": "cloud.rain", "source": { "file": "rain.m4a" },   "pack": "free" }
  ]
}
```

- **Free or paid** comes from the pack: `productID == null` means free. There is one source of truth, so the two can never disagree.
- **Localized names**: `nameKey` is looked up in `Localizable.xcstrings`. A test fails if any key lacks an `en` or `fr` value.
- Other catalog tests: ids are unique; every file exists in the bundle; every SF Symbol exists on iOS 17; every pack has at least one sound; the bundle covers every paid pack; the free pack has exactly 4 sounds.

### Sounds (catalog v2, 2026-12-10)

Real recordings only (generated noises excepted). Ids, names, symbols and credits live in `scripts/loops/install.tsv`.

| Pack | Sounds (EN / FR) |
|---|---|
| Free | White noise, Pink noise, Brown noise (generated); Rain / Pluie |
| Rain & Storm / Pluie et orage | Rain on canvas / Pluie sur la toile, Storm over the tent / Orage sous la tente, Cloudburst / Trombe d’eau, Summer storm / Orage d’été, Storm in the canyon / Orage dans le canyon, Thunder on the peaks / Orage sur les cimes, Distant thunder / Tonnerre lointain |
| Forests / Forêts | Singing woods / Bois chantant, Edge of the woods / À l’orée du bois, Alpine forest / Forêt d’altitude, Valley at dawn / Aube sur la vallée, Amazon dawn / Aube amazonienne, Amazon night / Nuit amazonienne, Rain on the canopy / Pluie sur la canopée |
| Water & Wind / Eau et vent | Mountain brook / Ruisseau de montagne, Meltwater / Eaux de fonte, Wind on the lake / Vent sur le lac, Wind in the pines / Vent dans les pins |
| Home / Maison | Crackling fire / Feu qui crépite, Fireside / Au coin du feu, Grandfather clock / Horloge comtoise, Wall clock / Horloge murale, Kitchen clock / Pendule de cuisine, Purring cat / Chat qui ronronne, Desk fan / Ventilateur de table, Bedroom fan / Ventilateur de chambre, Dishwasher at night / Lave-vaisselle de nuit, Wash cycle / Cycle de lavage, Spin cycle / Essorage |

Deferred until real recordings exist: Baby (heartbeat, shush, womb), Zen (singing bowls, pads), ocean, crickets, tumble dryer.

## 7. Product IDs and the StoreKit configuration

| Product | ID (proposal) | Type | Family Sharing |
|---|---|---|---|
| Rain & Storm | `com.yourwebsquad.sleepknoiz.pack.rainstorm` | Non-consumable | On |
| Forests | `com.yourwebsquad.sleepknoiz.pack.forests` | Non-consumable | On |
| Water & Wind | `com.yourwebsquad.sleepknoiz.pack.water` | Non-consumable | On |
| Home | `com.yourwebsquad.sleepknoiz.pack.home` | Non-consumable | On |
| All packs | `com.yourwebsquad.sleepknoiz.pack.all` | Non-consumable | On |

Reserved for later packs, not in `Products.storekit` until they have sounds: `…pack.baby`, `…pack.zen`. `…pack.nature` is retired (replaced by Forests and Water & Wind): do not create it in App Store Connect.

The `Products.storekit` file holds all five, with en and fr display names and descriptions, and is set as the scheme's StoreKit configuration. ⚠️ Once a product ID is created in App Store Connect it can never be renamed or reused, which is why the IDs must be final before step 12.

- Bundle IDs: app `com.yourwebsquad.sleepknoiz`, widget `com.yourwebsquad.sleepknoiz.widget`.
- App Group: `group.com.yourwebsquad.sleepknoiz`. It is needed: the widget reads the mixes, the last mix and the cached entitlements from it.

## 8. Localization

- `Localizable.xcstrings` (app and widget), `InfoPlist.xcstrings` (display name, if it ever needs translating) and the StoreKit localizations, all in en and fr from day one.
- No user-facing literal strings. SwiftUI `Text("key")` and `String(localized:)` only, with dotted keys (`sounds.grid.title`).
- A unit test parses the xcstrings JSON and fails if any key lacks `fr` or is still in the `new` / `needs_review` state.

## 9. Licenses and the release gate

- `docs/SOUND_LICENSES.md` is a table: app name | file | source site | original URL | author | license.
- Allowed licenses: `CC0`, `Public domain`, `CC BY 3.0`, `CC BY 4.0` (credited with a license link and an edit note), `Pixabay Content License`, `Sonniss GDC (royalty-free)`. Never NC or ND. `Placeholder` is allowed **in Debug only**.
- Build phase `check-sound-licenses.sh` (app target, runs before Copy Bundle Resources) fails the build if:
  - a file in `Resources/Sounds/` has no row in the table;
  - a row's license is not on the allow-list, or its URL or author is empty;
  - the configuration is Release and any row is `Placeholder`. **This stops you from shipping placeholders.**
- The unit test `LicenseCheckTests` (app-hosted) runs the same comparison against the built bundle and `Catalog.json`, using the Swift `LicenseTable` parser that also drives the Settings credits screen.

## 10. Quality

- **Tests** (Swift Testing, `import Testing`):
  - Core package: MixerState, SleepTimer and fade, catalog and lock state, Entitlements, LicenseTable, NoiseGenerator, LoopCrossfader, MixStore round-trip.
  - App target: license check against the bundle, xcstrings completeness, StoreKitTest purchase / restore / refund / family-shared flows.
- **Accessibility:**
  - Dynamic Type everywhere (system text styles, `@ScaledMetric` for tile sizes).
  - VoiceOver: a tile reads as "Rain, playing, volume 70 percent", and volume is adjustable with swipe up and down. A locked tile reads as "Thunder, locked, in Rain & Storm pack".
  - Reduce Motion and Reduce Transparency are respected. Contrast is at least 4.5:1 for text.
  - Every control is at least 44 pt.
- **Privacy:**
  - `PrivacyInfo.xcprivacy` in the app and in the widget: no tracking, no collected data types. Required-reason APIs: UserDefaults (`CA92.1`, plus `1C8F.1` for the App Group).
  - `docs/PRIVACY.md`.
  - `ITSAppUsesNonExemptEncryption = NO`.

## 11. Visual design and motion

**About Motion.dev and 21st.dev:** both are web libraries (React / JavaScript and Tailwind). They cannot run in a native SwiftUI app, and the brief rules out web views and third-party code. I will apply their principles (spring physics, staggered reveals, shared-element transitions, restraint) with native SwiftUI motion, which is what premium iOS apps use:
- `spring(duration:bounce:)` springs;
- `PhaseAnimator` and `KeyframeAnimator` (iOS 17);
- `matchedGeometryEffect` (tile → mixer);
- `symbolEffect` (pulse or variable color on the playing icon);
- `sensoryFeedback` haptics;
- `TimelineView` + `Canvas` for a slow ambient background that pauses when it is off screen or when Reduce Motion is on.

**UI UX Pro Max** guides the design system and the pre-delivery checklist. I'll save its output to `design-system/sleepknoiz/MASTER.md` once you pick a direction.

**Motion rules:**
- 150–300 ms for UI and up to 600 ms for ambient changes.
- Springs, not linear easing. Exits are faster than entrances.
- Nothing pulses unless it is playing.
- Haptics on toggle, limit reached and purchase success.
- Reduce Motion → crossfades only.

**Typography:** system fonts. SF Pro Rounded for UI, New York (serif) for display titles. Premium, free, perfect Dynamic Type support, zero bytes added. (Custom Google fonts like Lora or Raleway are possible but add size and need `relativeTo:` scaling for Dynamic Type.)

**Three directions to choose from** (all dark by default, original art, no imagery from any band):

| | A. Ember (recommended) | B. Midnight Ink | C. Moonstone |
|---|---|---|---|
| Idea | Warm, low blue light: a candle in a dark room | Classic deep night sky | Quiet OLED black, almost monochrome |
| Background | #0E0B09 warm black → #1A1410 | #0B1020 navy → #131936 | #000000 → #0D0D0F |
| Surfaces | #1F1813, 1 px border rgba(255,220,180,0.08) | #192134, border rgba(255,255,255,0.08) | #141416, border rgba(255,255,255,0.06) |
| Accent | Amber #E8A25C, glow #F2C38B | Indigo #6366F1 + amber #D97706 for the timer | Pale moon #D8DEE9, accent #9FB4C7 |
| Text | #F4ECE4 / secondary #B8A99A | #FFFFFF / #94A3B8 | #ECEFF4 / #8A8F98 |
| Why | Warm light is kinder to eyes and sleep at night. Distinctive: most sleep apps are blue-violet | Familiar "sleep app" look (the skill's default); safe but generic | Most minimal, saves the most battery on OLED, very "Apple" |

## 12. Decisions (approved 2026-12-07)

1. Bundle ID prefix **`com.yourwebsquad`**. Team **Your Web Squad LTD**, Team ID **`G3W725JXPX`** (set as `DEVELOPMENT_TEAM` in `Config/Base.xcconfig`).
2. Product IDs as listed in §7.
3. Pack names as listed in §6. Prices: packs **$1.99** (Baby **$0.99**), bundle **$4.99**.
4. Visual direction **A. Ember**. The bar is **premium, not cheap**: run the UI UX Pro Max pro-rules checklist on every screen.
5. Native `.xcodeproj` with synchronized folders, no XcodeGen.
6. Git: commit **directly on `main`** after each step.
7. The user delegated the remaining choices to the recommendations in this plan. Make reasonable calls without asking and record them in the decision log below.

## 13. Progress and session handoff

**Protocol for each session** (so `/clear` is safe between steps):
1. Read `CLAUDE.md` → this section → only the parts of the plan the current step needs.
2. Do **one** step: build, test, commit.
3. Tick the box below. Add a 1–3 line note (decisions, gotchas, measured numbers). Commit.
4. Give the three-line device test summary and suggest `/clear`.

| # | Step | Status | Notes |
|---|---|---|---|
| 1 | docs/PLAN.md | ✅ approved | |
| 2 | Xcode project, widget target, App Group, .storekit, xcconfig, Kit package; build passes | ✅ | Hand-written objectVersion 77 project (synced folders). `xcodebuild test` passes on the iPhone 17 simulator; `swift test` passes in the package. |
| 3 | README.md (build, add a sound, App Store Connect IAP setup) | ✅ | |
| 4 | Generated noises (DSP + tests) | ✅ | Slopes measured 250 Hz–4 kHz with Goertzel; all colors at −18 dBFS RMS. 18 package tests, ~5 s. |
| 5 | Playback engine + background audio session | ✅ | 300 ms fade-in, 200 ms fade-out, 150 ms pause fade. Temporary sound-check screen (3 noises) until step 6. 10 app tests incl. a real-engine smoke test. |
| 6 | Sound grid + design system | ✅ | Ember tokens in `Theme.swift` + `design-system/sleepknoiz/MASTER.md`. Grid by pack, tiles with 4 states, mini player, ambient Canvas background. Catalog models + full `Catalog.json` (23 sounds) pulled forward from step 11. |
| 7 | Mixer (max 5, volumes, master) | ✅ | Pure `MixerState` (5 core tests). Mixer sheet (medium/large detents) from the mini player. Tile long-press = native context menu with volume steps. 6th sound → inline banner + warning haptic + VoiceOver announcement. |
| 8 | Sleep timer with fade-out | ✅ | Pure `SleepTimer` (8 core tests). Timer menu in the mixer (presets, custom wheels, Until I stop), live countdown in the mini player. Effective master = user master × timer gain. |
| 9 | Lock screen / Control Center | ✅ | `NowPlayingController` driven by Observation (no polling). Timer shown as progress (duration + elapsed, rate 0 when paused). Artwork rendered at runtime with `ImageRenderer`. |
| 10 | Saved mixes + 3 built-ins | ✅ | Pure `MixLibrary` + `MixStore` (10 core tests), `mixes.json` in the App Group container. Home carousel (favorites first, context menu: favorite / rename / delete), Save in the mixer. Now Playing shows the mix name. |
| 11 | Catalog + lock state (full catalog, placeholders, SOUND_LICENSES.md) | ✅ | 20 placeholder loops (20 s mono AAC 64 kbps, 3.2 MB) that roughly sound like their names. `SOUND_LICENSES.md` with 20 Placeholder rows. `LicenseTable` parser + checks (4 core tests). Bundle test: all 20 files ship. |
| 12 | StoreKit store + 10 s previews | ✅ (StoreKitTest open) | Pure `Entitlements` + `BundleOffer` (7 core tests). `StoreKitPurchaseService`, `StoreModel` (cached in App Group defaults), store sheet (bundle with saving, packs, previews, restore), locked tile and Unlock open the store at the pack. Refund stops now-locked sounds. 7 StoreModel tests with a fake. |
| 13 | Widget + App Intents | ✅ | Interactive small / medium widget (configurable: Last mix or a chosen mix), `PlayMixIntent` / `StopPlaybackIntent` as `AudioPlaybackIntent`, `MixEntity`, App Shortcuts ("Play my last mix in Sleepknoiz", "Stop Sleepknoiz") with `AppShortcuts.xcstrings` en + fr. |
| 14 | Settings + credits + privacy | ✅ | Settings sheet (appearance Dark / System, language → iOS Settings, restore, credits from the bundled `SOUND_LICENSES.md`, privacy, about). Ember now has a light variant; contrast tested in both appearances. `docs/PRIVACY.md` en + fr. |
| 15 | License check (build gate + test), CPU measurement, audio size report | ✅ | Build phase `check-sound-licenses.sh` (sandboxed, declared inputs): Debug passes with a placeholder warning, Release fails on the 20 placeholders, as intended. App-hosted `LicenseCheckTests`. CPU, simulator, 5 sounds: **8.2 % of one core** (includes test-runner overhead); device figure still needed. Audio: **3.2 MB** (20 placeholder files). |
| 16 | Real recordings in the app (catalog v2) | ✅ | 22 real loops (23 MB) replace the 20 synthesized placeholders. Packs: Free, Rain & Storm (7), Forests (7), Water & Wind (4), Home (3); Baby and Zen deferred. A Release build passes the license gate for the first time. CPU, simulator, 5 sounds: 6.3 % of one core. |
| 17 | Home pack: 8 more real sounds | ✅ | Home 3 → 11 sounds (30 in total, 26 MB). Picked by ear from 13 Commons candidates. Three IAP descriptions over App Store Connect's 55-character limit shortened. |

**Decision log** (append, newest last):
- 2026-12-07: native SwiftUI motion instead of Motion.dev / 21st.dev (web-only). System fonts. Catalog in JSON, with free/paid derived from the pack.
- 2026-12-07: approved. Prefix com.yourwebsquad, Team G3W725JXPX, prices 1.99/0.99/4.99, Ember, native xcodeproj, commits on main.
- 2026-12-07 (step 2): `Localizable.xcstrings` lives in `Shared/` so one catalog is compiled into both the app and the widget. Info.plist partials and entitlements live in `Config/`, outside the synced folders, so they are never copied as resources. The Ember palette is in `Shared/Ember.swift` (the widget needs it too). `InfoPlist.xcstrings` is deferred until a plist key needs translating.
- 2026-12-07 (step 2): command-line simulator builds use `CODE_SIGN_IDENTITY=-`. The first device build must go through Xcode (automatic signing registers the App Group). Check once in Xcode that the scheme's StoreKit configuration resolves (Edit Scheme → Run → Options).

- 2026-12-07 (step 3): the app plist forces `UIUserInterfaceStyle = Dark` for now (no light flash at launch). Step 14 must remove it when the Dark / System appearance setting lands.
- 2026-12-07 (step 4): noise is normalized to −18 dBFS RMS (0.125) for headroom with five sounds. The brown leak's corner is 20 Hz, computed from the sample rate. Filters are pre-warmed in `init`, so the first buffer is already at full level. The drift test checks the 10-minute mean, the worst 10 s mean (< 0.05) and the level at start against the end, because 1/f noise legitimately wanders a little over 10 s.
- 2026-12-07 (step 5): `AudioEngineService` and `SoundSource` live in the core package (no AVFoundation), so fakes need no app code. `LoopBufferLoader` reads in chunks until EOF: a single `AVAudioFile.read(into:)` returned 136 frames short in a test. The engine pauses as soon as no sound is left and releases the session after 60 s idle. A configuration change or media reset rebuilds the graph and restores every sound at its volume. `PlayerModel` is minimal for now; step 7 moves the rules into `MixerState`.
- 2026-12-07 (step 6): catalog models, `SoundCatalog` (lookups, lock state, validation) and the full `Catalog.json` were pulled forward from step 11 because the grid needs them. Step 11 keeps the placeholders, `SOUND_LICENSES.md` and the file-in-bundle test. Until then the recorded sounds (including free Rain) fail to start and are logged. Locked tiles only wiggle and give a light haptic; step 12 opens the pack sheet. Long-press volume moves to step 7 with the mixer. The home title is a time-of-day greeting.
- 2026-12-07 (step 7): long-press on a tile is the native context menu (Volume 25/50/70/100 %, Open the mixer, Stop / Play) rather than a custom gesture: it keeps the Button's press feedback, does not fight scrolling and is accessible for free. Fine control lives in the mixer sheet. VoiceOver users adjust a playing tile with swipe up / down (±10 %).
- 2026-12-07 (step 8): the timer task sleeps until the fade starts (at most 30 s at a time), then ticks every 100 ms during the 30 s fade. A timer can only be set while the mix has sounds, and emptying the mix cancels it. Losing the route (headphones) does not pause the timer, the same as an interruption. A user pause freezes it.
- 2026-12-07 (step 9): the Now Playing title is "Custom mix" until saved mixes exist (step 10 passes the mix name). The artwork is drawn once in code (Ember gradient + moon), because there is no app icon yet. Replace it with the real artwork when the icon is designed. Remote command handlers are `@Sendable` and hop to the main actor.
- 2026-12-07 (step 10): built-ins are not stored. Only their favorite flags are (`favoriteBuiltInIDs`), so their names and contents can evolve. A mix stays "active" (named on the lock screen and in the mixer) while the same set of sounds plays; volume changes keep the name. Playing a mix keeps a running sleep timer. `lastMix` is updated on every mixer change (written after 1 s of quiet); a free-form last mix has an empty name and the fixed id `…00FF`, so the widget shows "Custom mix". A damaged `mixes.json` is logged and replaced by an empty library.
- 2026-12-07 (step 11): `make-placeholders.sh` compiles a small Swift synthesizer with `swiftc` (no Python) and encodes with `afconvert`. Each placeholder imitates its sound (drops, rumbles, chirps, ticks, lub-dub…) so the app is meaningful on a device before the real recordings. The signal is deterministic, but the `.m4a` bytes differ between runs (encoder metadata). The synced folder copies the sounds flat into the bundle root.
- 2026-12-07 (step 12): ⚠️ `StoreKitFlowTests` (purchase, refund, Ask to Buy against `Products.storekit` with `SKTestSession(contentsOf:)`) get no products from `xcodebuild`, so they are gated behind `STOREKIT_FLOW_TESTS=1`. To check in Xcode: open `Products.storekit` (Xcode may upgrade the format), run the app with the scheme's StoreKit configuration, buy a pack, then try the suite with the env var set. `Products.storekit` is format version 3 with `en_US` / `fr_FR` locales. Gotcha: with Swift Testing, `-only-testing:` needs the trailing `()` on a function name; otherwise nothing runs and the run still reports success. Previews use `AVAudioPlayer` on the shared session and pause / resume the mix. Family-shared transactions count because `currentEntitlements` includes them. No ownership filter.
- 2026-12-07 (step 13): the widget never reads the catalog or `mixes.json`. The app writes a `WidgetSnapshot` (resolved names, symbols, favorites, playing state) to App Group defaults and reloads the widget only when it changes. Intents reach the app through `PlaybackRouter`, which `AppModel.shared` registers in `SleepknoizApp.init`, so it is set even when the system launches the app in the background for an intent. An intent with no mix plays `lastMix`, else Rainy Night.
- 2026-12-07 (step 14): Ember colors are dynamic (light values: background #F6EFE7, surface #FFFBF7, accent #9A5212, text #2B2018 / #5E4D3F), so the widget follows the system appearance too. `UIUserInterfaceStyle` was removed. The launch screen uses the `LaunchBackground` color (always dark), so there is no flash. `SOUND_LICENSES.md` is bundled through a project file reference to `docs/` (a single source, no copy). The privacy text in the app is localized strings; `docs/PRIVACY.md` is the policy to host for the App Store privacy URL.
- 2026-12-07 (step 15): a Release build compiles once the placeholders are gone (checked with a temporary all-CC0 table, not committed). The debug `CPUMeter` uses `getrusage` and logs every 10 s while sounds play. The simulator CPU figure is recorded as a test attachment (`AudioEngineSmokeTests.cpuWithFiveSounds`, `xcrun xcresulttool export attachments`). Still to do on a device: measure CPU with the screen locked (target < 5 %), and replace the placeholders with real recordings and their license rows.
- 2026-12-07 (after step 15): provisional app icon generated by `scripts/make-app-icon.sh` (SwiftUI `ImageRenderer`: warm glow, amber crescent, three sound arcs, opaque 1024 px), so builds and App Store validation have an icon. Not reviewed visually: replace it with a designed icon, and reuse that art for the Now Playing artwork (step 9).
- 2026-12-08 (user feedback): **Ember replaced by Graphite.** The user disliked the brown tint. Cool graphite neutrals (dark: background #0B0C0E, surface #1A1C20, text #F2F4F7 / #A1A8B3; light: #F2F4F7, #FFFFFF, #111418 / #4B5563). The accent is white in dark mode and deep slate #334155 in light mode. Code enum `Ember` → `Graphite` (`Shared/Graphite.swift`). App icon: the old render was entirely black (the NSBitmapImageRep path drew nothing). The icon is now `AppMark` (white moon.stars on a graphite gradient), one SwiftUI view shared by the About logo, the lock-screen artwork and `scripts/make-app-icon.sh`, which compiles that file and refuses to write a blank image. Credits: rows still marked `Placeholder` in `SOUND_LICENSES.md` show "By Sleepknoiz" (the Release gate is unchanged); the "generated by the app" footer is gone.
- 2026-12-08 (unslop pass, user-approved direction "hushed, nocturnal, exact"): removed the generic AI look. No glows, radial washes, gradients or frosted glass; the drifting background blobs are gone (flat tone shift, also saves battery). Accent only on playing sounds, the volume line and the one primary button. SF Pro 400/500 instead of SF Rounded semibold; New York regular for titles. Radii 10 / 16 / 20, no capsule buttons. One ease-out curve, no springs, no wiggle, no looping symbol effects. Greeting replaced by the title "Sounds"; "Unlock" → "See pack". Signature: `VolumeLine` under playing tiles. A running timer shows large tabular figures. Spec: `design-system/sleepknoiz/MASTER.md`.
- 2026-12-08: About now shows the Your Web Squad block (logo in light and dark versions, "We develop apps with respect for your privacy. No tracking, ever.", a studio line, yourwebsquad.com link), the same as StillBit. The `""` and `"%@"` catalog entries Xcode extracted are marked `shouldTranslate: false`, so `LocalizationTests` passes.
- 2026-12-08: Privacy screen redone like StillBit's: shield icon, one-line promise, titled sections (on your iPhone, purchases, what the app does not do, your control), studio footer. Keys `privacy.p1`–`p4` replaced by `privacy.*.title` / `.body`.
- 2026-12-08: one privacy policy for all Your Web Squad apps, at `yourwebsquad.com/en/apps/privacy/` and `yourwebsquad.com/fr/apps/confidentialite/`. Its text lives in the StillBit repo (`docs/PRIVACY.md`, with a Sleepknoiz section); `docs/PRIVACY.md` here now points to it.
- 2026-12-10 (device feedback): the 20 synthesized placeholders are not good enough to sell (some are near-identical, crickets is poor). They will be replaced by real recordings turned into seamless loops. The user is finding the sound banks; the license must allow use in a paid app where the sound itself is the product (CC0, CC-BY with credit, or written permission). Catalog to be pruned so no two sounds are alike (proposal pending the user's decision). UI: tiles are smaller (4 columns, min 76 pt, 88 pt high, footnote labels); the mini player is larger (52 pt play, 36 pt chips, body title) with a grabber, and a swipe up on it opens the mixer (36 pt travel or a flick).
- 2026-12-10: catalog v2 research in `docs/SOUND_SOURCING.md` (user wants rain on the tent kept, more storm variants, several forest ambiences such as boreal and equatorial, old and modern clocks, and zen music to mix in). Verified CC0 sources: BigSoundBank, Freesound (per sound, e.g. felix.blume), NPS park sound libraries (public domain). New packs and the zen channel await the user's decision.
- 2026-12-10 (user-approved): catalog v2 adds three packs at $1.99 each, Forests (`com.yourwebsquad.sleepknoiz.pack.forests`), Water & wind (`…pack.water`) and Zen (`…pack.zen`), next to Free, Storm (rainstorm), Home and Baby. Zen music is a regular sound (own volume, counts toward the max of 5), no separate music channel. Bundle price to revisit with 7 packs (recommendation $6.99, pending the user). The user is getting a Freesound API key for the CC0 shortlist.
- 2026-12-10 (user-approved): bundle `pack.all` goes to **$9.99** (7 packs: 6 × $1.99 + $0.99 = $12.93, about 23 % saving). Apply it in the same step that adds the Forests / Water & wind / Zen packs (`Products.storekit`, README table, `StoreModelTests` prices and expected saving, `StoreKitFlowTests`): with today's 4 packs ($6.96) a $9.99 bundle would cost more than buying them all. Free To Use Sounds rejected: its license names sleep apps as excluded (developer license on request, hello@freetousesounds.com).
- 2026-12-10 (user decision): store structure for v2. **Sleepknoiz bundle** ($9.99) = every pack except Signature packs. **Signature packs** = themed packs by partner creators, named "Creator — Theme" (e.g. "… — Borneo Forest"), one creator may have several, sold alone at a 60 % share. **Premium bundle** = all Signature packs, revenue shared among creators (basis per pack or per sound, and our cut, pending). Each Signature pack and the Premium bundle need their own product IDs; entitlements need a "signature" flag.
- 2026-12-10 (loop pipeline): `scripts/make-loops.sh` + `scripts/loops/LoopMaker.swift` + `scripts/loops/manifest.tsv`. Sources stay in `~/SleepknoizSources` (first 15 min decoded by ffmpeg to 48 kHz float). Modes: *ambient* picks the steadiest window (low level spread, no block far above the median); *storm* picks a representative window and limits cracks to +12 dB over the average (5 ms look-ahead, 300 ms release); *periodic* searches the lag near the wanted length where the sound repeats best (envelope correlation, refined to 0.25 ms). The BigSoundBank grandfather clock limps (0.83 s / 1.32 s) and only repeats every 6.51 s, hence a 13.02 s loop (seam correlation 0.988). Output is the raw excerpt, one second longer than the heard loop, because the app's `LoopCrossfader` (1 s) makes the seam at load. Levels: −20 dBFS RMS, peak ≤ −1 dBFS, per-sound offset in the manifest. AAC 128 kbps stereo / 64 kbps mono; the script checks the decoded AAC length equals the WAV (gapless). Memory to watch: a 90 s stereo 48 kHz loop is ~35 MB of float in RAM, five of them ~170 MB.
  Limiter (final): look-ahead, instant gain then a 5 ms forward average (fully down when the peak arrives), 300 ms release, repeated until peaks sit within the crest (fire energy is mostly in the crackles, so one pass lowers the average too). Crest allowed: storm +12 dB, ambient +18 dB, *crackle* (fireplaces) +22 dB. Result: 23 loops at −20 dBFS RMS, fireplaces −24, clock −26, 28 MB for 26 candidates. Candidates and listening page: `~/SleepknoizSources/loops/index.html`.
- 2026-12-10 (user): all 26 candidate loops approved for quality ("keep everything"). Open question for the integration step: one sound per slot, or several variants per slot (6 thunderstorms + 2 thunders, 2 rain-on-tent, 3 forests, 2 dawns, 2 rivers, 2 winds, 2 fireplaces), given the earlier rule that no two sounds should sound alike.
- 2026-12-10 (fix): `make-loops.sh` ran ffmpeg inside a `while read` loop without `-nostdin`, so ffmpeg swallowed the first character of the next manifest line. Seven loops came out under truncated ids ("hunderstorm…", "orest-dawn…", "ainforest…"). Their audio was right; they were renamed and the listening page rebuilt. The approval above covered the **19** loops the page showed. Still to hear: the 4 ROMO thunderstorms, the 2 ROMO dawns and felix.blume's Amazon dawn.
- 2026-12-10 (step 16, user away, "keep variants that sound different, poetic names"): variants were chosen by measurement, not by ear: octave-band shape (RMS dB difference), per-band level modulation, low-band event rate (thunder), 2–8 kHz flatness, spectral centroid. Pairs under ~4 dB of shape difference with a similar centroid count as near-duplicates. Dropped: `thunder--stephan` and `thunder--rhumphries` (2.3 / 3.1 dB from BigSoundBank's storm, which stays as Cloudburst), `thunderstorm--romo-sunrise` (4.1–4.7 dB from Summer storm and Storm in the canyon), `forest-dawn--romo-bigmeadows` (2.0 dB from Lawn Lake). Kept close calls, to check by ear: Amazon dawn / Amazon night (4.8 dB, both insect-heavy), Wind on the lake / Wind in the pines (4.4 dB). Not yet heard by the user: Storm in the canyon, Thunder on the peaks, Distant thunder, Valley at dawn, Amazon dawn.
- 2026-12-10 (step 16): `scripts/loops/install.tsv` is the single table for app id → loop, pack, symbol, EN / FR names and credits; `scripts/install-loops.sh` copies the files and writes the `SOUND_LICENSES.md` table from it. `make-placeholders.sh` is deleted (no synthesized sounds, user decision). Allowed licenses gain `Public domain` (NPS, PDSounds), `CC BY 3.0` and `CC BY 4.0`; CC BY rows get a license link in the credits, and a footer says each recording was trimmed into a loop and level-matched (CC BY asks to indicate changes). Credits now show localized sound names (looked up through the catalog by file). INNORECORDS and visionear confirmed CC0 on their Freesound pages.
- 2026-12-10 (step 16): **Baby and Zen packs deferred**: no real recordings yet, and an empty pack cannot be sold. `pack.nature` and `pack.baby` left the catalog and `Products.storekit`; `pack.forests` and `pack.water` joined. With 4 paid packs ($7.96), the approved $9.99 bundle would cost more than buying everything, so the bundle is set to **$5.99** (25 % saving, close to the 23 % approved for 7 packs). Provisional, pending the user; prices can change in App Store Connect at any time, unlike IDs. Raise it when Baby / Zen / more packs land.
- 2026-12-10 (step 16): saved mixes that reference removed ids (heavy-rain, thunder, forest…) simply skip those sounds, as before. The sound ids are new (e.g. `cloudburst`, `amazon-night`); only `rain` kept its id, so the built-in mixes are unchanged. Memory to measure on the device: a 90 s stereo loop is ~35 MB of float, five storms ~175 MB.
- 2026-12-10 (step 16): measured memory, simulator: the five 90 s stereo loops add **+167 MB** (test `memoryWithFiveLongLoops`, attachment `memory.txt`; the debug CPU log now prints the footprint too). Fine in the foreground, but iOS reclaims memory from background apps first, and a sleep app must survive 8 hours. If the device shows the app being killed overnight, or as a precaution before release: bake the 1 s crossfade into the file in `LoopMaker` and stream each loop with `AVAudioPlayerNode.scheduleSegment` (a few MB per sound, AAC decoding costs a little CPU). Cheaper fallbacks: 60 s storms (−33 %), 44.1 kHz (−8 %). Not done unattended: it changes the audio core and needs a device test.

- 2026-12-10 (release prep): `docs/APP_STORE.md` lists every App Store Connect field in order (new-app dialog: name Sleepknoiz, SKU `SLEEPKNOIZ-IOS`, primary language English U.S.; subtitle, categories Health & Fitness / Lifestyle, 4+, Data Not Collected, IAP texts, EN + FR description, keywords, promo text, review notes, screenshots) and a pre-submit checklist. Home pack: 13 Commons candidates (public domain / CC0 / CC BY 4.0) in `~/SleepknoizSources/commons/home`, cut as `home-*` loops in `manifest.tsv` (fans, air conditioners, dishwasher, washing machine, fridge, purrs, rain on the window, quartz and kitchen clocks), awaiting the user's ear. Weak on paper: both purrs (seam correlation 0.38 / 0.58, one 6.9 s loop); sources boosted +21 to +31 dB (washer mid, fridge, kitchen clock) may hiss. No real tumble dryer found on Commons.
- 2026-12-10 (step 17): Home gains Wall clock, Kitchen clock, Purring cat, Desk fan, Bedroom fan, Dishwasher at night, Wash cycle, Spin cycle (6 public domain, 2 CC BY 4.0, all Wikimedia Commons). Rejected by ear: fridge, Mattes purr, rain against the window, both air conditioners. The purring cat is a 6.9 s loop (short source). Catalog and string entries were added by a one-off script from `install.tsv`. App Store Connect caps IAP descriptions at 55 characters: Rain & Storm (EN 59, FR 67) and Forests (EN 56) were over and are shortened in `Products.storekit` and `docs/APP_STORE.md`. Tumble dryer still missing.
