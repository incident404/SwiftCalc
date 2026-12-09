# SwiftCalc for macOS

**English** | [Русский](README.ru.md)

A native, compact, keyboard-first multi-line calculator for macOS.

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20Sonoma-blue)
![Architecture](https://img.shields.io/badge/arch-Apple%20Silicon%20(arm64)-orange)
![Swift](https://img.shields.io/badge/Swift-6.1%20%2F%20SwiftUI%20%2B%20AppKit-red)
![Offline](https://img.shields.io/badge/network-100%25%20offline-green)

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/screenshot-variables.png" alt="SwiftCalc multi-line variables and percentages" width="380" />
  &nbsp;&nbsp;&nbsp;
  <img src="docs/screenshots/screenshot-compact.png" alt="SwiftCalc compact mode and inline error handling" width="360" />
</p>

---

## Installation & First Launch

1. Download the latest `SwiftCalc-*-arm64.dmg` from [Releases](https://github.com/incident404/SwiftCalc/releases/latest).
2. Open the `.dmg` and drag **SwiftCalc.app** into **Applications**.
3. Because the app is not notarized with a paid Apple Developer certificate, macOS Gatekeeper may show *"SwiftCalc Not Opened"* on first launch:
   - **Via System Settings (recommended):** Click **Done**, open **System Settings → Privacy & Security**, scroll down to **Security**, and click **Open Anyway** next to SwiftCalc.
   - **Or via Terminal:**
     ```bash
     xattr -cr /Applications/SwiftCalc.app
     ```

---

## 1. Features & Concept

- **1 to 10 calculation rows**: opens with 1 row on first launch; an empty row evaluates to `0`.
- **Automatic window height**: window height is strictly tied to the number of rows (`TitleBarHeight + RowHeight × RowCount`). Manual vertical resizing is disabled; only window width can be resized. No vertical scrolling.
- **MacBook Air 13" & 15" screen adaptation**: row height is automatically calculated from `NSScreen.visibleFrame` (menu bar, Dock, title bar) so all 10 rows always fit on screen at any display scaling.
- **Global variables**: variables (`x=28.5`, `price=250`) are available in any row regardless of declaration order.
- **Reactive dependency recalculation**: editing a variable immediately recalculates all dependent rows in topological order, supporting multi-level chains (`a=10`, `b=a*2`, `c=b+5`).
- **Safe math parser**: recursive-descent parser with no arbitrary code execution.
- **Decimal precision (`Decimal`)**: avoids binary floating-point rounding artifacts (`0.1 + 0.2` equals `0.3` exactly).
- **Keyboard-first workflow**: fast navigation, insertion, and deletion of rows without on-screen keypad buttons.
- **View menu**:
  - Configurable decimal places: `0` to `15` (default `6`).
  - Optional thousands grouping with spaces (`1 234 567.89`).
  - Copying results (`Cmd+C`, `Cmd+Shift+C`) automatically strips visual grouping spaces.
- **State persistence**: automatically restores all expressions, row count, active row, window position/width, and View settings.

---

## 2. Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `Enter` | Insert a new row directly below the current row (up to 10 rows) and move focus to it |
| `↑` | Move to the previous row. If the current row is empty and not the first — delete it and shrink the window |
| `↓` | Move to the next row. On the last row — append a new row (up to 10 rows) |
| `Tab` | Move to the next row (or add a new one on the last row) |
| `Shift+Tab` | Move to the previous row |
| `←` / `→` | Move cursor within the expression |
| `Cmd+A` | Select the expression text |
| `Cmd+C` | Copy selected text if any; otherwise copy the current row's result |
| `Cmd+Shift+C` | Always copy the current row's result (clean number without grouping spaces) |
| `Cmd+Z` / `Cmd+Shift+Z` | Undo / Redo editing |

---

## 3. Supported Operations

| Operation | Example | Result |
|---|---|---|
| Addition | `123+123` | `246` |
| Subtraction | `100-25` | `75` |
| Multiplication | `12*5` | `60` |
| Division | `100/4` | `25` |
| Parentheses | `(10+5)*2` | `30` |
| Negative values | `-25+10` | `-15` |
| Power | `2^8` | `256` |
| Percentages | `100+20%` / `200*10%` | `120` / `20` |
| Decimals | `12.5*2` or `12,5*2` | `25` |
| Decimal accuracy | `0.1+0.2` | `0.3` |

Inline error handling without modal popups: division by zero, unknown variable, circular dependency, duplicate variable declaration, syntax error, and non-Latin input.

---

## 4. Project Structure

```
SwiftCalc/
├── SwiftCalc/
│   ├── main.swift                         # App entry point
│   ├── Info.plist                         # macOS bundle configuration
│   ├── AppIcon.icns                       # Native macOS app icon
│   ├── Engine/                            # UI-independent math engine
│   │   ├── CalcError.swift                # Calculation errors
│   │   ├── Token.swift                    # Lexer and tokens
│   │   ├── ASTNode.swift                  # Abstract syntax tree nodes
│   │   ├── Parser.swift                   # Recursive-descent parser
│   │   ├── Evaluator.swift                # Decimal arithmetic evaluator
│   │   ├── VariableManager.swift          # Dependency graph & global variables
│   │   └── ResultFormatter.swift          # Number formatting & clipboard output
│   ├── UI/                                # User interface
│   │   ├── AppDelegate.swift              # macOS menus (App, Edit, View, Window)
│   │   ├── CalculatorWindowController.swift # AppKit window controller (height lock)
│   │   ├── WindowLayoutManager.swift      # Adaptive row height calculation
│   │   ├── ContentView.swift              # Root SwiftUI view
│   │   ├── CalculatorRowView.swift        # Single row view (expression + result)
│   │   ├── ExpressionTextField.swift      # Custom NSTextField with key handling
│   │   ├── CalculatorViewModel.swift      # ViewModel & state management
│   │   └── CalcTheme.swift                # Dark blue-gray theme
│   └── Persistence/
│       └── PersistenceManager.swift       # Local state persistence
├── SwiftCalcTests/                        # Automated tests
│   ├── EngineTests.swift                  # 44 tests (math, %, variables, formatting)
│   └── TestSupport.swift                  # Cross-platform test runner (Xcode / CLI)
├── SwiftCalc.xcodeproj/                   # Xcode project
├── build.sh                               # Build arm64 .app script
├── run_tests.sh                           # Run all tests script
└── create_dmg.sh                          # Create DMG installer script
```

---

## 5. Build & Run

### Requirements
- **Apple Silicon** Mac (**M1/M2/M3/M4**).
- macOS 14.0 (Sonoma) or newer.
- Swift / Xcode Command Line Tools or Xcode.

### Run Tests
Run all 44 automated tests:
```bash
./run_tests.sh
```

### Build App (`.app`)
Build the native Apple Silicon app bundle without needing Xcode IDE:
```bash
./build.sh
```
The compiled bundle is created at `build/SwiftCalc.app`.

Launch the app:
```bash
open build/SwiftCalc.app
```

### Create Installer `.dmg`
Create a disk image with an `/Applications` symlink:
```bash
./create_dmg.sh
```
The installer image is saved to `build/SwiftCalc-1.1-arm64.dmg`.

### Open in Xcode
Double-click `SwiftCalc.xcodeproj` or run:
```bash
open SwiftCalc.xcodeproj
```
The `SwiftCalc` scheme builds and runs the app; `SwiftCalcTests` runs the unit tests (`Cmd+U`).
