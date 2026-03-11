# BentoBox

A lightweight macOS menu bar app that automatically tiles and arranges your windows with even spacing — like a bento box.

## Features

- **One-click window arrangement** — tiles all visible windows into a neat grid with even gaps
- **Smart sizing** — browsers, editors, and document apps get larger cells; chat and utility apps get smaller ones
- **Multi-monitor support** — arranges windows per-display independently
- **Interactive editing** — hold `⌃⌥` (Control+Option) to:
  - **Drag divider handles** between windows to resize the grid proportions
  - **Drag windows** from one cell to another to swap their positions
- **Configurable gap size** — Small (8px), Medium (16px), or Large (24px)
- **Keyboard shortcut** — `⌃⌥⌘B` to arrange all windows instantly

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode 15+ (to build)
- Accessibility permissions (prompted on first launch)

## Build & Run

```bash
# Open in Xcode
open BentoBox/BentoBox.xcodeproj

# Or build from command line
cd BentoBox
xcodebuild -scheme BentoBox -configuration Debug build
```

On first launch, macOS will ask you to grant Accessibility permissions:
**System Settings → Privacy & Security → Accessibility → Enable BentoBox**

## Usage

1. Click the grid icon (⊞) in the menu bar
2. Select **"Arrange All Windows"** (or press `⌃⌥⌘B`)
3. All visible windows tile into an even grid with gaps

### Interactive Edit Mode

Hold **⌃⌥** (Control+Option) to enter edit mode:
- **Resize handles** appear between windows — drag them to adjust proportions
- **Drag a window** to another cell to swap their positions
- Release **⌃⌥** to exit edit mode

### Gap Size

Menu bar → **Gap Size** → choose Small, Medium, or Large.

## Architecture

| File | Purpose |
|------|---------|
| `AppDelegate.swift` | App lifecycle, global hotkey |
| `StatusBarController.swift` | Menu bar icon and dropdown |
| `WindowManager.swift` | Enumerate, move, resize windows via AX APIs |
| `LayoutEngine.swift` | Grid layout algorithm with smart sizing |
| `ScreenManager.swift` | Multi-monitor detection |
| `AccessibilityHelper.swift` | Permission check and prompt |
| `InteractiveEditController.swift` | ⌃⌥ edit mode controller |
| `OverlayWindow.swift` | Transparent overlay for resize handles |
| `BentoLayout.swift` | Layout state (cell frames, split ratios) |
| `AppCategories.swift` | App classification by bundle ID |
| `Preferences.swift` | UserDefaults settings |
