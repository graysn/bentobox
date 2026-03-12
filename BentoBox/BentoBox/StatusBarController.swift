import Cocoa

class StatusBarController: NSObject {

    private let statusItem: NSStatusItem
    private let windowManager = WindowManager()
    private let screenManager = ScreenManager()
    private let layoutEngine = LayoutEngine()

    /// Set by AppDelegate after creation.
    var editController: InteractiveEditController?

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        super.init()

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "square.grid.2x2",
                accessibilityDescription: "BentoBox"
            )
        }

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    // MARK: - Menu Construction (rebuilt each time menu opens)

    private func buildMenu(_ menu: NSMenu) {
        menu.removeAllItems()

        // Detect windows on the current screen
        let windows = windowManager.getVisibleWindows()
        let currentScreen = screenManager.currentScreen() ?? NSScreen.main
        let windowsOnScreen: [ManagedWindow]
        if let screen = currentScreen {
            windowsOnScreen = screenManager.windowsOnScreen(windows, screen: screen)
        } else {
            windowsOnScreen = windows
        }
        let count = windowsOnScreen.count

        // --- Arrange action ---
        let arrangeItem = NSMenuItem(
            title: "Arrange All Windows",
            action: #selector(arrangeAllWindowsAction),
            keyEquivalent: "b"
        )
        arrangeItem.keyEquivalentModifierMask = [.control, .option, .command]
        arrangeItem.target = self
        menu.addItem(arrangeItem)

        menu.addItem(NSMenuItem.separator())

        // --- Layout picker ---
        let countLabel = NSMenuItem(
            title: count == 0
                ? "No windows to arrange"
                : "\(count) window\(count == 1 ? "" : "s") on this display",
            action: nil, keyEquivalent: ""
        )
        countLabel.isEnabled = false
        menu.addItem(countLabel)

        if count > 0 {
            let templates = LayoutTemplates.templates(for: count)
            let selectedName = Preferences.shared.selectedLayoutName(forWindowCount: count)
            let defaultName = LayoutTemplates.defaultTemplate(for: count).name

            for template in templates {
                let item = NSMenuItem(
                    title: "\(template.name)",
                    action: #selector(selectLayout(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                item.representedObject = LayoutChoice(template: template, windowCount: count)

                let isSelected = (template.name == selectedName) || (selectedName == nil && template.name == defaultName)
                item.state = isSelected ? .on : .off

                // Build attributed title with monospaced icon preview
                let attrTitle = NSMutableAttributedString()
                let iconPart = NSAttributedString(
                    string: "\(template.icon)  ",
                    attributes: [.font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)]
                )
                let namePart = NSAttributedString(
                    string: template.name,
                    attributes: [.font: NSFont.menuFont(ofSize: 13)]
                )
                attrTitle.append(iconPart)
                attrTitle.append(namePart)
                item.attributedTitle = attrTitle

                menu.addItem(item)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // --- Gap size submenu ---
        let gapSubmenu = NSMenu()
        let gapSizes: [(String, Int)] = [
            ("None (0px)", 0),
            ("Small (8px)", 8),
            ("Medium (16px)", 16),
            ("Large (24px)", 24),
            ("Extra Large (32px)", 32),
        ]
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

        // --- Edit layout (drag dividers) ---
        if !BentoLayoutState.shared.getAllLayouts().isEmpty {
            let editItem = NSMenuItem(
                title: editController?.isEditModeActive == true ? "Exit Edit Mode" : "Edit Layout (Drag Dividers)",
                action: #selector(toggleEditMode),
                keyEquivalent: "e"
            )
            editItem.keyEquivalentModifierMask = [.control, .option, .command]
            editItem.target = self
            menu.addItem(editItem)
        }

        menu.addItem(NSMenuItem.separator())

        // --- Quit ---
        let quitItem = NSMenuItem(title: "Quit BentoBox", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Actions

    @objc func arrangeAllWindowsAction() {
        arrangeAllWindows()
    }

    func arrangeAllWindows(template: LayoutTemplate? = nil) {
        guard AccessibilityHelper.isAccessibilityEnabled() else {
            AccessibilityHelper.showPermissionAlert()
            return
        }

        let windows = windowManager.getVisibleWindows()
        let screens = screenManager.getAllScreens()
        let gap = CGFloat(Preferences.shared.gapSize)

        for screen in screens {
            let windowsOnScreen = screenManager.windowsOnScreen(windows, screen: screen)
            guard !windowsOnScreen.isEmpty else { continue }

            // Use provided template, or the user's saved preference, or the default
            let tmpl: LayoutTemplate
            if let t = template, t.windowCount == windowsOnScreen.count {
                tmpl = t
            } else if let savedName = Preferences.shared.selectedLayoutName(forWindowCount: windowsOnScreen.count),
                      let saved = LayoutTemplates.templates(for: windowsOnScreen.count).first(where: { $0.name == savedName }) {
                tmpl = saved
            } else {
                tmpl = LayoutTemplates.defaultTemplate(for: windowsOnScreen.count)
            }

            let layout = layoutEngine.computeLayout(
                windows: windowsOnScreen,
                screenFrame: screen.visibleFrame,
                gapSize: gap,
                template: tmpl
            )

            for assignment in layout.assignments {
                windowManager.moveAndResize(window: assignment.window, to: assignment.frame)
            }

            BentoLayoutState.shared.setLayout(layout, forScreen: screen)
        }
    }

    @objc private func selectLayout(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? LayoutChoice else { return }

        Preferences.shared.setSelectedLayout(choice.template.name, forWindowCount: choice.windowCount)
        arrangeAllWindows(template: choice.template)
    }

    @objc private func setGapSize(_ sender: NSMenuItem) {
        Preferences.shared.gapSize = sender.tag

        // Update checkmarks
        if let gapMenu = sender.menu {
            for item in gapMenu.items {
                item.state = item.tag == sender.tag ? .on : .off
            }
        }

        // Re-tile immediately with new gap size
        arrangeAllWindows()
    }

    @objc private func toggleEditMode() {
        editController?.toggleEditMode()
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - NSMenuDelegate

extension StatusBarController: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        buildMenu(menu)
    }
}

// MARK: - Helper

private struct LayoutChoice {
    let template: LayoutTemplate
    let windowCount: Int
}
