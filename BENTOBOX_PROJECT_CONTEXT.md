# BentoBox — Project Context

## What is BentoBox?

BentoBox is a **macOS menu bar window tiling app**. It lives in the system menu bar and arranges visible application windows into bento-box-style grid layouts. Users click the menu bar icon to open a full-screen overlay editor where they can preview, adjust, and confirm window arrangements before any windows actually move.

**Product name:** BentoBox
**Repository:** https://github.com/graysn/bentobox
**Branch:** `claude/macos-window-layout-app-oXIl0`
**Bundle ID:** `com.bentobox.app`

---

## Technology Stack

- **Language:** Swift 5.0
- **Framework:** AppKit (pure, no SwiftUI)
- **Minimum deployment target:** macOS 13.0 (Ventura)
- **Xcode project format:** objectVersion 56
- **No storyboards or nibs** — fully programmatic UI with explicit `main.swift` entry point
- **No third-party dependencies** — 100% first-party Apple frameworks
- **Key system APIs:**
  - **Accessibility API** (`AXUIElement`) — for moving/resizing windows
  - **CGWindowList** — for enumerating visible windows
  - **NSStatusItem** — for the menu bar icon
  - **NSVisualEffectView** — for background blur on the overlay
  - **CGWindowLevelForKey(.screenSaverWindow)** — overlay renders above menu bar and dock

---

## App Architecture

BentoBox is a **menu-bar-only app** (`LSUIElement = true`, activation policy `.accessory`). No dock icon.

### Entry Point

`main.swift` — explicit entry point (no `@main` attribute). Creates `NSApplication`, sets `.accessory` activation policy, creates `AppDelegate`, runs the app loop.

### Core Components

| File | Role |
|------|------|
| `AppDelegate.swift` | App lifecycle, global hotkey (⌃⌥⌘B), welcome screen on first launch |
| `StatusBarController.swift` | Menu bar icon, left-click/right-click behavior, layout computation, right-click menu with layout picker + gap stepper |
| `InteractiveEditController.swift` | Full-screen overlay editor orchestration, deferred window moves, template selection, proportions, tile swaps |
| `OverlayWindow.swift` | The overlay window itself + `GridEditorView` (all drawing, mouse interaction) + `EditPillWindow` (floating toolbar) |
| `LayoutEngine.swift` | `LayoutTemplate` struct, `LayoutTemplates` library (all presets), `LayoutIconRenderer`, `LayoutEngine.computeLayout()` |
| `WindowManager.swift` | `ManagedWindow` struct, AX window discovery, move/resize with size→position→size pattern, min-size detection |
| `ScreenManager.swift` | Multi-screen support, mouse-cursor-based screen detection, window-to-screen filtering |
| `BentoLayout.swift` | `WindowAssignment`, `GridSpec`, `BentoLayout`, `BentoLayoutState` (global singleton) |
| `AppCategories.swift` | App classification (large/small) by bundle ID for smart layout sizing |
| `Preferences.swift` | UserDefaults wrapper — gap size, launch at login, onboarding, per-window-count layout preference |
| `AccessibilityHelper.swift` | `AXIsProcessTrusted()` check, permission request, System Settings deep link |
| `WelcomeWindowController.swift` | First-launch onboarding, accessibility permission grant flow |

### Info.plist

Standard AppKit plist. `LSUIElement = true` (agent app, no dock icon). No `NSMainStoryboardFile` or `NSMainNibFile` — the app is entirely code-driven.

### Entitlements

App Sandbox is **disabled** (`com.apple.security.app-sandbox = false`). Required because the Accessibility API (`AXUIElement`) does not work inside a sandboxed app. This means BentoBox **cannot be distributed via the Mac App Store** — it must be distributed directly (notarized + Developer ID).

---

## How the App Works

### Click Behavior

- **Left-click** on menu bar icon → computes a layout (without moving windows), opens the full-screen overlay editor
- **Right-click** on menu bar icon → shows a dropdown menu with layout picker, gap stepper, edit mode toggle, quit

The left/right distinction is implemented via `button.sendAction(on: [.leftMouseUp, .rightMouseUp])` and checking `NSApp.currentEvent.type` in the action handler. The right-click menu uses a temporary `statusItem.menu` assignment that's cleared on the next run loop tick.

### Deferred Window Moves

When the editor opens, **no windows are moved**. `computeLayoutWithoutMoving()` runs the layout engine and stores the result in `BentoLayoutState`, but actual window repositioning only happens when the user clicks "Done" in the pill toolbar (`applyAndExit()`). Cancel/Escape just closes the editor without moving anything.

### The Overlay Editor

A full-screen borderless `NSWindow` at `screenSaverWindow` level (above menu bar and dock) with:

- **Background:** `NSVisualEffectView` with `.fullScreenUI` material + 55% black overlay
- **Grid preview:** Centered at 70% of screen size, shows all 12×8 grid cells as faint outlines
- **Window tiles:** Colored rounded rects with app names, 45% opacity (55% on hover, 12% when faded during resize)
- **Divider drag:** Grid gaps between columns/rows are draggable to adjust proportions
- **Tile edge resize:** Hovering near a tile's edge shows a resize cursor + white edge highlight; dragging resizes the tile on the underlying grid with a dashed ghost preview; non-active tiles fade during resize
- **Tile swap:** Dragging from center of a tile to another swaps the windows; source shows dashed outline, target animates to source position as preview
- **Animation:** Timer-based at 60fps, 0.35s duration, ease-out cubic interpolation (`1 - (1-t)^3`)

### The Pill Toolbar

A floating `NSWindow` at `maximumWindow` level, positioned at top-center of the edit screen. Contains:

1. **Layout template buttons** — visual icons for each layout option
2. **Gap stepper** — +/- buttons with preset steps (0, 4, 8, 12, 16, 20, 24, 32)
3. **Action buttons** — Reset, Cancel, Done (Enter key equivalent)

The pill uses `NSVisualEffectView` with `.popover` material and auto-sizes to fit content.

### Screen-Scoped Editing

Edit mode targets only the screen where the mouse cursor is. The overlay, pill, and all layout computations are scoped to `editScreen`. Multi-monitor setups don't get overlays on screens that aren't being edited.

---

## Grid System

- **12 columns × 8 rows** — defined as `LayoutTemplate.gridCols = 12`, `LayoutTemplate.gridRows = 8`
- Templates use `CellSpec(col, row, colSpan, rowSpan)` to define each window's grid position
- The layout engine converts grid cells to pixel frames using screen dimensions, gap size, and optional custom proportions
- Coordinate conversion: NSScreen uses bottom-left origin; CG/AX uses top-left origin. `convertScreenFrame()` handles the translation.

---

## Layout Templates

Templates are defined as static properties on `LayoutTemplates`. Current inventory:

### 2 Windows (5 options)
- **Equal Split** — 6+6 columns
- **Left Wide** — 8+4 columns
- **Right Wide** — 4+8 columns
- **Top / Bottom** — 5+3 rows
- **Bottom Wide** — 3+5 rows (variable name is `twoTopWide`)

### 3 Windows (6 options)
- **1 Large + 2 Right** — 8-col main + 4-col stack (5/3 split)
- **2 Left + 1 Large** — 4-col stack + 8-col main
- **Three Columns** — 4+4+4
- **1 Top + 2 Bottom** — 12-col top + 2×6 bottom
- **2 Top + 1 Bottom** — 2×6 top + 12-col bottom
- **Center Focus** — 2+8+2 columns (narrow sidebars)

### 4 Windows (6 options)
- **2×2 Grid** — standard 6+6 × 4+4
- **1 Large + 3 Stack** — 8-col main + 3 stacked in 4-col
- **Diagonal Bento** — staggered: 8+4 top, 4+8 bottom
- **Tall Bento** — interlocking: top-left/bottom-right large, alternating
- **Four Columns** — 4+2+2+4
- **Center Split** — 2×6 top (6 rows) + 2×6 bottom (2 rows)

### 5 Windows (6 options)
- **Bento** — 8+4 top, 3×4 bottom
- **2 Top + 3 Bottom** — 2×6 top (5 rows) + 3×4 bottom (3 rows)
- **1 Large + 4 Stack** — 6-col main + 4 stacked in 6-col
- **Mosaic** — asymmetric staggered layout
- **3 Top + 2 Bottom** — 3×4 top + 2×6 bottom
- **T-Shape** — full-width top bar + split below

### 6 Windows (5 options)
- **2×3 Grid** — standard 4+4+4 × 4+4
- **Bento** — large main + 2 right + 3 bottom
- **1 Large + 5 Stack** — 8-col main + 5 stacked in 4-col
- **3 Rows** — staggered 3-row layout (8+4, 4+8, 6+6)
- **Mosaic** — asymmetric 3-column staggered

### 7+ Windows
Dynamic grid generation (`dynamicGrid(for:)`) — auto-computes rows and columns.

### Design Preferences (from user feedback)

- Layouts should produce **practical window shapes** — no ultra-wide or ultra-short cells
- Layouts **don't need to follow a perfect grid** — staggered columns/rows are preferred for a more dynamic "bento box" feel
- Automatic suggestions should be **creative and asymmetric**, not just uniform grids
- The user specifically wants organic, staggered layouts where column breaks don't align across rows

---

## App Classification System

`AppCategories.swift` classifies apps as `large` or `small` by bundle ID prefix:

- **Large** (get more space): Browsers (Safari, Chrome, Arc, Firefox, Brave, Edge, Opera), IDEs (Xcode, VS Code, JetBrains, Sublime Text), email clients, document apps (Pages, Word, Notion, Obsidian, Figma), Terminal/iTerm, System Settings, Finder
- **Small** (get less space): Chat apps (Messages, Slack, Discord, Teams, Telegram, WhatsApp), music (Spotify, Apple Music), utilities (Calculator, Notes, Reminders, Activity Monitor, Preview)
- **Unknown apps** default to small

The layout engine sorts windows by category (large first) so larger apps get placed in bigger cells.

---

## Preferences

Stored in `UserDefaults` via the `Preferences` singleton:

| Key | Type | Default | Purpose |
|-----|------|---------|---------|
| `BentoBox_GapSize` | Int | 16 | Gap size in pixels between windows |
| `BentoBox_LaunchAtLogin` | Bool | false | Launch at login |
| `BentoBox_HasCompletedOnboarding` | Bool | false | Whether welcome screen was completed |
| `BentoBox_Layout_N` | String? | nil | Preferred layout name for N windows |

---

## Window Management Details

### Move/Resize Pattern

`WindowManager.moveAndResize()` uses a **size→position→size** three-step pattern:
1. Set size (may be constrained by current display)
2. Set position (moves to target display)
3. Re-apply size (now on target display, can reach full size)

This handles cross-display moves where the source display is smaller.

### Minimum Size Detection

After moving, the manager reads back actual size. If a window is bigger than requested (e.g., Spotify has a minimum width), it stays at its minimum and may get swapped to a larger cell in a second pass.

### AX Window Matching

Windows are matched to `AXUIElement` handles by:
1. First: exact title match
2. Fallback: position match (within 5px)
3. Last resort: first window of the app

---

## Global Hotkey

**⌃⌥⌘B** (Control + Option + Command + B) — triggers `arrangeAllWindows()` to arrange the current screen. Registered via `NSEvent.addGlobalMonitorForEvents`.

---

## State Management

`BentoLayoutState` is a singleton that stores computed layouts keyed by screen (using screen frame as the key string). This shared state lets the status bar controller compute a layout and the edit controller read it later.

---

## Known Issues / In-Progress Work

1. **Template variety** — The user wants more creative, asymmetric staggered layouts. The current templates are good but could be more adventurous with column/row offsets.

2. **Layout icon rendering** — Uses a gap of `1.0` (reduced from 1.5) for denser visual appearance in menu icons.

3. **Tile edge resize** — Works with live ghost preview (dashed outline during drag), overlap detection prevents invalid resizes. When committed, creates a modified `LayoutTemplate` with the new cell spec and fires `onTemplateChanged`.

4. **preserveOrder** — The `computeLayout()` function has a `preserveOrder: Bool` parameter. When `true`, it skips the category-based sort and respects the caller's window ordering (used after tile swaps in the editor).

---

## Build & Run

1. Open `BentoBox/BentoBox.xcodeproj` in Xcode
2. Select the BentoBox scheme
3. Build and run (⌘R)
4. The app appears as a grid icon in the menu bar
5. Grant Accessibility permission when prompted (System Settings → Privacy & Security → Accessibility)

No package manager, no CocoaPods, no SPM dependencies. Pure Xcode project.

---

## File Structure

```
bentobox/
└── BentoBox/
    ├── BentoBox.xcodeproj/
    │   └── project.pbxproj
    └── BentoBox/
        ├── Info.plist
        ├── BentoBox.entitlements
        ├── main.swift                    # App entry point
        ├── AppDelegate.swift             # App lifecycle, global hotkey
        ├── StatusBarController.swift     # Menu bar icon + right-click menu
        ├── InteractiveEditController.swift  # Editor orchestration
        ├── OverlayWindow.swift           # Overlay + GridEditorView + EditPillWindow
        ├── LayoutEngine.swift            # Templates + layout computation
        ├── WindowManager.swift           # AX window management
        ├── ScreenManager.swift           # Multi-screen support
        ├── BentoLayout.swift             # Layout data structures + global state
        ├── AppCategories.swift           # App size classification
        ├── Preferences.swift             # UserDefaults wrapper
        ├── AccessibilityHelper.swift     # AX permission handling
        └── WelcomeWindowController.swift # First-launch onboarding
```

Note: There are duplicate `.swift` files at both `BentoBox/BentoBox/` and `BentoBox/` levels. The Xcode project references the ones inside `BentoBox/BentoBox/`.

---

## User Preferences & Design Direction

- Layouts should feel **organic and asymmetric** like a Japanese bento box — not rigid uniform grids
- **No ultra-wide or ultra-short windows** — all cells should produce practical, usable window shapes
- Staggered column/row breaks are preferred (column divisions in one row shouldn't align with the next)
- The overlay should feel polished: blur background, above dock/menu bar, smooth animations
- **Window moves are deferred** — the editor is a preview; nothing moves until the user confirms
- The edit pill should stay on the screen being edited, not jump to other monitors
- Animation for tile swaps should be smooth (ease-out cubic)
- Grid should be fine-grained (12×8) for flexible layouts and granular adjustments

---

## Coordinate System Notes

macOS has two coordinate systems that BentoBox must translate between:

- **NSScreen / AppKit:** Origin at bottom-left, Y increases upward
- **CG / Accessibility API:** Origin at top-left, Y increases downward

`LayoutEngine.convertScreenFrame()` handles the conversion. The overlay's `GridGeometry` works in NS coordinates (row 0 at top has highest Y values).

---

## Git History Context

The project has been built iteratively with these major milestones:
1. Initial grid editor with draggable dividers and 5×6 grid
2. Code review bug fixes (tile swap, cursor, proportions sync)
3. Overlay UX improvements: 12×8 grid, deferred editing, tile resize
4. Multi-screen fix, deferred moves, click behavior, tile resize, animation
5. Tile swap preview animation and edit pill UI improvements
