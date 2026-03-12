import Cocoa

/// Manages the interactive edit mode.
///
/// When activated:
/// - Shows a semi-transparent overlay on each screen with the bento cells drawn
/// - Shows a floating pill at the top with layout icons, gap +/-, Cancel/Done
/// - User can drag a window cell onto another to swap their positions
/// - Pressing Escape or clicking Cancel reverts changes
class InteractiveEditController {

    private var overlayWindows: [OverlayWindow] = []
    private var pillWindow: EditPillWindow?
    private(set) var isEditModeActive = false

    private var mouseDownMonitor: Any?
    private var mouseDragMonitor: Any?
    private var mouseUpMonitor: Any?
    private var mouseMoveMonitor: Any?
    private var keyMonitor: Any?
    private var localMouseDownMonitor: Any?
    private var localMouseDragMonitor: Any?
    private var localMouseUpMonitor: Any?
    private var localMouseMoveMonitor: Any?

    private var dragSourceIndex: Int?
    private var isDragging = false

    private let windowManager = WindowManager()
    private let layoutEngine = LayoutEngine()

    // Snapshot to revert on cancel
    private var snapshotAssignments: [(window: ManagedWindow, frame: CGRect)] = []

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

        // Save current positions for cancel/revert
        snapshotAssignments = []
        for layout in layouts {
            for assignment in layout.assignments {
                snapshotAssignments.append((window: assignment.window, frame: assignment.frame))
            }
        }

        // Create overlay per screen
        for screen in NSScreen.screens {
            if let layout = BentoLayoutState.shared.getLayout(forScreen: screen) {
                let overlay = OverlayWindow(screen: screen)
                overlay.showHandles(layout: layout)
                overlayWindows.append(overlay)
            }
        }

        // Create floating pill
        let pill = EditPillWindow()
        let firstLayout = layouts.first!
        let savedName = Preferences.shared.selectedLayoutName(forWindowCount: firstLayout.assignments.count)
        pill.configure(
            windowCount: firstLayout.assignments.count,
            currentGap: Preferences.shared.gapSize,
            currentLayoutName: savedName ?? LayoutTemplates.defaultTemplate(for: firstLayout.assignments.count).name
        )

        pill.onLayoutSelected = { [weak self] template in
            self?.applyTemplate(template)
        }
        pill.onGapChanged = { [weak self] newGap in
            Preferences.shared.gapSize = newGap
            self?.reapplyCurrentLayout()
            self?.refreshPill()
        }
        pill.onCancel = { [weak self] in
            self?.revertAndExit()
        }
        pill.onSave = { [weak self] in
            self?.deactivateEditMode()
        }

        pill.orderFrontRegardless()
        self.pillWindow = pill

        setupMonitors()
    }

    // MARK: - Deactivate

    func deactivateEditMode() {
        guard isEditModeActive else { return }
        isEditModeActive = false

        for overlay in overlayWindows {
            overlay.hideHandles()
        }
        overlayWindows.removeAll()

        pillWindow?.orderOut(nil)
        pillWindow = nil

        removeMonitors()
        snapshotAssignments.removeAll()
    }

    private func revertAndExit() {
        // Move windows back to their original positions
        for snap in snapshotAssignments {
            windowManager.moveAndResize(window: snap.window, to: snap.frame)
        }
        deactivateEditMode()
    }

    // MARK: - Template / Layout Application

    private func applyTemplate(_ template: LayoutTemplate) {
        Preferences.shared.setSelectedLayout(template.name, forWindowCount: template.windowCount)

        for screen in NSScreen.screens {
            guard let layout = BentoLayoutState.shared.getLayout(forScreen: screen) else { continue }
            let windows = layout.assignments.map { $0.window }

            let newLayout = layoutEngine.computeLayout(
                windows: windows,
                screenFrame: screen.visibleFrame,
                gapSize: CGFloat(Preferences.shared.gapSize),
                template: template
            )

            for assignment in newLayout.assignments {
                windowManager.moveAndResize(window: assignment.window, to: assignment.frame)
            }

            BentoLayoutState.shared.setLayout(newLayout, forScreen: screen)

            // Update overlay
            for overlay in overlayWindows {
                if overlay.screen == screen {
                    overlay.updateLayout(newLayout)
                }
            }
        }

        refreshPill()
    }

    private func reapplyCurrentLayout() {
        for screen in NSScreen.screens {
            guard let layout = BentoLayoutState.shared.getLayout(forScreen: screen) else { continue }
            let windows = layout.assignments.map { $0.window }
            let count = windows.count

            let tmpl: LayoutTemplate
            if let savedName = Preferences.shared.selectedLayoutName(forWindowCount: count),
               let saved = LayoutTemplates.templates(for: count).first(where: { $0.name == savedName }) {
                tmpl = saved
            } else {
                tmpl = LayoutTemplates.defaultTemplate(for: count)
            }

            let newLayout = layoutEngine.computeLayout(
                windows: windows,
                screenFrame: screen.visibleFrame,
                gapSize: CGFloat(Preferences.shared.gapSize),
                template: tmpl
            )

            for assignment in newLayout.assignments {
                windowManager.moveAndResize(window: assignment.window, to: assignment.frame)
            }

            BentoLayoutState.shared.setLayout(newLayout, forScreen: screen)

            for overlay in overlayWindows {
                if overlay.screen == screen {
                    overlay.updateLayout(newLayout)
                }
            }
        }
    }

    private func refreshPill() {
        guard let layout = BentoLayoutState.shared.getAllLayouts().first else { return }
        let savedName = Preferences.shared.selectedLayoutName(forWindowCount: layout.assignments.count)
        pillWindow?.configure(
            windowCount: layout.assignments.count,
            currentGap: Preferences.shared.gapSize,
            currentLayoutName: savedName ?? LayoutTemplates.defaultTemplate(for: layout.assignments.count).name
        )
    }

    // MARK: - Mouse Monitoring (window drag-swap)

    private func setupMonitors() {
        mouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            self?.handleMouseMoved()
        }
        mouseDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] _ in
            self?.handleMouseDown()
        }
        mouseDragMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] _ in
            self?.handleMouseDragged()
        }
        mouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] _ in
            self?.handleMouseUp()
        }

        localMouseMoveMonitor = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.handleMouseMoved(); return event
        }
        localMouseDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.handleMouseDown(); return event
        }
        localMouseDragMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDragged) { [weak self] event in
            self?.handleMouseDragged(); return event
        }
        localMouseUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseUp) { [weak self] event in
            self?.handleMouseUp(); return event
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // Escape
                self?.revertAndExit()
                return nil
            }
            return event
        }
    }

    private func removeMonitors() {
        [mouseMoveMonitor, mouseDownMonitor, mouseDragMonitor, mouseUpMonitor,
         localMouseMoveMonitor, localMouseDownMonitor, localMouseDragMonitor, localMouseUpMonitor,
         keyMonitor].compactMap { $0 }.forEach { NSEvent.removeMonitor($0) }

        mouseMoveMonitor = nil
        mouseDownMonitor = nil
        mouseDragMonitor = nil
        mouseUpMonitor = nil
        localMouseMoveMonitor = nil
        localMouseDownMonitor = nil
        localMouseDragMonitor = nil
        localMouseUpMonitor = nil
        keyMonitor = nil
    }

    private func handleMouseMoved() {
        let cgPoint = convertToCG(NSEvent.mouseLocation)

        for overlay in overlayWindows {
            let idx = overlay.assignmentIndex(at: cgPoint)
            overlay.setHoveredCell(idx)
        }

        // Set cursor
        if overlayWindows.contains(where: { $0.assignmentIndex(at: cgPoint) != nil }) {
            NSCursor.openHand.set()
        } else {
            NSCursor.arrow.set()
        }
    }

    private func handleMouseDown() {
        let cgPoint = convertToCG(NSEvent.mouseLocation)

        for overlay in overlayWindows {
            if let idx = overlay.assignmentIndex(at: cgPoint) {
                dragSourceIndex = idx
                isDragging = true
                overlay.setDragState(source: idx, target: nil)
                NSCursor.closedHand.set()
                return
            }
        }
    }

    private func handleMouseDragged() {
        guard isDragging, let sourceIdx = dragSourceIndex else { return }
        let cgPoint = convertToCG(NSEvent.mouseLocation)

        for overlay in overlayWindows {
            let targetIdx = overlay.assignmentIndex(at: cgPoint)
            overlay.setDragState(source: sourceIdx, target: (targetIdx != sourceIdx) ? targetIdx : nil)
        }
    }

    private func handleMouseUp() {
        guard isDragging, let sourceIdx = dragSourceIndex else {
            isDragging = false
            return
        }

        let cgPoint = convertToCG(NSEvent.mouseLocation)
        isDragging = false

        for overlay in overlayWindows {
            if let targetIdx = overlay.assignmentIndex(at: cgPoint), targetIdx != sourceIdx {
                // Perform swap
                performSwap(sourceIndex: sourceIdx, targetIndex: targetIdx)
            }
            overlay.setDragState(source: nil, target: nil)
        }

        dragSourceIndex = nil
        NSCursor.arrow.set()
    }

    private func performSwap(sourceIndex: Int, targetIndex: Int) {
        for screen in NSScreen.screens {
            guard var layout = BentoLayoutState.shared.getLayout(forScreen: screen) else { continue }
            guard sourceIndex < layout.assignments.count, targetIndex < layout.assignments.count else { continue }

            let sourceAssign = layout.assignments[sourceIndex]
            let targetAssign = layout.assignments[targetIndex]

            // Swap: move each window to the other's frame
            windowManager.moveAndResize(window: sourceAssign.window, to: targetAssign.frame)
            windowManager.moveAndResize(window: targetAssign.window, to: sourceAssign.frame)

            // Update layout state
            layout.assignments[sourceIndex] = WindowAssignment(
                window: sourceAssign.window, frame: targetAssign.frame,
                row: targetAssign.row, col: targetAssign.col
            )
            layout.assignments[targetIndex] = WindowAssignment(
                window: targetAssign.window, frame: sourceAssign.frame,
                row: sourceAssign.row, col: sourceAssign.col
            )

            BentoLayoutState.shared.setLayout(layout, forScreen: screen)

            for overlay in overlayWindows {
                if overlay.screen == screen {
                    overlay.updateLayout(layout)
                }
            }
        }
    }

    // MARK: - Helpers

    private func convertToCG(_ nsPoint: NSPoint) -> CGPoint {
        guard let mainScreen = NSScreen.screens.first else {
            return CGPoint(x: nsPoint.x, y: nsPoint.y)
        }
        return CGPoint(x: nsPoint.x, y: mainScreen.frame.height - nsPoint.y)
    }
}
