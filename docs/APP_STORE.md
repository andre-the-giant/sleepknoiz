# App Store Connect: every field, in order

Values ready to paste. Limits are App Store limits; every text below has been counted.
In-app purchase setup is also summarized in `README.md` (App Store Connect: in-app purchases).

## 0. Before you start

- Agreements, Tax and Banking: the **Paid Apps** agreement must be active, otherwise in-app purchases fail, even in TestFlight.
- The bundle ID `com.yourwebsquad.sleepknoiz` must exist under Certificates, Identifiers & Profiles. Running the app once on a device from Xcode (automatic signing) registers it, together with the widget ID and the App Group.

## 1. "New App" dialog (Apps → +)

| Field | Value |
|---|---|
| Platforms | iOS |
| Name (30) | `Sleepknoiz`. If the name is taken: `Sleepknoiz: Sleep Sounds` (24) |
| Primary language | English (U.S.) |
| Bundle ID | `com.yourwebsquad.sleepknoiz` |
| SKU (internal, never shown, cannot be changed) | `SLEEPKNOIZ-IOS` |
| User access | Full Access |

## 2. App Information (General → App Information)

| Field | EN | FR (add the French localization) |
|---|---|---|
| Name (30) | Sleepknoiz | Sleepknoiz |
| Subtitle (30) | Real sounds for deep sleep | De vrais sons pour bien dormir |

| Field | Value |
|---|---|
| Primary category | Health & Fitness |
| Secondary category | Lifestyle |
| Content rights | **Yes**, the app contains third-party content, and you have the rights to use it (CC0, public domain and CC BY recordings, credited in Settings → Credits) |
| Age rating | Answer **None / No** to every question (no ads, no web access, no user content, no messaging, no gambling, no medical advice). Result: **4+** |
| License agreement | Apple's standard EULA |

## 3. App Privacy

| Field | Value |
|---|---|
| Privacy policy URL (EN) | https://yourwebsquad.com/en/apps/privacy/ |
| Privacy policy URL (FR) | https://yourwebsquad.com/fr/apps/confidentialite/ |
| Data collection | **No, we do not collect data from this app** → label "Data Not Collected" |

This matches `PrivacyInfo.xcprivacy`: no tracking, no data types collected.

## 4. Pricing and Availability

| Field | Value |
|---|---|
| Price | Free (USD 0.00) |
| Availability | All countries and regions |
| Pre-order | No |

## 5. In-app purchases (Monetization → In-App Purchases), 5 × Non-Consumable

Create all five before submitting, and attach them on the version page (section "In-App Purchases and Subscriptions"): the first ones must be reviewed together with the app.

| Reference name | Product ID | Price | Family Sharing |
|---|---|---|---|
| Pack Rain & Storm | `com.yourwebsquad.sleepknoiz.pack.rainstorm` | 1.99 | On |
| Pack Forests | `com.yourwebsquad.sleepknoiz.pack.forests` | 1.99 | On |
| Pack Water & Wind | `com.yourwebsquad.sleepknoiz.pack.water` | 1.99 | On |
| Pack Home | `com.yourwebsquad.sleepknoiz.pack.home` | 1.99 | On |
| Pack All packs | `com.yourwebsquad.sleepknoiz.pack.all` | 5.99 (provisional, see PLAN §13) | On |

Localizations (display name / description):

| Product | EN | FR |
|---|---|---|
| rainstorm | Rain & Storm / Seven storms: rain on canvas, cloudbursts, distant thunder. | Pluie et orage / Sept orages : pluie sur la toile, trombes d’eau, tonnerre lointain. |
| forests | Forests / Seven forests, from alpine woods to the Amazon at night. | Forêts / Sept forêts, des bois d’altitude à la nuit amazonienne. |
| water | Water & Wind / Mountain brooks and wind in the pines. | Eau et vent / Ruisseaux de montagne et vent dans les pins. |
| home | Home / *to update once the new Home sounds are chosen* | Maison / *idem* |
| all | All packs / All four packs at a better price. | Tous les packs / Les quatre packs à prix réduit. |

For each product:
- **Review screenshot**: a screenshot of the store sheet showing that pack (any iPhone size).
- **Review notes**: `Non-consumable sound pack. Unlocks its sounds in the main grid. Restore: Settings → Restore purchases.`

Keep `Products.storekit` identical (names, descriptions, prices).

## 6. Version 1.0 (iOS App → 1.0 Prepare for Submission)

### Texts

**Promotional text** (170, can be changed without review)

- EN: Real recordings made into seamless loops: storms, forests, brooks and a fire by the hearth. Mix up to five, set a timer, and drift off.
- FR: De vrais enregistrements en boucles sans couture : orages, forêts, ruisseaux et feu de cheminée. Mélangez-en cinq, réglez le minuteur, endormez-vous.

**Keywords** (100, comma-separated, no spaces after commas, no repeats of words already in the name or subtitle)

- EN: `white noise,rain,storm,thunder,forest,fan,fireplace,relax,nap,ambient,nature,insomnia,mixer,timer`
- FR: `bruit blanc,pluie,orage,tonnerre,forêt,ventilateur,feu,cheminée,relaxation,sieste,nature,insomnie`

**Description** (4000)

EN:

```
Sleepknoiz plays real recordings, not synthesized imitations. Thunderstorms recorded in the Rocky Mountains, dawn in the Amazon, a mountain brook, a fire crackling in the hearth: each one is carefully trimmed into a seamless loop, so you never hear where it starts again.

MIX YOUR NIGHT
Play up to five sounds at once, each with its own volume. Rain on canvas with distant thunder, wind in the pines over a brook: save the mixes you love and find them on the home screen.

FALL ASLEEP, THEN SILENCE
Set a sleep timer and the sound fades out gently over thirty seconds. Sleepknoiz keeps playing with the screen locked and shows on the Lock Screen and in Control Center.

ALWAYS AT HAND
A widget starts your last mix in one tap. Ask Siri or Shortcuts: "Play my last mix in Sleepknoiz".

FREE TO START
White, pink and brown noise and a real rain recording are free, with no time limit.
Sound packs are a one-time purchase, shared with your family: Rain & Storm, Forests, Water & Wind, Home. Or take them all at a better price.

NO ACCOUNT, NO ADS, NO SUBSCRIPTION
No tracking, ever. Nothing leaves your iPhone.
```

FR:

```
Sleepknoiz diffuse de vrais enregistrements, pas des imitations synthétiques. Orages enregistrés dans les Rocheuses, aube en Amazonie, ruisseau de montagne, feu qui crépite dans la cheminée : chacun est découpé avec soin en une boucle sans couture, pour ne jamais entendre où il recommence.

COMPOSEZ VOTRE NUIT
Jusqu’à cinq sons à la fois, chacun avec son volume. Pluie sur la toile et tonnerre lointain, vent dans les pins au-dessus d’un ruisseau : enregistrez vos mélanges préférés et retrouvez-les sur l’écran d’accueil.

ENDORMEZ-VOUS, PUIS LE SILENCE
Réglez le minuteur : le son s’éteint en douceur sur trente secondes. Sleepknoiz continue écran verrouillé et s’affiche sur l’écran verrouillé et dans le centre de contrôle.

TOUJOURS À PORTÉE
Un widget lance votre dernier mélange d’un geste. Demandez à Siri ou à Raccourcis : « Lance mon dernier mélange dans Sleepknoiz ».

GRATUIT POUR COMMENCER
Les bruits blanc, rose et brun et un vrai enregistrement de pluie sont gratuits, sans limite de temps.
Les packs de sons s’achètent une fois et se partagent en famille : Pluie et orage, Forêts, Eau et vent, Maison. Ou prenez-les tous à prix réduit.

SANS COMPTE, SANS PUB, SANS ABONNEMENT
Aucun pistage, jamais. Rien ne quitte votre iPhone.
```

### URLs and other fields

| Field | Value |
|---|---|
| Support URL (required) | A page on yourwebsquad.com with a contact (to create or confirm, e.g. https://yourwebsquad.com/en/apps/sleepknoiz/) |
| Marketing URL (optional) | Same page, or leave empty |
| Version | 1.0 (from `Config/Base.xcconfig`) |
| Copyright | 2026 Your Web Squad LTD |
| Routing app coverage file | None |

### Screenshots

- iPhone only (the app targets iPhone). One size is enough: **6.9"** (1320 × 2868 or 1290 × 2796 portrait), 3 to 10 images. App Store Connect scales them down for smaller iPhones.
- Suggested set: the sound grid with sounds playing, the mixer, the running sleep timer, saved mixes, the store sheet, the widget. Dark appearance (the Graphite look shows best).
- Make the same set in French for the FR localization (the app follows the device language).
- App preview video: optional, skip for 1.0.

### Build

- Xcode → Product → Archive (Release, Any iOS Device) → Distribute → App Store Connect → Upload. Then pick the build on the version page.
- Export compliance: answered by `ITSAppUsesNonExemptEncryption = NO` in the Info.plist, no question to answer.

### App Review Information

| Field | Value |
|---|---|
| Sign-in required | No (no account) |
| Contact | First name, last name, phone, e-mail of the person Apple can call |
| Notes | `Sleepknoiz plays bundled sound recordings and generated noise; no account, no network content. Background audio is used to keep sounds playing while the phone is locked during sleep. Five non-consumable packs unlock extra sounds; the store opens from any locked tile or Settings → Restore purchases.` |
| Attachment | None |

### Version release

- Manually release this version (recommended for 1.0: you choose the day after approval).
- Phased release: not relevant for a first version.

## 7. Before you press "Submit for Review"

- [ ] Home pack: new sounds chosen, installed, and the Home IAP description updated (here, in `Products.storekit` and in App Store Connect).
- [ ] Bundle price confirmed (5.99 is provisional).
- [ ] Night test on a device: sounds play for 8 hours with the screen locked (memory: five long loops use about 170 MB, see PLAN §13), CPU with the screen locked.
- [ ] TestFlight purchase with a Sandbox account: buy, restore, family-shared.
- [ ] App icon: the current one is provisional (AppMark); replace it if you want a designed icon.
- [ ] Support URL page exists.
