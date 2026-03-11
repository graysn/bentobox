import Cocoa
import ApplicationServices

struct AccessibilityHelper {

    /// Check if accessibility permissions are currently granted.
    static func isAccessibilityEnabled() -> Bool {
        return AXIsProcessTrusted()
    }

    /// Check accessibility and request permission if not granted.
    /// Returns true if already trusted.
    @discardableResult
    static func checkAndRequestPermission() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Show an alert explaining that accessibility permissions are required.
    static func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "BentoBox Needs Accessibility Access"
        alert.informativeText = "BentoBox needs Accessibility permissions to move and resize windows.\n\nPlease go to System Settings > Privacy & Security > Accessibility and enable BentoBox."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Later")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            openAccessibilitySettings()
        }
    }

    /// Open the Accessibility pane in System Settings.
    private static func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
