import Cocoa

class ScreenManager {

    /// Get all connected screens.
    func getAllScreens() -> [NSScreen] {
        return NSScreen.screens
    }

    /// Get the screen that currently contains the mouse cursor.
    func currentScreen() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first { screen in
            NSMouseInRect(mouseLocation, screen.frame, false)
        }
    }

    /// Filter windows to those whose center point falls on the given screen.
    func windowsOnScreen(_ windows: [ManagedWindow], screen: NSScreen) -> [ManagedWindow] {
        let screenFrame = screen.frame

        return windows.filter { window in
            let centerX = window.frame.midX
            let centerY = window.frame.midY
            return screenFrame.contains(CGPoint(x: centerX, y: centerY))
        }
    }

    /// Find which screen a point belongs to.
    func screenContaining(point: CGPoint) -> NSScreen? {
        return NSScreen.screens.first { screen in
            screen.frame.contains(point)
        }
    }
}
