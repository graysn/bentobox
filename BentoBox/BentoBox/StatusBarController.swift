import Cocoa

class StatusBarController {

    private let statusItem: NSStatusItem
    private let windowManager = WindowManager()
    private let screenManager = ScreenManager()
    private let layoutEngine = LayoutEngine()

    init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "BentoBox")
        }

        setupMenu()
    }

    private func setupMenu() {
        let menu = NSMenu()

        // Main actions
        let arrangeAllItem = NSMenuItem(title: "Arrange All Windows", action: #selector(arrangeAllWindowsAction), keyEquivalent: "b")
        arrangeAllItem.keyEquivalentModifierMask = [.control, .option, .command]
        arrangeAllItem.target = self
        menu.addItem(arrangeAllItem)

        let arrangeCurrentItem = NSMenuItem(title: "Arrange on Current Display", action: #selector(arrangeCurrentDisplayAction), keyEquivalent: "")
        arrangeCurrentItem.target = self
        menu.addItem(arrangeCurrentItem)

        menu.addItem(NSMenuItem.separator())

        // Gap size submenu
        let gapSubmenu = NSMenu()
        let gapSizes: [(String, Int)] = [("Small (8px)", 8), ("Medium (16px)", 16), ("Large (24px)", 24)]
        for (title, size) in gapSizes {
            let item = NSMenuItem(title: title, action: #selector(setGapSize(_:)), keyEquivalent: "")
            item.target = self
            item.tag = size
            item.state = Preferences.shared.gapSize == size ? .on : .off
            gapSubmenu.addItem(item)
        }

        let gapMenuItem = NSMenuItem(title: "Gap Size", action: nil, keyEquivalent: "")
        gapMenuItem.submenu = gapSubmenu
        menu.addItem(gapMenuItem)

        menu.addItem(NSMenuItem.separator())

        // Edit mode hint
        let editHint = NSMenuItem(title: "Hold ⌃⌥ to Edit Layout", action: nil, keyEquivalent: "")
        editHint.isEnabled = false
        menu.addItem(editHint)

        menu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(title: "Quit BentoBox", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    // MARK: - Actions

    @objc func arrangeAllWindowsAction() {
        arrangeAllWindows()
    }

    func arrangeAllWindows() {
        guard AccessibilityHelper.isAccessibilityEnabled() else {
            AccessibilityHelper.showPermissionAlert()
            return
        }

        let windows = windowManager.getVisibleWindows()
        let screens = screenManager.getAllScreens()
        let gap = Preferences.shared.gapSize

        for screen in screens {
            let windowsOnScreen = screenManager.windowsOnScreen(windows, screen: screen)
            guard !windowsOnScreen.isEmpty else { continue }

            let layout = layoutEngine.computeLayout(
                windows: windowsOnScreen,
                screenFrame: screen.visibleFrame,
                gapSize: CGFloat(gap)
            )

            for assignment in layout.assignments {
                windowManager.moveAndResize(
                    window: assignment.window,
                    to: assignment.frame
                )
            }

            BentoLayoutState.shared.setLayout(layout, forScreen: screen)
        }
    }

    @objc private func arrangeCurrentDisplayAction() {
        guard AccessibilityHelper.isAccessibilityEnabled() else {
            AccessibilityHelper.showPermissionAlert()
            return
        }

        let windows = windowManager.getVisibleWindows()
        guard let currentScreen = screenManager.currentScreen() else { return }
        let gap = Preferences.shared.gapSize

        let windowsOnScreen = screenManager.windowsOnScreen(windows, screen: currentScreen)
        guard !windowsOnScreen.isEmpty else { return }

        let layout = layoutEngine.computeLayout(
            windows: windowsOnScreen,
            screenFrame: currentScreen.visibleFrame,
            gapSize: CGFloat(gap)
        )

        for assignment in layout.assignments {
            windowManager.moveAndResize(
                window: assignment.window,
                to: assignment.frame
            )
        }

        BentoLayoutState.shared.setLayout(layout, forScreen: currentScreen)
    }

    @objc private func setGapSize(_ sender: NSMenuItem) {
        Preferences.shared.gapSize = sender.tag

        // Update checkmarks
        if let gapMenu = sender.menu {
            for item in gapMenu.items {
                item.state = item.tag == sender.tag ? .on : .off
            }
        }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
