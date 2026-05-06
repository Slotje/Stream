# Split the G

iOS-app waarmee je jouw [Guinness Split the G](https://www.guinness.com/)-poging
laat scoren. Neem een slok tot het bierniveau precies door het midden van de
**G** op je glas loopt, maak een foto, en de app geeft je een score van
**1 t/m 10**. Post 'm in je feed om vrienden te pesten.

## Wat kan de app?

- **Camera-analyse**: Apple Vision herkent het GUINNESS-logo op je glas,
  detecteert de stout/foam-grens en berekent hoe dicht die door het midden
  van de G loopt.
- **Score 1–10** met label (*Splash* → *Legendary Split*).
- **Lokale geschiedenis**: alle pogingen blijven op je toestel (SwiftData).
- **Feed met vrienden**: deel foto + score; alleen wederzijds geaccepteerde
  vrienden zien je posts.
- **Sign in with Apple** — geen wachtwoorden, geen e-mail-tracking.

## Vereisten

- macOS + **Xcode 15** of nieuwer.
- iPhone met **iOS 17+**.
- Apple ID (gratis dev-account volstaat).
- **XcodeGen** (`brew install xcodegen`).
- Een Firebase-project (gratis Spark-tier is ruim voldoende) — zie hieronder.

## Firebase-project opzetten (eenmalig)

1. Ga naar <https://console.firebase.google.com> en maak een project, bv.
   `splitg-<je-initialen>`.
2. Enable:
   - **Authentication** → Sign-in method → **Apple** (aan).
   - **Firestore Database** → in production-mode (rules worden straks
     gedeployd).
   - **Storage** → in production-mode.
3. Voeg onder *Project Settings → Your apps* een **iOS-app** toe met bundle
   ID `com.example.splitg` (of je eigen variant — pas dan `project.yml`
   aan).
4. Download `GoogleService-Info.plist` en plaats het in `SplitG/`. Dit
   bestand staat in `.gitignore`, dus wordt niet gecommit.
5. Installeer de Firebase-CLI (`npm i -g firebase-tools`) en deploy de
   rules:
   ```bash
   firebase login
   firebase use --add     # kies het project
   firebase deploy --only firestore:rules,storage:rules,firestore:indexes
   ```

## Xcode-project genereren

Dependencies worden via **Swift Package Manager** geladen (staat in
`project.yml`). Geen CocoaPods nodig.

```bash
cd Stream
xcodegen generate
open SplitG.xcodeproj
```

In Xcode:

1. Selecteer het target **SplitG** → tab *Signing & Capabilities* → kies je
   persoonlijke Apple-team.
2. Pas eventueel de Bundle Identifier aan (moet uniek zijn voor je team).
3. *Signing & Capabilities* bevat al **Sign in with Apple** via
   `SplitG/SplitG.entitlements`; laat 'm aan staan.
4. Sluit je iPhone aan, kies hem als run-destination, ⌘R.

## App-flow

1. **Onboarding** (één keer) met een referentie-foto.
2. **Sign in with Apple** → kies een unieke username (3–20 tekens,
   `[a-z0-9_]`).
3. **Capture**-tab: richt de camera op je glas, centreer de G in het
   kader, tap de shutter. Binnen ~1 s krijg je een score.
4. **Post naar Feed**, **Delen** via systeem-share-sheet, of **Opnieuw**
   proberen.
5. **Feed**-tab: tijdslijn van jezelf + geaccepteerde vrienden.
6. **Profiel**-tab: je hele lokale historie, vrienden zoeken, verzoeken
   beheren, uitloggen.

## Project­structuur

```
Stream/
├── project.yml                  XcodeGen-spec (SPM → Firebase)
├── firebase.json                firebase deploy-entry
├── firestore.rules              security rules
├── firestore.indexes.json
├── storage.rules
├── README.md
└── SplitG/
    ├── SplitGApp.swift          @main + FirebaseApp.configure()
    ├── RootView.swift           routing (onboarding/auth/main)
    ├── Info.plist               camera + photo permissions
    ├── SplitG.entitlements      Sign in with Apple
    ├── GoogleService-Info.plist.example
    ├── Core/
    │   ├── SplitDetector.swift      Vision + luminance
    │   ├── ScoreCalculator.swift    splitRatio → 1..10
    │   ├── GuinnessTheme.swift      kleuren
    │   └── ImageStore.swift         JPEG's in Documents
    ├── Models/
    │   ├── Attempt.swift            @Model (SwiftData)
    │   ├── AppUser.swift
    │   ├── Post.swift
    │   └── FriendEdge.swift
    ├── Services/
    │   ├── AuthService.swift        SIWA → Firebase
    │   ├── UserService.swift        profielen + username-claim
    │   ├── FriendsService.swift     verzoeken + lijst
    │   ├── PostService.swift        upload + Firestore-write
    │   └── FeedService.swift        live friend-feed
    ├── Features/
    │   ├── Onboarding/OnboardingView.swift
    │   ├── Auth/{SignInView,PickUsernameView}.swift
    │   ├── Main/MainTabsView.swift
    │   ├── Capture/{CameraScreen,CameraView,CameraController,ResultView}.swift
    │   ├── Feed/{FeedView,PostCardView}.swift
    │   └── Profile/{ProfileView,FriendsView,FriendSearchView}.swift
    └── Resources/Assets.xcassets
        ├── AccentColor              Guinness-goud
        ├── StoutBlack
        ├── AppIcon
        ├── Logo                     (placeholder)
        └── PerfectSplitReference    (placeholder)
```

## Assets aanvullen

`PerfectSplitReference` is leeg — plaats daar een rechtenvrije foto van een
pint met een perfecte split (onboarding). Idem voor `Logo` en `AppIcon`.

## Privacy

- Camera-beelden worden lokaal geanalyseerd (Apple Vision); er gaat niks
  naar een server tot *jij* expliciet op **Post naar Feed** tikt.
- Lokale historie blijft op je toestel, ook na uitloggen.
- Feed-posts zijn alleen zichtbaar voor **wederzijds geaccepteerde
  vrienden** (afgedwongen in `firestore.rules` en `storage.rules`).

## Tests

`SplitGTests/ScoreCalculatorTests.swift` valideert de 1–10 mapping
(grenswaarden, slechte-confidence-fallback). Draai ze met ⌘U in Xcode.

Aanrader voor Firebase:

```bash
firebase emulators:start --only auth,firestore,storage
```

en laat de app in DEBUG naar de emulator wijzen (zie
`FirebaseApp.configure()` + optionele `useEmulator(...)`-aanroepen).

## Probleemoplossing

| Symptoom | Oplossing |
|---|---|
| Crash bij start met "FirebaseApp.configure" | `GoogleService-Info.plist` staat niet in `SplitG/`. |
| Sign in with Apple mislukt | Apple-method niet enabled in Firebase Auth, of Apple-team niet gekoppeld in Xcode. |
| "Permission denied" bij post | Rules niet gedeployd (`firebase deploy --only firestore:rules,storage:rules`). |
| Score is altijd 1 (*Splash*) | Logo zat niet volledig in beeld; zorg voor goede belichting en een scherpe GUINNESS-tekst. |
| Vrienden-zoekopdracht leeg | Index-propagatie duurt soms een minuut na het aanmaken van een nieuwe user. |

## Vervolgideeën (out of scope v1)

- Push-notificaties bij friend-request of nieuwe post.
- Leaderboard per week / maand.
- Moderatie + *rapporteer*-flow.
- Android/web-client via Firebase hetzelfde datamodel.
