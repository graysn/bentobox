import Cocoa
import UniformTypeIdentifiers

/// Manages the interactive grid editor for edit mode.
///
/// When activated:
/// - Shows a dark overlay with a scaled-down grid preview in the center
/// - Shows a floating pill bar with layout icons, gap +/-, Reset, Cancel/Done
/// - User can drag dividers between grid cells to adjust proportions
/// - User can drag tiles to swap window positions
/// - Pressing Escape or Cancel reverts changes
class InteractiveEditController {

    private var overlayWindows: [OverlayWindow] = []
    private var pillWindow: EditPillWindow?
    private(set) var isEditModeActive = false

    private var keyMonitor: Any?

    private let windowManager = WindowManager()
    private let layoutEngine = LayoutEngine()
    private let screenManager = ScreenManager()

    // Grid editor state
    private var colProportions: [CGFloat] = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
    private var rowProportions: [CGFloat] = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)
    private var currentTemplate: LayoutTemplate?
    private var currentWindows: [ManagedWindow] = []
    private var editScreen: NSScreen?  // The screen being edited

    // Snapshot for revert on cancel
    private var snapshotPositions: [(window: ManagedWindow, frame: CGRect)] = []

    // Pending layout — computed during edit, applied only on Done
    private var pendingLayout: BentoLayout?

    func teardown() {
        deactivateEditMode()
    }

    // MARK: - Toggle

    func toggleEditMode() {
        if isEditModeActive {
            deactivateEditMode()
        } else {
            activateEditMode()
        }
    }

    // MARK: - Activate

    func activateEditMode() {
        guard !isEditModeActive else { return }

        // Determine which screen to edit (the one with the mouse cursor)
        editScreen = screenManager.currentScreen() ?? NSScreen.main
        guard let screen = editScreen else { return }

        // Get the layout for this specific screen (may have been computed by left-click)
        guard let layout = BentoLayoutState.shared.getLayout(forScreen: screen),
              !layout.assignments.isEmpty else { return }

        isEditModeActive = true

        // Get only the windows on this screen
        currentWindows = layout.assignments.map { $0.window }

        // Snapshot positions for revert (original positions before any editing)
        snapshotPositions = layout.assignments.map { (window: $0.window, frame: $0.frame) }

        // Determine current template
        let count = currentWindows.count
        if let savedName = Preferences.shared.selectedLayoutName(forWindowCount: count),
           let saved = LayoutTemplates.templates(for: count).first(where: { $0.name == savedName }) {
            currentTemplate = saved
        } else {
            currentTemplate = LayoutTemplates.defaultTemplate(for: count)
        }

        // Reset proportions to equal
        colProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
        rowProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)

        // Sort windows same way as layout engine (large apps first)
        currentWindows.sort { $0.appCategory.rawValue > $1.appCategory.rawValue }
        let windowNames = currentWindows.map { $0.ownerName }

        // Compute initial pending layout (no window moves yet)
        recomputePendingLayout()

        // Create overlay only for the edit screen
        let overlay = OverlayWindow(screen: screen)
        overlay.showEditor(
            template: currentTemplate!,
            windowNames: windowNames,
            gapSize: CGFloat(Preferences.shared.gapSize),
            colProportions: colProportions,
            rowProportions: rowProportions
        )

        // Set up callbacks
        overlay.gridEditorView.onProportionsChanged = { [weak self] cols, rows in
            self?.handleProportionsChanged(cols: cols, rows: rows)
        }
        overlay.gridEditorView.onTileSwapped = { [weak self] source, target in
            self?.handleTileSwapped(source: source, target: target)
        }
        overlay.gridEditorView.onTemplateChanged = { [weak self] newTemplate in
            self?.handleTemplateChanged(newTemplate)
        }

        overlayWindows.append(overlay)

        // Create floating pill on the edit screen
        let pill = EditPillWindow()
        pill.targetScreen = screen
        let savedName = Preferences.shared.selectedLayoutName(forWindowCount: count)
        pill.configure(
            windowCount: count,
            currentGap: Preferences.shared.gapSize,
            currentLayoutName: savedName ?? currentTemplate?.name
        )

        pill.onLayoutSelected = { [weak self] template in
            self?.selectTemplate(template)
        }
        pill.onGapChanged = { [weak self] newGap in
            Preferences.shared.gapSize = newGap
            self?.recomputePendingLayout()
            self?.refreshPill()
            self?.refreshOverlays()
        }
        pill.onReset = { [weak self] in
            self?.resetProportions()
        }
        pill.onMinimizeAll = { [weak self] in
            self?.minimizeAllAndExit()
        }
        pill.onAddApp = { [weak self] in
            self?.addApp()
        }
        pill.onCancel = { [weak self] in
            self?.revertAndExit()
        }
        pill.onSave = { [weak self] in
            self?.applyAndExit()
        }

        pill.orderFrontRegardless()
        self.pillWindow = pill

        // Key monitor for Escape
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // Escape
                self?.revertAndExit()
                return nil
            }
            return event
        }
    }

    // MARK: - Deactivate

    func deactivateEditMode() {
        guard isEditModeActive else { return }
        isEditModeActive = false

        for overlay in overlayWindows {
            overlay.hideEditor()
        }
        overlayWindows.removeAll()

        pillWindow?.orderOut(nil)
        pillWindow = nil

        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }

        snapshotPositions.removeAll()
        currentWindows.removeAll()
        currentTemplate = nil
        pendingLayout = nil
        editScreen = nil
    }

    // MARK: - Actions

    private func selectTemplate(_ template: LayoutTemplate) {
        currentTemplate = template
        Preferences.shared.setSelectedLayout(template.name, forWindowCount: template.windowCount)

        // Reset proportions when switching templates
        colProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
        rowProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)

        recomputePendingLayout()
        refreshPill()
        refreshOverlays()
    }

    private func resetProportions() {
        colProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
        rowProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)

        recomputePendingLayout()
        refreshOverlays()
    }

    private func handleProportionsChanged(cols: [CGFloat], rows: [CGFloat]) {
        colProportions = cols
        rowProportions = rows
        recomputePendingLayout()
        refreshOverlays()
    }

    private func handleTemplateChanged(_ newTemplate: LayoutTemplate) {
        currentTemplate = newTemplate
        recomputePendingLayout()
        refreshOverlays()
    }

    private func handleTileSwapped(source: Int, target: Int) {
        guard source < currentWindows.count, target < currentWindows.count else { return }

        // Swap windows in our list
        currentWindows.swapAt(source, target)

        // Recompute pending layout with swapped order
        recomputePendingLayout()

        // Snap tiles to final state (no animation — the preview already showed the swap)
        refreshOverlaysSnap()
    }

    /// Recompute the pending layout without moving any real windows.
    private func recomputePendingLayout() {
        guard let template = currentTemplate, let screen = editScreen else { return }

        pendingLayout = layoutEngine.computeLayout(
            windows: currentWindows,
            screenFrame: screen.visibleFrame,
            gapSize: CGFloat(Preferences.shared.gapSize),
            template: template,
            colProportions: colProportions,
            rowProportions: rowProportions,
            preserveOrder: true
        )
    }

    private func applyAndExit() {
        // Now actually move windows to the pending layout positions
        if let layout = pendingLayout, let screen = editScreen {
            for assignment in layout.assignments {
                windowManager.moveAndResize(window: assignment.window, to: assignment.frame)
            }
            BentoLayoutState.shared.setLayout(layout, forScreen: screen)
        }
        deactivateEditMode()
    }

    private func minimizeAllAndExit() {
        for window in currentWindows {
            windowManager.minimize(window: window)
        }
        deactivateEditMode()
    }

    private func addApp() {
        let screen = editScreen
        deactivateEditMode()

        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.message = "Choose an app to open on this screen"
        panel.prompt = "Open"

        panel.begin { [weak self] response in
            guard response == .OK, let appURL = panel.url else { return }

            let config = NSWorkspace.OpenConfiguration()
            config.activates = true

            NSWorkspace.shared.openApplication(at: appURL, configuration: config) { _, _ in
                // Wait briefly for the app to create a window, then re-enter edit mode
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    guard let self = self else { return }
                    self.editScreen = screen
                    // Re-compute layout for this screen with the new window included
                    let windows = self.windowManager.getVisibleWindows()
                    if let screen = screen {
                        let windowsOnScreen = self.screenManager.windowsOnScreen(windows, screen: screen)
                        guard !windowsOnScreen.isEmpty else { return }

                        let count = windowsOnScreen.count
                        let tmpl: LayoutTemplate
                        if let savedName = Preferences.shared.selectedLayoutName(forWindowCount: count),
                           let saved = LayoutTemplates.templates(for: count).first(where: { $0.name == savedName }) {
                            tmpl = saved
                        } else {
                            tmpl = LayoutTemplates.defaultTemplate(for: count)
                        }

                        let layout = self.layoutEngine.computeLayout(
                            windows: windowsOnScreen,
                            screenFrame: screen.visibleFrame,
                            gapSize: CGFloat(Preferences.shared.gapSize),
                            template: tmpl
                        )
                        BentoLayoutState.shared.setLayout(layout, forScreen: screen)
                    }
                    self.activateEditMode()
                }
            }
        }
    }

    private func revertAndExit() {
        // Since window moves are deferred, no need to revert — just close the editor
        deactivateEditMode()
    }

    private func refreshPill() {
        guard let template = currentTemplate else { return }
        pillWindow?.configure(
            windowCount: template.windowCount,
            currentGap: Preferences.shared.gapSize,
            currentLayoutName: template.name
        )
    }

    private func refreshOverlays() {
        guard let template = currentTemplate else { return }
        let windowNames = currentWindows.map { $0.ownerName }

        for overlay in overlayWindows {
            overlay.gridEditorView.windowNames = windowNames
            overlay.gridEditorView.gapSize = CGFloat(Preferences.shared.gapSize)
            overlay.updateEditor(
                template: template,
                colProportions: colProportions,
                rowProportions: rowProportions
            )
        }
    }

    /// Refresh overlays without animation — snaps tiles to final state immediately.
    private func refreshOverlaysSnap() {
        guard let template = currentTemplate else { return }
        let windowNames = currentWindows.map { $0.ownerName }

        for overlay in overlayWindows {
            overlay.gridEditorView.windowNames = windowNames
            overlay.gridEditorView.gapSize = CGFloat(Preferences.shared.gapSize)
            overlay.updateEditorImmediate(
                template: template,
                colProportions: colProportions,
                rowProportions: rowProportions
            )
        }
    }
}
