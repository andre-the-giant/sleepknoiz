# Sound sourcing (catalog v2)

Status: research, 2026-12-10. Nothing here is bundled yet. A sound enters the app only once its
license is checked on its own page and it has a row in `SOUND_LICENSES.md`.

## License rule

In Sleepknoiz the sound **is** the product. So a license must allow redistribution inside a paid app,
not just "use in your project".

| License | OK? | Note |
|---|---|---|
| CC0 / public domain | Yes | Best. Credit anyway in Credits. |
| CC BY | Yes, for sound effects | Credit required (Credits screen). For **music**, read the artist's extra terms: Scott Buckley, for example, forbids resale "in isolation", and layered sound effects do not count as synchronisation. |
| CC BY-NC, BY-ND | No | |
| Pixabay Content License | No (risky) | "No sale on a Standalone basis"; CC0 only for uploads before 2019-01-09. |
| Mixkit, Zapsplat free, BBC RemArc, YouTube Audio Library | No | Non-commercial or not for redistribution. |
| Instagram / creator packs | Only with written permission | Ask for an email that names a paid iOS app. |

## Sources checked

- **BigSoundBank / La Sonothèque** (Joseph Sardin): CC0 + WTFPL, commercial use, "redistribute… in apps" allowed, no attribution required ([license](https://bigsoundbank.com/droit.html)). Good quality, mostly short clips, so best for elements (ticks, crackle) rather than long beds.
- **Freesound** with the CC0 filter: the largest pool. Checked per sound, so verify every page. felix.blume publishes long high-resolution field recordings, many under CC0. Scraping hits HTTP 429, so a systematic shortlist needs a free Freesound API key.
- **US National Park Service sound libraries**: public domain, "may be downloaded and used without limitation", credit "National Park Service" ([Yellowstone](https://home.nps.gov/yell/learn/photosmultimedia/soundlibrary.htm), [Rocky Mountain](https://nps.gov/romo/learn/photosmultimedia/soundlibrary.htm)). Thunderstorms, wind in trees, streams, dawn choruses, woodstove. Check each clip for aircraft or voices.

- **Earth Experience** (Jan Brelih, earth-experience.com): pro field recordings (e.g. Wild Himalayas, 96 kHz/24-bit, 326 min, 150 €). No license text on the site; albums are sold "for personal listening". **Not usable without written permission**; licensing contact on [the contact page](https://earth-experience.com/contact/).

- **Free To Use Sounds** (freetousesounds.com): huge pro library (25,000+ files, up to 192 kHz), but the license (since 2025-09-16) forbids uploading originals to "Sleeping Apps", free and paid sounds alike; the FAQ says "our sounds are not licensed for use in sleeping apps", custom licensing possible via hello@freetousesounds.com. **Not usable without a Developer License.**

- **Wikimedia Commons**: per-file licenses (PD, CC0, CC BY; avoid CC BY-SA). Verified on the file page: **"Medium shower accompanied by thunders", 14:11, 44.1 kHz, unprocessed, CC BY 4.0** (CutSomeSlackenstein, [link](https://commons.wikimedia.org/wiki/File:Medium_shower_accompanied_by_thunders.ogg)); "Storm thunderbolts", 5:03, public domain (older capture, [link](https://commons.wikimedia.org/wiki/File:Storm_thunderbolts.ogg)). Unchecked leads: "Calm rain.wav" (10:00), "Heavy rain in Glenshaw, PA" (5:37), Dutch "Beeld en Geluid" rain files (5–11 min) in Category:Sounds of rain.

### Music for the Zen pack

| Source | License | Paid app? |
|---|---|---|
| Chris Zabriskie | CC BY 4.0 ("All of my music is free to use… Credit is required") | Yes, with credit |
| Kevin MacLeod (incompetech) | CC BY 4.0, or a paid Standard License without credit | Yes, with credit (credits screen accepted for games) |
| Scott Buckley | CC BY 4.0, paid AUD 75–300 per track | Unclear: "cannot be resold in isolation", and paid tiers don't lift it. Ask in writing. |
| Musopen (public domain classical recordings: Satie, Debussy, Chopin) | Probably PD; site blocks automated reads | Check in a browser |
| Freesound CC0 | Real singing bowls, drones (e.g. enhuber "Tibetan singing bowl", 75 s) | Yes |

### Pro libraries: excluded without a custom license

| Library | Decisive clause | Custom license |
|---|---|---|
| Sonniss (GDC bundles) | may not "supply the sound effects as sound effects… where the sound effects rather than a project… are what is being supplied" | sonniss.com/contact-us |
| Soundsnap | may not "distribute or re-distribute the Sounds 'as they are' in any context" | support ticket |
| Pro Sound Effects | asynchronous use needs a "Custom Application License" | licensing@prosoundeffects.com |
| Free To Use Sounds, Earth Experience | see above | see above |
| Sonniss store libraries | distribution only "synchronized within Licensee's project" | sonniss.com/contact-us |
| Quiet Planet (Gordon Hempton) | "Products containing 50% or more pure nature sounds… are prohibited"; individual license, not for companies | company license on request, +1-360-477-9588 |
| Thomas Rex Beverly | no use "in any product that is primarily a sound product" (≥ 50 % pure sound) | custom license via thomasrexbeverly.com/pages/contact-tom |
| Free Music Archive, Field Recordings genre | nature tracks checked were all NC or ND; mostly urban recordings | — |
| Pixabay, Mixkit, Zapsplat, Pond5, Envato, BOOM, A Sound Effect | standalone / sound-app bans, or not verifiable (sites block automated reads) | — |

## Proposed catalog v2

Bold = a candidate found and its license verified on the sound page.

| Pack | Sound | Candidates |
|---|---|---|
| Free | White, Pink, Brown | Generated (kept) |
| Free | Rain | Freesound CC0 search |
| Storm | Heavy rain | Freesound CC0 search |
| Storm | Rain on the roof | Freesound CC0 search |
| Storm | Rain on the tent | **BigSoundBank "Rain and thunder in a tent", 3:30, CC0** ([link](https://bigsoundbank.com/rain-and-storm-in-a-tent-s0820.html)) |
| Storm | Distant thunder (rolling) | NPS Rocky "Thunderstorm Soundscape" (Hollowell Park, Black Canyon, Sunrise Campsite); BigSoundBank "Rain and Thunder #2", 2:38 |
| Storm | Thunderstorm (close, with lightning cracks) | **Commons "Medium shower accompanied by thunders", 14:11, CC BY 4.0**; NPS Rocky "Thunderstorm, Rain and Hail"; NPS Yellowstone "Thunder". Keep the cracks softened: a loud crack wakes people. |
| Forests | Canadian boreal forest | Not found yet: wind in conifers, loons, thrushes. Search Freesound CC0 for "boreal", "taiga", "loon", "Quebec forest". |
| Forests | Equatorial rainforest (day) | **felix.blume "Dawn in the Amazonian Rainforest", 10:00, 96 kHz, CC0** ([link](https://freesound.org/people/felix.blume/sounds/408048/)) |
| Forests | Rainforest at night | **felix.blume "Forest atmosphere… Amazon rainforest" (crickets, cicada, distant thunder), 4:57, CC0** ([link](https://freesound.org/people/felix.blume/sounds/669201/)); check the thunder at 1:50 and 4:30 for a clean loop |
| Forests | Temperate forest (birds, breeze) | NPS Yellowstone dawn chorus; BigSoundBank "Forest #4", 3:46, and "Forest: On the Edge", 6:01 |
| Water & wind | River, Ocean, Wind | NPS Rocky "Stream Soundscape", "Wind Soundscape"; Freesound CC0 for ocean |
| Water & wind | Crickets (night meadow) | Freesound CC0; BigSoundBank "Field cricket" (37 s, needs a longer bed) |
| Home | Fireplace | Freesound visionear "Aachen burning fireplace", 2:46, CC0 per the search filter, to verify ([link](https://freesound.org/people/visionear/sounds/501417/)); BigSoundBank "Fireplace #3", 3:02; NPS Yellowstone "Woodstove" |
| Home | Fan, Dryer | BigSoundBank has only 10 s fans and hair dryers. Need a real tumble dryer: Freesound CC0 |
| Home | Old clock (pendulum) | **BigSoundBank "Grandfather clock, ticking", 0:20, CC0** ([link](https://bigsoundbank.com/grandfather-clock-ticking-s1567.html)). A steady tick loops cleanly even from 20 s. |
| Home | Modern clock (quartz wall clock) | BigSoundBank "Clock: tick and tack"; Freesound CC0 |
| Baby | Heartbeat, Shush, Womb | Freesound CC0 |
| Zen (new) | Singing bowls, soft drones / pads, slow piano | Freesound CC0 (real singing bowls and pads exist). For composed tracks, buy a license that explicitly covers a paid app (Scott Buckley offers paid licenses; confirm in writing that they lift the resale clause). |

Removed from v1: Rain on the window, Birds at dawn (merged into the forests), Air conditioner, Hum.

## Open decisions

1. New packs (Forests, Water & wind, Zen) mean new product IDs and prices. PLAN §12 fixed the IDs and prices for 4 packs, so this needs the user's approval.
2. Zen music in the mixer: as a regular sound with its own volume (simplest, max 5 rule unchanged), or a separate "music" channel? The plan recommends a regular sound.
3. A Freesound API key (free account at freesound.org/apiv2/apply) lets the next session build a ranked CC0 shortlist (≥ 2 min, ≥ 44.1 kHz, by rating) without rate limits.

## Loop pipeline (once files arrive)

Keep the source files out of the repo (in `~/SleepknoizSources/`). For each sound: pick a clean 60–120 s section (no voices, cars or planes, no one-off events that would repeat noticeably), add a 2–3 s equal-power crossfade at the seam, normalize to the app's level, then encode to AAC stereo or mono at 96 kbps.

## Partner packs (idea, 2026-12-10)

Instead of a standard license, offer pro recordists a signature pack under their name with a revenue share (50–70 % of net proceeds, pro rata in the bundle), non-exclusive, buyers keep access forever if the deal ends. Agreement template (outside the repo): `~/Documents/Your Web Squad/contracts and agreements/Sleepknoiz - Partner Pack Revenue Share Agreement (template).docx`. Each partner pack needs its own product ID.

## Listening shortlist (2026-12-10)

`~/SleepknoizSources/shortlist.html` (outside the repo): 22 candidates with players for Commons files and links for BigSoundBank / Freesound / NPS; the user marks Keep / No and pastes the result. New Commons finds (license verified via the API): "Regen in de tent" (rain on tent, 8:01, CC BY 3.0, luc de bruijn), "Falling Rain SFX 1" (72:13, CC BY 3.0, valvalion), "Rain delay" (4:02, CC BY 4.0, Gravity Sound), "Thunderstorm after hot summer day" (4 × 4:14, public domain, stephan), "Snowmelt flowing into lake, Okanagan" (32:40 FLAC, CC0, Extemporalist). BigSoundBank is behind Cloudflare (no scripted downloads): download in a browser. Commons rate-limits anonymous API use: pace requests at ≥ 3 s.

User picks (2026-12-10): kept 21 of 22 candidates (dropped "Rain delay" and "Medium shower accompanied by thunders"). Downloaded to `~/SleepknoizSources/commons` and `nps` (NPS files are 192–297 kbps MP3, 25–44 min thunderstorms, 13–20 min dawn, 17 min forest). Inventory with licenses: `~/SleepknoizSources/SOURCES.md`. BigSoundBank (6) and Freesound (4) go into `inbox/` by hand. Next step: loop pipeline.

## In the app (2026-12-10)

22 loops shipped, chosen by measurement to avoid near-duplicates (method and dropped loops in PLAN §13, step 16). Final names and packs: PLAN §6; mapping and credits: `scripts/loops/install.tsv`. Still missing real recordings: Baby, Zen, ocean, crickets, tumble dryer, boreal forest.

Home pack, 2026-12-10: 13 Commons candidates cut (`home-*` in `manifest.tsv`); the user kept 8 by ear (2 fans, dishwasher, wash and spin cycles, purring cat, quartz and kitchen clocks) and rejected the fridge, the second purr, rain against the window and both air conditioners.
