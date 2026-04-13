# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**MenuPaired** is an iOS app that helps restaurant diners pair wines with food. Users photograph a food menu and a drink/wine menu; the app extracts the items from both and surfaces pairing recommendations.

## Tech Stack (Planned)

- **Language:** Swift
- **UI:** SwiftUI
- **Camera/OCR:** `VisionKit` (`VNRecognizeTextRequest`) for on-device text recognition from menu photos
- **AI Pairing:** Anthropic Claude API (via `URLSession` or the Anthropic Swift SDK) to reason over extracted menu items and return pairing suggestions
- **Data persistence:** SwiftData (or CoreData) for saving past scans / favorites

## Build & Run

Open `MenuPaired.xcodeproj` (or `MenuPaired.xcworkspace` if using CocoaPods/SPM with local packages) in Xcode, select a simulator or connected device, and press ⌘R.

```bash
# Build from terminal (simulator)
xcodebuild -scheme MenuPaired -destination 'platform=iOS Simulator,name=iPhone 16' build

# Run tests
xcodebuild test -scheme MenuPaired -destination 'platform=iOS Simulator,name=iPhone 16'

# Run a single test class
xcodebuild test -scheme MenuPaired -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:MenuPairedTests/PairingEngineTests
```

## High-Level Architecture

```
MenuPaired/
├── App/                  # App entry point, environment setup, API key injection
├── Features/
│   ├── Scan/             # Camera capture + VisionKit OCR for food & drink menus
│   ├── Pairing/          # Sends extracted menu text to Claude API, parses response
│   └── Results/          # Displays pairing cards (dish → recommended wines)
├── Models/               # MenuItem, WineItem, PairingResult (Codable/SwiftData models)
├── Services/
│   ├── MenuOCRService    # Wraps VNRecognizeTextRequest; returns [String] of menu lines
│   └── PairingService    # Builds Claude prompt, calls API, decodes structured pairings
└── Resources/            # Assets, localization
```

### Key Data Flow

1. **Scan screen** — User photographs food menu → `MenuOCRService` extracts text lines → same for drink menu.
2. **Pairing request** — `PairingService` formats both lists into a structured prompt and calls the Claude API, requesting a JSON response mapping each dish to 1–3 wine recommendations with a short rationale.
3. **Results screen** — Decoded `[PairingResult]` rendered as scrollable cards; user can save favorites.

### Claude API Integration

Use the Anthropic Swift SDK or a thin `URLSession` wrapper. Store the API key in `Config.xcconfig` (gitignored) and inject via `Info.plist`. Request structured output by asking Claude to respond with JSON matching a defined schema. Include prompt caching headers on the system prompt (pairing knowledge) to reduce latency and cost on repeated scans.

### Camera / OCR Notes

- Request `NSCameraUsageDescription` in `Info.plist`.
- `VNRecognizeTextRequest` with `.accurate` recognition level gives best results on menu typography; run on a background queue.
- Pre-process the `UIImage` (contrast boost) before passing to Vision if menu photos are dark or glare-heavy.
