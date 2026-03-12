import Cocoa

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

    // Grid editor state
    private var colProportions: [CGFloat] = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
    private var rowProportions: [CGFloat] = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)
    private var currentTemplate: LayoutTemplate?
    private var currentWindows: [ManagedWindow] = []

    // Snapshot for revert on cancel
    private var snapshotPositions: [(window: ManagedWindow, frame: CGRect)] = []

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

        let layouts = BentoLayoutState.shared.getAllLayouts()
        guard !layouts.isEmpty else { return }

        isEditModeActive = true

        // Get the current windows and their positions for snapshot
        let firstLayout = layouts.first!
        currentWindows = firstLayout.assignments.map { $0.window }

        snapshotPositions = []
        for layout in layouts {
            for assignment in layout.assignments {
                snapshotPositions.append((window: assignment.window, frame: assignment.frame))
            }
        }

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

        // Create overlay per screen
        for screen in NSScreen.screens {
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

            overlayWindows.append(overlay)
        }

        // Create floating pill
        let pill = EditPillWindow()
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
            self?.applyCurrentLayout()
            self?.refreshPill()
            self?.refreshOverlays()
        }
        pill.onReset = { [weak self] in
            self?.resetProportions()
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
    }

    // MARK: - Actions

    private func selectTemplate(_ template: LayoutTemplate) {
        currentTemplate = template
        Preferences.shared.setSelectedLayout(template.name, forWindowCount: template.windowCount)

        // Reset proportions when switching templates
        colProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
        rowProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)

        applyCurrentLayout()
        refreshPill()
        refreshOverlays()
    }

    private func resetProportions() {
        colProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
        rowProportions = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)

        applyCurrentLayout()
        refreshOverlays()
    }

    private func handleProportionsChanged(cols: [CGFloat], rows: [CGFloat]) {
        colProportions = cols
        rowProportions = rows
        applyCurrentLayout()
        refreshOverlays()
    }

    private func handleTileSwapped(source: Int, target: Int) {
        guard source < currentWindows.count, target < currentWindows.count else { return }

        // Swap windows in our list
        currentWindows.swapAt(source, target)

        // Reapply layout with swapped order
        applyCurrentLayout()
        refreshOverlays()
    }

    private func applyCurrentLayout() {
        guard let template = currentTemplate else { return }

        for screen in NSScreen.screens {
            let layout = layoutEngine.computeLayout(
                windows: currentWindows,
                screenFrame: screen.visibleFrame,
                gapSize: CGFloat(Preferences.shared.gapSize),
                template: template,
                colProportions: colProportions,
                rowProportions: rowProportions,
                preserveOrder: true
            )

            for assignment in layout.assignments {
                windowManager.moveAndResize(window: assignment.window, to: assignment.frame)
            }

            BentoLayoutState.shared.setLayout(layout, forScreen: screen)
        }
    }

    private func applyAndExit() {
        applyCurrentLayout()
        deactivateEditMode()
    }

    private func revertAndExit() {
        for snap in snapshotPositions {
            windowManager.moveAndResize(window: snap.window, to: snap.frame)
        }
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
}
