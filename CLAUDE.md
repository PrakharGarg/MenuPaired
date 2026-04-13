# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**MenuPaired** is an iOS app that helps restaurant diners pair wines with food. Users photograph a food menu and a wine menu; the app extracts items from both using on-device OCR, lets the user pick which dishes they're ordering, then calls the Claude API to return wine pairing recommendations with a dinner-flow progression.

## Tech Stack

- **Language:** Swift 5.9, iOS 17.0+
- **UI:** SwiftUI, MVVM
- **OCR:** `VisionKit` (`VNRecognizeTextRequest`, `.accurate` level)
- **AI Pairing:** Claude API (`claude-sonnet-4-6`) via `URLSession`, prompt caching on system prompt
- **Project scaffold:** `xcodegen` — run `xcodegen generate` after adding any new Swift files

## Build & Run

```bash
# After adding new files, regenerate the Xcode project
xcodegen generate

# Build (terminal)
xcodebuild -scheme MenuPaired -destination 'platform=iOS Simulator,name=iPhone 16' build

# Run tests
xcodebuild test -scheme MenuPaired -destination 'platform=iOS Simulator,name=iPhone 16'

# Run a single test class
xcodebuild test -scheme MenuPaired -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:MenuPairedTests/PairingServiceTests
```

## API Key

Stored in `Config.xcconfig` (gitignored). Injected into `Info.plist` as `$(CLAUDE_API_KEY)` and read at runtime by `AppConfig.claudeAPIKey`. Never commit this file.

## File Structure

```
MenuPaired/
├── App/
│   ├── MenuPairedApp.swift         # @main, root view is HomeView (not ScanView)
│   └── AppConfig.swift             # reads CLAUDE_API_KEY from Bundle; fatalError if missing
├── Features/
│   ├── Home/
│   │   └── HomeView.swift          # "Perfect Pour" branded landing screen; presents ScanView via fullScreenCover
│   ├── Scan/
│   │   ├── ScanView.swift          # Full-screen AVFoundation camera UI; gold corner brackets; PhotosPicker fallback
│   │   ├── ScanViewModel.swift     # drives OCR, step machine, per-photo line storage ([[String]])
│   │   ├── CameraSession.swift     # AVCaptureSession wrapper; @Published capturedImage, isFlashOn, isAuthorized
│   │   └── FoodItemSelectionView.swift  # checklist: pick dishes or skip; NSRegularExpression for price parsing
│   ├── Pairing/
│   │   ├── PairingView.swift       # loading/error states; .task triggers fetch; passes tagline to ResultsView
│   │   └── PairingViewModel.swift  # calls PairingService; exposes pairings + tagline
│   └── Results/
│       ├── ResultsView.swift       # page header with dynamic tagline pull-quote; ForEach PairingCardViews
│       └── PairingCardView.swift   # course badge; dish name/description; wine rows with gold left border
├── Models/
│   ├── MenuType.swift              # enum: food | wine
│   ├── PairingResult.swift         # Codable: dish: String, recommendations: [WineRecommendation]; also PairingResponse
│   └── WineRecommendation.swift    # Codable: name, reason, dinnerCourse, isFlowPick: Bool
└── Services/
    ├── MenuOCRService.swift        # VNRecognizeTextRequest → async [String]
    ├── MenuItemParser.swift        # groups OCR lines: "Dish • price" + next description → one string
    └── PairingService.swift        # Claude API client; returns PairingResponse (tagline + pairings array)
```

## Key Architecture Details

### App Entry & Navigation
- `MenuPairedApp.swift` root is `HomeView()` (not `ScanView`)
- `HomeView` presents `ScanView` via `.fullScreenCover` — avoids nested `NavigationStack` issues
- `ScanView` has its own `NavigationStack`; all subsequent screens push onto it

### HomeView ("Perfect Pour")
- Full-bleed burgundy→charcoal gradient hero
- `PERFECT POUR` masthead with gold rule and wineglass icon
- Large italic serif headline "Find your perfect pairing."
- `SCAN MENUS →` button with 135° burgundy gradient, ghost border
- Editorial tip card at bottom (no external links)

### Scan Flow (ScanStep enum)
```
captureFood → selectFoodItems → captureWine → ready → (NavigationLink) → PairingView
```
- `ScanView` is full-screen camera UI with gold corner bracket overlay, animated scan line, step label ("FOOD MENU" / "WINE MENU") above frame, `×` cancel button top-left
- `CameraSession` handles AVFoundation; `isUnavailable` flag shows placeholder on simulator
- Camera starts in `.onAppear` (if already authorized) and in `.onChange(of: camera.isAuthorized)` (after permission prompt)
- `ScanViewModel` stores OCR results as `[[String]]` (one sub-array per photo) enabling per-photo discard
- `discardPhoto(at:for:)` removes sub-array at index; `foodMenuLines`/`wineMenuLines` are computed flatMaps
- `finalizeFoodCapture()` / `finalizeWineCapture()` guard `photoCount > 0 && !isProcessing`
- After food OCR: advances to `.selectFoodItems`; `ScanView` pushes `FoodItemSelectionView` via `navigationDestination(isPresented:)`
- `confirmFoodSelection(_ items:)` stores selected items; `skipFoodSelection()` uses all
- `effectiveFoodItems` — the items sent to Claude — is the selected subset, or `groupedFoodLines` if skipped
- No "Menus Scanned" intermediate screen — goes straight from `captureWine → ready → PairingView`

### Menu Item Grouping (`MenuItemParser`)
Restaurant menus have a dish name line ("Carpaccio Gallego • 25") followed by a description line. `MenuItemParser.group(_:)` detects price-marker lines (regex: `• N`, `€N`, `$N`) and joins each with the following non-price line into one string separated by ` — `.

`PairingCardView` splits on ` — ` for display: dish name (stripped of price) as headline, description as caption.

### Price Regex — Use NSRegularExpression
The `•` bullet (U+2022) in regex literals causes Swift compiler/SourceKit parse errors. Always use `NSRegularExpression` with the Unicode escape `\u{2022}`:
```swift
let pattern = "\\s*[\u{2022}€$]\\s*(\\d+(?:[.,]\\d+)?)\\s*$"
```

### Claude API (`PairingService`)
- Model: `claude-sonnet-4-6`
- System prompt is prompt-cached (`cache_control: ephemeral`) — do not move pairing logic to the user turn
- Returns a `PairingResponse` object (defined in `PairingResult.swift`):
  ```json
  {
    "tagline": "string",
    "pairings": [{"dish": "string", "recommendations": [{"name": "string", "reason": "string", "dinnerCourse": "string", "isFlowPick": bool}]}]
  }
  ```
- `tagline`: unique evocative sentence (max 20 words) describing the wine journey for the specific meal
- `dinnerCourse` values: `"Aperitif"`, `"First Course"`, `"Second Course"`, `"Main Course"`, `"Cheese Course"`, `"Dessert"`, `"Any Course"`
- Exactly one recommendation per dish has `isFlowPick: true`
- `"Any Course"` is suppressed in the UI — no badge shown on card header or wine row label

### Design System ("Sommelier's Editorial")
All screens follow this system. Reference mockups live in `~/Downloads/` (scanner, food_menu, analyze, pairing).

**Brand tokens (use these exact values):**
| Token | Hex | SwiftUI |
|---|---|---|
| Cream / Surface | `#fbfaee` | `Color(red: 0.984, green: 0.980, blue: 0.933)` |
| Burgundy / Primary | `#2a0002` | `Color(red: 0.165, green: 0.004, blue: 0.008)` |
| Deep Burgundy / Primary Container | `#4a0e0e` | `Color(red: 0.290, green: 0.055, blue: 0.055)` |
| Gold / Secondary | `#775a19` | `Color(red: 0.467, green: 0.353, blue: 0.098)` |
| Charcoal / On-Surface | `#1b1c15` | `Color(red: 0.106, green: 0.110, blue: 0.082)` |
| Surface Low | `#f5f4e8` | `Color(red: 0.961, green: 0.957, blue: 0.910)` |
| On-Surface Variant | `#544341` | `Color(red: 0.329, green: 0.263, blue: 0.255)` |
| Outline Variant | `#dac1bf` | `Color(red: 0.855, green: 0.757, blue: 0.749)` |

**Typography:**
- Headlines/dish names: `Font.custom("NewYorkSmall-Regular", size: N)` (iOS New York serif)
- Body/labels: `Font.system(size: N, weight: ...)` with Manrope tracking
- No pure black — always use Charcoal `#1b1c15`

**Key rules:**
- No 1px divider lines — use background tone shifts or `outlineVar.opacity(0.3)` ghost rules
- Corner radius: `rounded-sm` = 2–4pt only; never large rounding
- Cards use `surfaceLow` (#f5f4e8) background
- Floating nav/overlays: cream at 80% opacity + 20px backdrop blur (glassmorphism)
- Cellar shadow: `color: #1b1c15, opacity: 6%, blur: 40px, y: 12px`
- Buttons: `burgundyD` background, cream text, 2–3pt corner radius
- Secondary action: gold text, transparent bg, gold ghost border at 20% opacity

**Screen-specific notes:**
- `ScanView`: `navigationBarHidden(true)` (not `.toolbarVisibility` — iOS 18+ only); camera unavailable on simulator shows placeholder
- `PairingView` (loading): suppress nav bar with `.navigationBarHidden(viewModel.isLoading || viewModel.error != nil)`
- `PairingCardView`: 2pt gold `Rectangle` as left border on flow-pick wine rows; non-flow picks at `.opacity(0.85)`; `"Any Course"` suppressed from badges

### SourceKit Warnings
All cross-file "Cannot find X in scope" errors from SourceKit are false positives — files are analyzed individually without project context. They disappear once the project is compiled in Xcode.
