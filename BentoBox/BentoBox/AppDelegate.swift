import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusBarController: StatusBarController?
    private var interactiveEditController: InteractiveEditController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Ensure we run as a menu-bar-only app (no Dock icon)
        NSApp.setActivationPolicy(.accessory)

        // Set up the menu bar status item FIRST so it's visible immediately
        statusBarController = StatusBarController()

        // Set up interactive edit mode (⌃⌥ to activate)
        interactiveEditController = InteractiveEditController()

        // Register global keyboard shortcut ⌃⌥⌘B
        registerGlobalHotkey()

        // Check accessibility permissions after UI is set up.
        // This avoids blocking status bar creation with a modal alert.
        DispatchQueue.main.async {
            if !AccessibilityHelper.checkAndRequestPermission() {
                // Briefly activate so the alert is visible above other windows
                NSApp.activate(ignoringOtherApps: true)
                AccessibilityHelper.showPermissionAlert()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        interactiveEditController?.teardown()
    }

    private func registerGlobalHotkey() {
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            // ⌃⌥⌘B = Control + Option + Command + B
            let requiredFlags: NSEvent.ModifierFlags = [.control, .option, .command]
            let currentFlags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

            if currentFlags == requiredFlags && event.charactersIgnoringModifiers == "b" {
                self.statusBarController?.arrangeAllWindows()
            }
        }
    }
}
