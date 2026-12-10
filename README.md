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
| `scripts/make-loops.sh` | Turns source recordings into seamless, level-matched loops (`scripts/loops/manifest.tsv`). |
| `scripts/install-loops.sh` | Copies the chosen loops into the app and writes the license table (`scripts/loops/install.tsv`). |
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

Sounds are real recordings, never synthesized (the three generated noises excepted). Sources stay outside the repo, in `~/SleepknoizSources/`. No code change is needed.

1. **Check the license** on the sound's page: `CC0`, `Public domain`, `CC BY 3.0` / `CC BY 4.0`, `Pixabay Content License` or `Sonniss GDC (royalty-free)`. Never NC or ND, and beware "no standalone resale" terms: here the sound is the product.
2. **Make the loop.** Add a line to `scripts/loops/manifest.tsv` (source, length, mode `ambient` / `storm` / `crackle` / `periodic`, gain), then run `scripts/make-loops.sh <id>` (needs `ffmpeg`). Listen on `~/SleepknoizSources/loops/index.html`. The output is one second longer than the heard loop: the app crossfades the seam when it loads the file.
3. **Install it.** Add a line to `scripts/loops/install.tsv` (app id, loop id, pack, SF Symbol, English and French names, source site, page URL, author, license), then run `scripts/install-loops.sh`. It copies the file to `Sleepknoiz/Resources/Sounds/<id>.m4a` and rewrites the table in `docs/SOUND_LICENSES.md`.
4. **Add a catalog entry** in `Sleepknoiz/Resources/Catalog.json`:
   ```json
   { "id": "summer-storm", "nameKey": "sound.summer-storm", "symbol": "cloud.sun.bolt",
     "source": { "file": "summer-storm.m4a" }, "pack": "rainstorm" }
   ```
   The pack decides whether the sound is free or paid. `symbol` must be an SF Symbol available on iOS 17.
5. **Add the name** to `Shared/Localizable.xcstrings` under the `nameKey`, in English and French. A test fails if either is missing.
6. Build and run the tests. The build fails if a sound file has no license row or its license is not allowed.

## App Store Connect: in-app purchases

The app sells four packs and a bundle, all **non-consumable** with **Family Sharing on**. Product IDs can never be renamed or reused once created, so copy them exactly.

| Reference name | Product ID | Price |
|---|---|---|
| Pack Rain & Storm | `com.yourwebsquad.sleepknoiz.pack.rainstorm` | $1.99 |
| Pack Forests | `com.yourwebsquad.sleepknoiz.pack.forests` | $1.99 |
| Pack Water & Wind | `com.yourwebsquad.sleepknoiz.pack.water` | $1.99 |
| Pack Home | `com.yourwebsquad.sleepknoiz.pack.home` | $1.99 |
| Pack All packs | `com.yourwebsquad.sleepknoiz.pack.all` | $5.99 (provisional) |

1. Sign the **Paid Apps** agreement and fill in banking and tax details (Business → Agreements). Purchases do not work in TestFlight until it is active.
2. Create the app record with bundle ID `com.yourwebsquad.sleepknoiz`.
3. For each product: Monetization → In-App Purchases → **+** → Non-Consumable. Enter the reference name and product ID from the table.
4. Set the price, turn on **Family Sharing**, and add the **English (U.S.)** and **French** localizations. Use the display names and descriptions from `Products.storekit` so the local and live stores match.
5. Add a review screenshot (the store screen) and review notes for each product.
6. Attach the products to the first app version in "In-App Purchases and Subscriptions" before submitting it for review.
7. Test in TestFlight with a Sandbox account (Settings → App Store → Sandbox Account on the device).

If you change a name, description or price, change it both in App Store Connect and in `Products.storekit`.
