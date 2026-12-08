<p align="center">
  <img src="docs/images/logo.svg" width="72" height="72" alt="Aim logo">
</p>

<h1 align="center">Aim</h1>

<p align="center">
  A physical app blocker for iPhone. Tap your phone on an NFC tag to block distracting apps. Tap again to get them back.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-iOS%2018%2B-FF5A1F" alt="Platform: iOS 18+">
  <img src="https://img.shields.io/badge/swift-SwiftUI-FF5A1F" alt="SwiftUI">
  <img src="https://img.shields.io/badge/tags-NTAG213%20%7C%20NTAG215-555" alt="NFC tags: NTAG213, NTAG215">
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#features">Features</a> ·
  <a href="#the-tag">The tag</a> ·
  <a href="#known-limits">Known limits</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#local-development">Development</a> ·
  <a href="#release-to-the-app-store">Release</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

<p align="center">
  <img src="docs/images/onboarding.png" width="260" alt="Welcome screen with the Aim reticle">
  <img src="docs/images/home-light.png" width="260" alt="Home screen in light mode">
  <img src="docs/images/home-dark.png" width="260" alt="Home screen in dark mode">
</p>

---

Aim makes your phone harder to use without your intent. You pick the apps and websites to block, put an NFC tag somewhere away from your desk, and the only way to end a session is to walk over and tap it.

- **Physical.** Unlocking needs a real object. A $0.30 NFC sticker, a printed QR code or a barcode works.
- **Built on Screen Time.** Blocking uses Apple's FamilyControls, ManagedSettings and DeviceActivity frameworks, so blocked apps show a system shield instead of a fake overlay.
- **Local only.** No account, no server, no analytics. Profiles and history stay on the phone in SwiftData.
- **Strict when you want it.** A profile can require one specific tag, so a spare sticker can't end the session.

## Quick start

You need a Mac with Xcode 26 or later and an iPhone with NFC (iPhone 7 or later) on iOS 18 or later.

```sh
git clone https://github.com/Mohanad139/aim.git
cd aim
make build        # simulator build, no signing needed
```

To run it on your phone, open `aim.xcodeproj`, set your team under **Signing & Capabilities** for every target, plug in the phone and press Run. Screen Time and NFC do not work in the simulator.

---

## Features

### Profiles

A profile is a set of apps, app categories and websites plus a blocking strategy. Make one for work, one for sleep, one for the gym. Each profile can have a schedule, a break allowance, a focus message on the shield and its own unlock rules.

### Blocking strategies

| Strategy | Start | Stop |
| --- | --- | --- |
| NFC | Tap a tag | Tap the same tag |
| NFC + manual | Button in the app | Tap a tag |
| NFC + timer | Pick a duration | Timer ends, or tap a tag to end early |
| NFC pause timer | Tap a tag | Tap once to pause, tap again during the pause to stop |
| NFC temporary access | Tap a tag | Tap a tag; a set number of short opens are allowed meanwhile |
| QR / barcode (all five variants) | Scan a code | Scan the same code |
| Manual | Button in the app | Button in the app |
| Shortcut timer | iOS Shortcuts | Timer ends |

### Strict unlocks

Attach approved tags or codes to a profile and only those can stop it. Other tags are rejected even if they hold a valid Aim link.

### Breaks and insights

Optional break minutes can be split across a session. Aim records session history, streaks and per-profile stats on the device.

### Lock Screen, widgets and Siri

Live Activities show the running session on the Lock Screen and in the Dynamic Island. Home Screen and Control Center widgets start and stop profiles. App Intents give Siri and Shortcuts commands such as "Start Work in Aim", "Stop my session in Aim" and "Start a break in Aim".

### Look

Aim Orange by default, with 19 other theme colors and five app icons: Default, Blue, Mono, Pop and Dark. See [docs/BRAND.md](docs/BRAND.md).

---

## The tag

Any NTAG213 or NTAG215 sticker works. In the app, open a profile and write it to a tag: Aim stores one link on the tag,

```text
https://<your-domain>/profile/<PROFILE_UUID>
```

and tapping the tag opens Aim through that universal link. The same link printed as a QR code works with the QR strategies.

The tag is passive, with no battery and no charging; the phone powers it during the tap. For a finished object, print one of the single-color enclosures in [`hardware/`](hardware/): a 56 mm puck with magnets, a 54 mm stone, or a key fob. Each prints as a base and a cap with no pause, supports or glue: stick the sticker in the base recess, press the cap on, and crush ribs hold it shut. STLs are in `hardware/stl/`, and `python3 hardware/aim_tag.py` regenerates them (needs `manifold3d`, `trimesh`, `numpy`). Keep magnets off the antenna; one magnet behind the sticker stops it reading.

---

## Known limits

- Universal links use `useaim.xyz`. The site in `site/` (support, privacy, `apple-app-site-association`) deploys to GitHub Pages on push.
- Shipping needs Apple's Family Controls **distribution** entitlement for the app and all four extensions. Without it the app runs only on development devices.
- Screen Time cannot block the Phone app, and a determined user can still turn off Screen Time access for Aim in Settings.
- Background tag reading (tapping without opening Aim first) needs the phone unlocked and only works with tags that hold an NDEF URL, which is what Aim writes.
- No Android version.

---

## Architecture

```mermaid
flowchart LR
  T[NFC tag or QR code] -->|universal link / Core NFC| A
  subgraph iPhone
    A[Aim app<br/>SwiftUI + SwiftData]
    G[(App Group<br/>shared defaults + data)]
    M[Device Monitor extension<br/>schedules, timers]
    SC[Shield Config extension<br/>shield look]
    SA[Shield Action extension<br/>shield buttons]
    W[Widget extension<br/>widgets, Live Activity, controls]
    ST[Screen Time<br/>ManagedSettings store]
  end
  A --> G
  A --> ST
  M --> G
  M --> ST
  SC --> G
  SA --> G
  W --> G
  ST -->|blocked app opened| SC
```

- **App** (`Aim/`): SwiftUI views, SwiftData models (`BlockedProfiles`, `BlockedProfileSession`), the strategy implementations in `Aim/Models/Strategies`, Core NFC read/write in `Aim/Utils/NFCWriter.swift` and the App Intents in `Aim/Intents`.
- **Device Monitor** (`AimDeviceMonitor/`): DeviceActivity extension that starts and stops scheduled and timed sessions while the app is closed.
- **Shield Config** (`AimShieldConfig/`) and **Shield Action** (`AimShieldAction/`): the screen shown over a blocked app and what its buttons do.
- **Widget** (`AimWidget/`): Home Screen and Control Center widgets plus the Live Activity.
- **Shared** (`AimShared/`): code compiled into more than one target.

Every target talks through the App Group `group.com.mohanad139.aim`. [AGENTS.md](AGENTS.md) documents code conventions.

---

## Local development

```sh
make help       # list commands
make build      # build for the simulator
make test       # unit tests (aimTests) on iPhone 17 Pro simulator
make test-all   # unit tests + end-to-end UI walkthrough (aimUITests)
make lint       # swift-format check; make lint-fix to apply
```

Swift packages: [CodeScanner](https://github.com/twostraws/CodeScanner) for QR and barcode scanning. Xcode resolves it on first build.

---

## Configuration

Identifiers live in `aim.xcodeproj/project.pbxproj` and the `.entitlements` files.

| What | Value | Where to change |
| --- | --- | --- |
| Bundle ID prefix | `com.mohanad139.aim` | Each target's build settings |
| App Group | `group.com.mohanad139.aim` | Every `.entitlements` file and `ThemeManager.swift` |
| Universal-link domain | `useaim.xyz` | `Aim/aim.entitlements`, profile link builders, widgets |
| Team ID | not set | Signing & Capabilities on every target |
| Tip jar products | `tip_developer_support`, `_5`, `_10` | `Aim/Utils/TipManager.swift`, App Store Connect |

---

## Release to the App Store

1. Enroll in the Apple Developer Program and set the Team ID on all seven targets.
2. Register the bundle IDs and the App Group in the developer portal.
3. Request the Family Controls distribution entitlement for `com.mohanad139.aim` and each extension. Apple reviews each request; expect days to weeks.
4. Replace `useaim.xyz` with your domain and host `site/` there.
5. Create the app record in App Store Connect, add the tip products if you keep the tip jar, then `make app-release VERSION=1.0.0` or archive from Xcode.

---

## Roadmap

- Real universal-link domain and AASA file
- Fresh onboarding and home artwork in the Aim style
- Sell a finished Aim tag: printed disc, magnet, pre-written link
- Android version with an AccessibilityService blocker

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) for setup and checks, and [AGENTS.md](AGENTS.md) for conventions.

## License

See [LICENSE](LICENSE).
