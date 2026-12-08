# Sleepknoiz

A native iOS sleep-sounds app: mix up to five sounds, set a sleep timer that fades out, and save your mixes. Offline, no account, no ads, no tracking.

- Swift 6, SwiftUI, iOS 17+, no third-party dependencies.
- The plan, the decisions and the progress log are in [docs/PLAN.md](docs/PLAN.md).

## Build and run

Requirements: Xcode 16 or later (the project uses synchronized folders).

1. Open `Sleepknoiz.xcodeproj`.
2. Pick the **Sleepknoiz** scheme and an iPhone simulator, then press Run.
3. To run on your own iPhone, select it as the destination. Signing is automatic with team `G3W725JXPX`. The first device build registers the App Group `group.com.yourwebsquad.sleepknoiz` for the app and the widget.

In-app purchases work in the simulator and in debug device builds without App Store Connect, because the scheme uses the local `Products.storekit` file (Edit Scheme → Run → Options → StoreKit Configuration).

### From the command line

```sh
# Core logic (fast, runs on the Mac)
cd Packages/SleepknoizKit && swift test

# App build and app-hosted tests
xcodebuild test -project Sleepknoiz.xcodeproj -scheme Sleepknoiz \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGN_IDENTITY=-
```

### Scripts

| Script | What |
|---|---|
| `scripts/check-sound-licenses.sh` | The build gate (also runs as a build phase). `CONFIGURATION=Release scripts/check-sound-licenses.sh` shows what blocks a release. |
| `scripts/make-placeholders.sh` | Generates placeholder loops for missing sound files. |
| `scripts/audio-size.sh` | Size of every bundled sound and the total. |

CPU: Debug builds log the process CPU every 10 s while sounds play (Console.app, subsystem `com.yourwebsquad.sleepknoiz`, category `CPU`). Lock the screen with five sounds playing and read the figure. The target is under 5 % of one core.

### Where things are

| Path | What |
|---|---|
| `Config/Base.xcconfig` | Display name, bundle IDs, App Group, team, versions: change them here only |
| `Packages/SleepknoizKit` | Pure Swift core (catalog, mixer rules, timer, entitlements, DSP) with its tests |
| `Sleepknoiz/` | The app target |
| `SleepknoizWidget/` | The widget extension |
| `Shared/` | Code and strings compiled into both the app and the widget |
| `SleepknoizTests/` | App-hosted tests (string catalog, license check, StoreKit) |
| `Products.storekit` | Local StoreKit configuration with the five products |
| `docs/SOUND_LICENSES.md` | One row per bundled sound file |

## Add a sound

Adding a sound needs no code change: a file, a catalog entry, two strings and a license row.

1. **Prepare the file.** A loop of 30 to 60 seconds, AAC-LC in an `.m4a` container, 44.1 kHz: 96 kbps stereo (rain, ocean, forest) or 64 kbps mono (fan, dryer, heartbeat). The app crossfades the end into the start when it loads the file, so the seam does not need manual editing.
   ```sh
   afconvert -f m4af -d aac -b 96000 input.wav thunder.m4a          # stereo
   afconvert -f m4af -d aac -b 64000 -c 1 input.wav heartbeat.m4a   # mono
   ```
2. **Add it** to `Sleepknoiz/Resources/Sounds/`. The synchronized folder picks it up, so there is no Xcode step.
3. **Add a catalog entry** in `Sleepknoiz/Resources/Catalog.json`:
   ```json
   { "id": "thunder", "nameKey": "sound.thunder", "symbol": "cloud.bolt",
     "source": { "file": "thunder.m4a" }, "pack": "rainstorm" }
   ```
   The pack decides whether the sound is free or paid. `symbol` must be an SF Symbol available on iOS 17.
4. **Add the name** to `Shared/Localizable.xcstrings` under the `nameKey`, in English and French. A test fails if either is missing.
5. **Add a license row** to `docs/SOUND_LICENSES.md`: app name, file, source site, original URL, author, license. Allowed licenses are `CC0`, `Pixabay Content License` and `Sonniss GDC (royalty-free)`. The build fails if a file has no row, and a Release build fails if any row is still `Placeholder`.
6. Build and run the tests.

Until the real recordings arrive, `scripts/make-placeholders.sh` generates a rough placeholder for every recorded sound (missing files only; `--force` remakes them all). They are listed as `Placeholder` in `docs/SOUND_LICENSES.md`, so a Release build refuses to ship them. Replace each file and its row as the real sounds come in.

## App Store Connect: in-app purchases

The app sells four packs and a bundle, all **non-consumable** with **Family Sharing on**. Product IDs can never be renamed or reused once created, so copy them exactly.

| Reference name | Product ID | Price |
|---|---|---|
| Pack Rain & Storm | `com.yourwebsquad.sleepknoiz.pack.rainstorm` | $1.99 |
| Pack Nature | `com.yourwebsquad.sleepknoiz.pack.nature` | $1.99 |
| Pack Home | `com.yourwebsquad.sleepknoiz.pack.home` | $1.99 |
| Pack Baby | `com.yourwebsquad.sleepknoiz.pack.baby` | $0.99 |
| Pack All packs | `com.yourwebsquad.sleepknoiz.pack.all` | $4.99 |

1. Sign the **Paid Apps** agreement and fill in banking and tax details (Business → Agreements). Purchases do not work in TestFlight until it is active.
2. Create the app record with bundle ID `com.yourwebsquad.sleepknoiz`.
3. For each product: Monetization → In-App Purchases → **+** → Non-Consumable. Enter the reference name and product ID from the table.
4. Set the price, turn on **Family Sharing**, and add the **English (U.S.)** and **French** localizations. Use the display names and descriptions from `Products.storekit` so the local and live stores match.
5. Add a review screenshot (the store screen) and review notes for each product.
6. Attach the products to the first app version in "In-App Purchases and Subscriptions" before submitting it for review.
7. Test in TestFlight with a Sandbox account (Settings → App Store → Sandbox Account on the device).

If you change a name, description or price, change it both in App Store Connect and in `Products.storekit`.
