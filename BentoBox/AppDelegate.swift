import Cocoa

// No @main — we use an explicit main.swift entry point instead,
// which is more reliable for nib-less AppKit apps.
class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusBarController: StatusBarController?
    private var interactiveEditController: InteractiveEditController?
    private var welcomeWindowController: WelcomeWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create the interactive edit controller first
        interactiveEditController = InteractiveEditController()

        // Set up the menu bar status item immediately
        statusBarController = StatusBarController()
        statusBarController?.editController = interactiveEditController

        // Register global keyboard shortcut ⌃⌥⌘B
        registerGlobalHotkey()

        // Show welcome screen on first launch or if accessibility isn't granted
        if !Preferences.shared.hasCompletedOnboarding || !AccessibilityHelper.isAccessibilityEnabled() {
            showWelcomeWindow()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        interactiveEditController?.teardown()
    }

    private func showWelcomeWindow() {
        // Temporarily become a regular app so the window appears in front
        NSApp.setActivationPolicy(.regular)

        welcomeWindowController = WelcomeWindowController {
            // Onboarding complete — switch back to accessory (menu-bar-only)
            Preferences.shared.hasCompletedOnboarding = true
            self.welcomeWindowController = nil
            NSApp.setActivationPolicy(.accessory)
        }
        welcomeWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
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
