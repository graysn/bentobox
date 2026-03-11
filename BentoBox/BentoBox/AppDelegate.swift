import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusBarController: StatusBarController?
    private var interactiveEditController: InteractiveEditController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Check accessibility permissions on launch
        if !AccessibilityHelper.checkAndRequestPermission() {
            // Show alert but continue — user can grant later
            AccessibilityHelper.showPermissionAlert()
        }

        // Set up the menu bar
        statusBarController = StatusBarController()

        // Set up interactive edit mode (⌃⌥ to activate)
        interactiveEditController = InteractiveEditController()

        // Register global keyboard shortcut ⌃⌥⌘B
        registerGlobalHotkey()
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
