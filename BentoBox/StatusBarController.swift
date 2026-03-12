import Cocoa

class StatusBarController: NSObject {

    private let statusItem: NSStatusItem
    private let windowManager = WindowManager()
    private let screenManager = ScreenManager()
    private let layoutEngine = LayoutEngine()

    /// Set by AppDelegate after creation.
    var editController: InteractiveEditController?

    private let menu = NSMenu()

    override init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "square.grid.2x2",
                accessibilityDescription: "BentoBox"
            )
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            // Respond to both left and right clicks
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        menu.delegate = self
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            // Right-click: show settings menu
            statusItem.menu = menu
            sender.performClick(nil)
            // Clear menu assignment so left-click works next time
            DispatchQueue.main.async { self.statusItem.menu = nil }
        } else {
            // Left-click: compute layout (without moving windows) and open editor
            computeLayoutWithoutMoving()
            DispatchQueue.main.async {
                self.editController?.activateEditMode()
            }
        }
    }

    // MARK: - Menu Construction

    private func buildMenu(_ menu: NSMenu) {
        menu.removeAllItems()

        let windows = windowManager.getVisibleWindows()
        let currentScreen = screenManager.currentScreen() ?? NSScreen.main
        let windowsOnScreen: [ManagedWindow]
        if let screen = currentScreen {
            windowsOnScreen = screenManager.windowsOnScreen(windows, screen: screen)
        } else {
            windowsOnScreen = windows
        }
        let count = windowsOnScreen.count

        // ── Arrange buttons ──────────────────────────────────

        let arrangeCurrentItem = NSMenuItem(
            title: "Arrange This Display",
            action: #selector(arrangeCurrentScreen),
            keyEquivalent: "b"
        )
        arrangeCurrentItem.keyEquivalentModifierMask = [.control, .option, .command]
        arrangeCurrentItem.target = self
        menu.addItem(arrangeCurrentItem)

        if NSScreen.screens.count > 1 {
            let arrangeAllItem = NSMenuItem(
                title: "Arrange All Displays",
                action: #selector(arrangeAllScreens),
                keyEquivalent: "b"
            )
            arrangeAllItem.keyEquivalentModifierMask = [.control, .option, .command, .shift]
            arrangeAllItem.target = self
            menu.addItem(arrangeAllItem)
        }

        menu.addItem(NSMenuItem.separator())

        // ── Layout picker with visual icons ──────────────────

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
                    title: template.name,
                    action: #selector(selectLayout(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                item.representedObject = LayoutChoice(template: template, windowCount: count)

                let isSelected = (template.name == selectedName)
                    || (selectedName == nil && template.name == defaultName)
                item.state = isSelected ? .on : .off

                // Visual icon
                let icon = LayoutIconRenderer.icon(for: template, size: NSSize(width: 40, height: 26))
                item.image = icon

                menu.addItem(item)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // ── Inline gap size stepper ──────────────────────────

        let gapView = GapStepperView(frame: NSRect(x: 0, y: 0, width: 220, height: 30))
        gapView.gapSize = Preferences.shared.gapSize
        gapView.onChanged = { [weak self] newSize in
            Preferences.shared.gapSize = newSize
            self?.arrangeWindows(allScreens: false)
        }
        let gapItem = NSMenuItem()
        gapItem.view = gapView
        menu.addItem(gapItem)

        menu.addItem(NSMenuItem.separator())

        // ── Edit mode ────────────────────────────────────────

        if !BentoLayoutState.shared.getAllLayouts().isEmpty {
            let editItem = NSMenuItem(
                title: editController?.isEditModeActive == true ? "Exit Edit Mode" : "Edit Layout...",
                action: #selector(toggleEditMode),
                keyEquivalent: "e"
            )
            editItem.keyEquivalentModifierMask = [.control, .option, .command]
            editItem.target = self
            menu.addItem(editItem)

            menu.addItem(NSMenuItem.separator())
        }

        // ── Quit ─────────────────────────────────────────────

        let quitItem = NSMenuItem(title: "Quit BentoBox", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Actions

    /// Compute the layout for the current screen's windows and store it in BentoLayoutState,
    /// but do NOT actually move any windows. This is used when opening the editor.
    private func computeLayoutWithoutMoving() {
        guard AccessibilityHelper.isAccessibilityEnabled() else {
            AccessibilityHelper.showPermissionAlert()
            return
        }

        let windows = windowManager.getVisibleWindows()
        let gap = CGFloat(Preferences.shared.gapSize)

        guard let screen = screenManager.currentScreen() ?? NSScreen.main else { return }
        let windowsOnScreen = screenManager.windowsOnScreen(windows, screen: screen)
        guard !windowsOnScreen.isEmpty else { return }

        let tmpl: LayoutTemplate
        if let savedName = Preferences.shared.selectedLayoutName(forWindowCount: windowsOnScreen.count),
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

        BentoLayoutState.shared.setLayout(layout, forScreen: screen)
    }

    @objc func arrangeCurrentScreen() {
        arrangeWindows(allScreens: false)
    }

    @objc func arrangeAllScreens() {
        arrangeWindows(allScreens: true)
    }

    func arrangeAllWindows(template: LayoutTemplate? = nil) {
        arrangeWindows(allScreens: false, template: template)
    }

    func arrangeWindows(allScreens: Bool, template: LayoutTemplate? = nil) {
        guard AccessibilityHelper.isAccessibilityEnabled() else {
            AccessibilityHelper.showPermissionAlert()
            return
        }

        let windows = windowManager.getVisibleWindows()
        let gap = CGFloat(Preferences.shared.gapSize)

        let screens: [NSScreen]
        if allScreens {
            screens = screenManager.getAllScreens()
        } else if let current = screenManager.currentScreen() ?? NSScreen.main {
            screens = [current]
        } else {
            return
        }

        for screen in screens {
            let windowsOnScreen = screenManager.windowsOnScreen(windows, screen: screen)
            guard !windowsOnScreen.isEmpty else { continue }

            let tmpl: LayoutTemplate
            if let t = template, t.windowCount == windowsOnScreen.count {
                tmpl = t
            } else if let savedName = Preferences.shared.selectedLayoutName(forWindowCount: windowsOnScreen.count),
                      let saved = LayoutTemplates.templates(for: windowsOnScreen.count).first(where: { $0.name == savedName }) {
                tmpl = saved
            } else {
                tmpl = LayoutTemplates.defaultTemplate(for: windowsOnScreen.count)
            }

            var layout = layoutEngine.computeLayout(
                windows: windowsOnScreen,
                screenFrame: screen.visibleFrame,
                gapSize: gap,
                template: tmpl
            )

            // First pass: move all windows and read back actual sizes
            var actualFrames: [Int: CGRect] = [:]
            for (i, assignment) in layout.assignments.enumerated() {
                let actual = windowManager.moveAndResizeReturningActual(window: assignment.window, to: assignment.frame)
                actualFrames[i] = actual
            }

            // Second pass: check for overflow — if a window is bigger than its cell,
            // try to swap it with a window in a larger cell that can shrink
            for i in 0..<layout.assignments.count {
                guard let actual = actualFrames[i] else { continue }
                let requested = layout.assignments[i].frame
                let overflowW = actual.width - requested.width
                let overflowH = actual.height - requested.height

                if overflowW > 5 || overflowH > 5 {
                    // This window didn't fit. Find a bigger cell with a window that might fit here.
                    for j in 0..<layout.assignments.count where j != i {
                        let otherFrame = layout.assignments[j].frame
                        // The other cell must be big enough for our constrained window
                        if otherFrame.width >= actual.width - 5 && otherFrame.height >= actual.height - 5 {
                            // Swap windows between cells
                            let winI = layout.assignments[i].window
                            let winJ = layout.assignments[j].window
                            windowManager.moveAndResize(window: winI, to: otherFrame)
                            windowManager.moveAndResize(window: winJ, to: requested)

                            layout.assignments[i] = WindowAssignment(
                                window: winJ, frame: requested,
                                row: layout.assignments[i].row, col: layout.assignments[i].col
                            )
                            layout.assignments[j] = WindowAssignment(
                                window: winI, frame: otherFrame,
                                row: layout.assignments[j].row, col: layout.assignments[j].col
                            )
                            break
                        }
                    }
                }
            }

            BentoLayoutState.shared.setLayout(layout, forScreen: screen)
        }
    }

    @objc private func selectLayout(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? LayoutChoice else { return }
        Preferences.shared.setSelectedLayout(choice.template.name, forWindowCount: choice.windowCount)
        arrangeWindows(allScreens: false, template: choice.template)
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

// MARK: - LayoutChoice

private class LayoutChoice: NSObject {
    let template: LayoutTemplate
    let windowCount: Int
    init(template: LayoutTemplate, windowCount: Int) {
        self.template = template
        self.windowCount = windowCount
    }
}

// MARK: - Inline Gap Stepper View (like Chrome zoom control)

class GapStepperView: NSView {

    var gapSize: Int = 16 { didSet { updateLabel() } }
    var onChanged: ((Int) -> Void)?

    private let label = NSTextField(labelWithString: "")
    private let steps = [0, 4, 8, 12, 16, 20, 24, 32]

    override init(frame: NSRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        let title = NSTextField(labelWithString: "Gap")
        title.font = .systemFont(ofSize: 13)
        title.textColor = .labelColor
        title.translatesAutoresizingMaskIntoConstraints = false
        addSubview(title)

        let minus = NSButton(title: "\u{2212}", target: self, action: #selector(decrease))
        minus.bezelStyle = .rounded
        minus.font = .systemFont(ofSize: 14, weight: .medium)
        minus.translatesAutoresizingMaskIntoConstraints = false
        minus.widthAnchor.constraint(equalToConstant: 28).isActive = true
        addSubview(minus)

        label.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        label.alignment = .center
        label.textColor = .secondaryLabelColor
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        let plus = NSButton(title: "+", target: self, action: #selector(increase))
        plus.bezelStyle = .rounded
        plus.font = .systemFont(ofSize: 14, weight: .medium)
        plus.translatesAutoresizingMaskIntoConstraints = false
        plus.widthAnchor.constraint(equalToConstant: 28).isActive = true
        addSubview(plus)

        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            title.centerYAnchor.constraint(equalTo: centerYAnchor),

            minus.leadingAnchor.constraint(equalTo: title.trailingAnchor, constant: 12),
            minus.centerYAnchor.constraint(equalTo: centerYAnchor),

            label.leadingAnchor.constraint(equalTo: minus.trailingAnchor, constant: 4),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.widthAnchor.constraint(equalToConstant: 40),

            plus.leadingAnchor.constraint(equalTo: label.trailingAnchor, constant: 4),
            plus.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])

        updateLabel()
    }

    private func updateLabel() {
        label.stringValue = "\(gapSize)px"
    }

    @objc private func decrease() {
        guard let idx = steps.lastIndex(where: { $0 < gapSize }) else { return }
        gapSize = steps[idx]
        onChanged?(gapSize)
    }

    @objc private func increase() {
        guard let idx = steps.firstIndex(where: { $0 > gapSize }) else { return }
        gapSize = steps[idx]
        onChanged?(gapSize)
    }
}
