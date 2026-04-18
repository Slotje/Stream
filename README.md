# Stream

iOS/iPadOS-app waarmee je films en series van je eigen **Jellyfin**-mediaserver naar
een **Chromecast** streamt — een Chromecast-vervanger voor AirPlay.

> De iPhone fungeert als afstandsbediening. Zodra je op *Cast* tikt haalt de
> Chromecast zélf de stream rechtstreeks op bij je Jellyfin-server, dus de
> kwaliteit is niet beperkt door je telefoon.

## Wat heb je nodig?

- **macOS** met **Xcode 15 of nieuwer** (vereist voor iOS-builds).
- Een **iPhone of iPad** met iOS 17+.
- **Apple ID** → een gratis Apple Developer account volstaat om de app via Xcode
  op je eigen toestel te zetten. Betaald ($99/jaar) is alleen nodig voor App
  Store-distributie of langere geldigheid dan 7 dagen.
- **Chromecast** (Chromecast 3, Ultra, Google TV, of ingebouwd in een tv).
- **Jellyfin-server** draaiend op NAS, Raspberry Pi, Mac of PC — zie
  <https://jellyfin.org>. Zorg dat de server en je iPhone/Chromecast op **hetzelfde
  WiFi-netwerk** zitten.
- **CocoaPods** (`sudo gem install cocoapods`) — installeert de Google Cast SDK.
- **XcodeGen** (`brew install xcodegen`) — genereert het Xcode-project uit
  `project.yml`, zodat het niet in git hoeft.

## Project opzetten (eenmalig)

```bash
# 1. Clone of open deze repo
cd Stream

# 2. Genereer StreamApp.xcodeproj op basis van project.yml
xcodegen generate

# 3. Installeer Google Cast SDK via CocoaPods
pod install

# 4. Open de workspace (NIET het .xcodeproj)
open StreamApp.xcworkspace
```

In Xcode:

1. Selecteer het target **StreamApp**.
2. Tab **Signing & Capabilities** → kies je persoonlijke Apple-team. Xcode
   genereert dan automatisch een provisioning profile.
3. Pas eventueel de **Bundle Identifier** aan (bv. `com.jouwnaam.stream`) — hij
   moet wereldwijd uniek zijn voor je team.
4. Sluit je iPhone/iPad aan met een kabel en kies hem als run-destination.
5. ⌘R om te builden en te installeren.
6. Op het toestel één keer **Instellingen → Algemeen → VPN & Apparaatbeheer** om
   de ontwikkelaar te vertrouwen (alleen bij gratis account).

## App-flow

1. **Eerste start**: vul de URL van je Jellyfin-server in (bv.
   `http://jellyfin.local:8096`). Tik *Controleer server* → groene bevestiging.
2. Log in met je Jellyfin-gebruikersnaam en -wachtwoord. Toegangstoken wordt in
   de **Keychain** bewaard.
3. **Bibliotheek** toont posters. Via het hamburger-menu wissel je tussen
   libraries (Films, Series, ...).
4. Tik op de **Cast-knop** in de rechterbovenhoek en kies je Chromecast.
5. Open een film of aflevering → knop **Cast naar <naam>** start afspelen op de
   Chromecast. De **expanded controller** opent automatisch met pauze, seek,
   volume, ondertitel-selectie.
6. De **mini-controller** onderaan blijft zichtbaar zolang er iets speelt, ook
   als je terug bladert in de bibliotheek.

## Transcoding (H.264/AAC)

Chromecasts kunnen niet alles direct afspelen (HEVC 10-bit, DTS, enz.). In de
detailweergave kun je **"Forceer transcoding"** aanzetten — dan bouwt Jellyfin
een HLS-stream naar `h264/aac`. Laat 'm uit als direct-play werkt: dat is
kwalitatief beter en belast de server niet.

## Projectstructuur

```
Stream/
├── Podfile                         Google Cast SDK via CocoaPods
├── project.yml                     XcodeGen-spec → genereert .xcodeproj
├── README.md
└── StreamApp/
    ├── Info.plist                  Bonjour + Local Network permissies
    ├── StreamApp.swift             @main SwiftUI App + RootView
    ├── AppDelegate.swift           Initialiseert GCKCastContext
    ├── Core/
    │   ├── CastManager.swift       Session + loadMedia wrapper
    │   ├── JellyfinClient.swift    REST client + stream-URL builders
    │   ├── KeychainStore.swift     Token opslag
    │   └── AuthStore.swift         ObservableObject voor login-state
    ├── Features/
    │   ├── Connect/ConnectView.swift
    │   ├── Library/LibraryView.swift
    │   ├── Detail/DetailView.swift
    │   └── Player/
    │       ├── CastButton.swift            GCKUICastButton → SwiftUI
    │       ├── MiniController.swift        GCKUIMiniMediaControls host
    │       └── ExpandedController.swift    presentDefaultExpandedMediaControls
    └── Resources/Assets.xcassets
```

## Probleemoplossing

| Symptoom | Oplossing |
|---|---|
| Cast-knop verschijnt niet | Zelfde WiFi? `NSBonjourServices`/`NSLocalNetworkUsageDescription` aanwezig in Info.plist? Eerste start: iOS vraagt toestemming voor lokaal netwerk — deze moet *Toestaan* zijn (Instellingen → Stream). |
| "Server niet bereikbaar" | URL inclusief poort (`:8096`). HTTP vs HTTPS klopt. Jellyfin bereikbaar vanaf het iPhone-netwerk (niet alleen localhost). |
| Film start niet op Chromecast | Zet *Forceer transcoding* aan. Check Jellyfin server-log voor codec- of container-issues. |
| Build-fout over arm64 simulator | De `EXCLUDED_ARCHS` in `Podfile` dekt dit; run `pod install` opnieuw. |
| App valt na 7 dagen uit | Gratis dev-account beperking. Open Xcode en run opnieuw, of neem een betaald account. |

## Uitbreidingen (buiten MVP-scope)

- Voortgangs-sync terug naar Jellyfin (`/Sessions/Playing/Progress`).
- Offline download.
- Custom Styled Media Receiver voor eigen branding.
- Plex/Emby adapter achter hetzelfde `JellyfinClient`-achtige protocol.
