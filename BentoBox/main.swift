import Cocoa

// Explicit entry point for a nib-less AppKit app.
// This is more reliable than @main when there is no Main.storyboard or MainMenu.nib.
let app = NSApplication.shared
app.setActivationPolicy(.accessory) // Menu-bar-only app, no Dock icon

let delegate = AppDelegate()
app.delegate = delegate

app.run()
