import Cocoa

/// Manages the interactive edit mode activated by holding ⌃⌥ (Control+Option).
/// Supports two interactions:
/// - Dragging a divider handle to resize adjacent cells
/// - Dragging from a cell center to swap two windows
class InteractiveEditController {

    private var overlayWindows: [OverlayWindow] = []
    private var isEditModeActive = false
    private var flagsMonitor: Any?
    private var mouseMoveMonitor: Any?
    private var mouseDownMonitor: Any?
    private var mouseDragMonitor: Any?
    private var mouseUpMonitor: Any?

    private var activeHandle: HandleType?
    private var dragStartPoint: CGPoint?
    private var dragStartLayout: BentoLayout?
    private var dragSourceCell: (row: Int, col: Int)?
    private var isDraggingHandle = false
    private var isDraggingSwap = false

    private let windowManager = WindowManager()
    private let layoutEngine = LayoutEngine()

    private let requiredFlags: NSEvent.ModifierFlags = [.control, .option]

    init() {
        setupFlagsMonitor()
    }

    func teardown() {
        if let monitor = flagsMonitor { NSEvent.removeMonitor(monitor) }
        deactivateEditMode()
    }

    // MARK: - Edit Mode Activation

    private func setupFlagsMonitor() {
        // Monitor both local and global flag changes
        flagsMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
        }

        // Also monitor local events for when our overlay is focused
        NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
            return event
        }
    }

    private func handleFlagsChanged(_ event: NSEvent) {
        let currentFlags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let hasRequiredFlags = currentFlags.contains(requiredFlags)

        if hasRequiredFlags && !isEditModeActive {
            activateEditMode()
        } else if !hasRequiredFlags && isEditModeActive {
            deactivateEditMode()
        }
    }

    private func activateEditMode() {
        isEditModeActive = true

        // Create overlay windows for each screen that has a layout
        let layouts = BentoLayoutState.shared.getAllLayouts()
        guard !layouts.isEmpty else { return }

        for screen in NSScreen.screens {
            if let layout = BentoLayoutState.shared.getLayout(forScreen: screen) {
                let overlay = OverlayWindow(screen: screen)
                overlay.showHandles(layout: layout)
                overlayWindows.append(overlay)
            }
        }

        setupMouseMonitors()
    }

    private func deactivateEditMode() {
        isEditModeActive = false

        // Clean up any in-progress drag
        finishDrag()

        // Hide and remove overlays
        for overlay in overlayWindows {
            overlay.hideHandles()
        }
        overlayWindows.removeAll()

        removeMouseMonitors()
    }

    // MARK: - Mouse Event Handling

    private func setupMouseMonitors() {
        mouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.handleMouseMoved(event)
        }

        mouseDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.handleMouseDown(event)
        }

        mouseDragMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] event in
            self?.handleMouseDragged(event)
        }

        mouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] event in
            self?.handleMouseUp(event)
        }
    }

    private func removeMouseMonitors() {
        if let m = mouseMoveMonitor { NSEvent.removeMonitor(m); mouseMoveMonitor = nil }
        if let m = mouseDownMonitor { NSEvent.removeMonitor(m); mouseDownMonitor = nil }
        if let m = mouseDragMonitor { NSEvent.removeMonitor(m); mouseDragMonitor = nil }
        if let m = mouseUpMonitor { NSEvent.removeMonitor(m); mouseUpMonitor = nil }
    }

    private func handleMouseMoved(_ event: NSEvent) {
        let point = NSEvent.mouseLocation
        let cgPoint = convertToCGCoordinates(point)

        // Check if mouse is near a handle
        for overlay in overlayWindows {
            if let overlayView = overlay.contentView as? OverlayView {
                let handle = overlayView.handleAt(point: cgPoint)
                overlay.setHoveredHandle(handle)

                // Update cursor
                if handle != nil {
                    switch handle! {
                    case .verticalDivider, .leftEdge, .rightEdge:
                        NSCursor.resizeLeftRight.set()
                    case .horizontalDivider, .topEdge, .bottomEdge:
                        NSCursor.resizeUpDown.set()
                    }
                } else {
                    NSCursor.arrow.set()
                }
            }
        }
    }

    private func handleMouseDown(_ event: NSEvent) {
        let point = NSEvent.mouseLocation
        let cgPoint = convertToCGCoordinates(point)
        dragStartPoint = cgPoint

        // Check if we're clicking on a handle
        for overlay in overlayWindows {
            if let overlayView = overlay.contentView as? OverlayView {
                if let handle = overlayView.handleAt(point: cgPoint) {
                    // Start handle drag (resize)
                    activeHandle = handle
                    isDraggingHandle = true

                    // Save current layout state for delta calculations
                    if let screen = screenForOverlay(overlay),
                       let layout = BentoLayoutState.shared.getLayout(forScreen: screen) {
                        dragStartLayout = layout
                    }
                    return
                }
            }
        }

        // Not on a handle — check if we're in a cell (for swap)
        for layout in BentoLayoutState.shared.getAllLayouts() {
            if let cell = layout.cellAt(point: cgPoint) {
                dragSourceCell = cell
                isDraggingSwap = true
                return
            }
        }
    }

    private func handleMouseDragged(_ event: NSEvent) {
        let point = NSEvent.mouseLocation
        let cgPoint = convertToCGCoordinates(point)

        if isDraggingHandle {
            handleDividerDrag(currentPoint: cgPoint)
        } else if isDraggingSwap {
            handleSwapDrag(currentPoint: cgPoint)
        }
    }

    private func handleMouseUp(_ event: NSEvent) {
        let point = NSEvent.mouseLocation
        let cgPoint = convertToCGCoordinates(point)

        if isDraggingSwap, let sourceCell = dragSourceCell {
            // Check if we dropped on a different cell
            for layout in BentoLayoutState.shared.getAllLayouts() {
                if let targetCell = layout.cellAt(point: cgPoint),
                   (targetCell.row != sourceCell.row || targetCell.col != sourceCell.col) {
                    performSwap(layout: layout, source: sourceCell, target: targetCell)
                    break
                }
            }
        }

        finishDrag()
    }

    // MARK: - Divider Resize

    private func handleDividerDrag(currentPoint: CGPoint) {
        guard let startPoint = dragStartPoint,
              var layout = dragStartLayout,
              let handle = activeHandle else { return }

        let delta: CGFloat

        switch handle {
        case .verticalDivider(let colIndex):
            delta = currentPoint.x - startPoint.x

            // Adjust column widths: left column grows, right column shrinks (or vice versa)
            let minWidth: CGFloat = 100
            let newLeftWidth = max(minWidth, layout.columnWidths[colIndex] + delta)
            let newRightWidth = max(minWidth, layout.columnWidths[colIndex + 1] - delta)

            // Only apply if both columns maintain minimum width
            if newLeftWidth >= minWidth && newRightWidth >= minWidth {
                layout.columnWidths[colIndex] = newLeftWidth
                layout.columnWidths[colIndex + 1] = newRightWidth
            }

        case .horizontalDivider(let rowIndex):
            delta = currentPoint.y - startPoint.y

            let minHeight: CGFloat = 80
            let newTopHeight = max(minHeight, layout.rowHeights[rowIndex] + delta)
            let newBottomHeight = max(minHeight, layout.rowHeights[rowIndex + 1] - delta)

            if newTopHeight >= minHeight && newBottomHeight >= minHeight {
                layout.rowHeights[rowIndex] = newTopHeight
                layout.rowHeights[rowIndex + 1] = newBottomHeight
            }

        default:
            return
        }

        // Recompute all window frames with the new proportions
        applyLayoutUpdate(layout)
    }

    // MARK: - Window Swap

    private func handleSwapDrag(currentPoint: CGPoint) {
        // Highlight the target cell as the mouse moves over it
        for layout in BentoLayoutState.shared.getAllLayouts() {
            if let targetCell = layout.cellAt(point: currentPoint) {
                // Could add visual feedback here (highlight target cell)
                _ = targetCell
            }
        }
    }

    private func performSwap(layout: BentoLayout, source: (row: Int, col: Int), target: (row: Int, col: Int)) {
        guard let sourceAssignment = layout.assignmentAt(row: source.row, col: source.col),
              let targetAssignment = layout.assignmentAt(row: target.row, col: target.col) else {
            return
        }

        // Swap: move source window to target frame, and target window to source frame
        windowManager.moveAndResize(window: sourceAssignment.window, to: targetAssignment.frame)
        windowManager.moveAndResize(window: targetAssignment.window, to: sourceAssignment.frame)

        // Update the layout state
        // Find the screen and update its layout
        for screen in NSScreen.screens {
            if var currentLayout = BentoLayoutState.shared.getLayout(forScreen: screen) {
                var newAssignments = currentLayout.assignments
                if let sourceIdx = newAssignments.firstIndex(where: { $0.row == source.row && $0.col == source.col }),
                   let targetIdx = newAssignments.firstIndex(where: { $0.row == target.row && $0.col == target.col }) {

                    let sourceFrame = newAssignments[sourceIdx].frame
                    let targetFrame = newAssignments[targetIdx].frame

                    newAssignments[sourceIdx] = WindowAssignment(
                        window: newAssignments[sourceIdx].window,
                        frame: targetFrame,
                        row: target.row,
                        col: target.col
                    )
                    newAssignments[targetIdx] = WindowAssignment(
                        window: newAssignments[targetIdx].window,
                        frame: sourceFrame,
                        row: source.row,
                        col: source.col
                    )

                    currentLayout.assignments = newAssignments
                    BentoLayoutState.shared.setLayout(currentLayout, forScreen: screen)
                }
                break
            }
        }
    }

    // MARK: - Layout Application

    private func applyLayoutUpdate(_ layout: BentoLayout) {
        // Recompute frames from the updated column widths and row heights
        let gap = layout.gapSize
        let screenOrigin = layout.screenFrame.origin

        // Convert screen frame to CG coordinates
        guard let mainScreen = NSScreen.screens.first else { return }
        let mainHeight = mainScreen.frame.height
        let cgOriginY = mainHeight - screenOrigin.y - layout.screenFrame.height
        let cgOrigin = CGPoint(x: screenOrigin.x, y: cgOriginY)

        for assignment in layout.assignments {
            // Recalculate frame based on updated column widths and row heights
            var x = cgOrigin.x + gap
            for c in 0..<assignment.col {
                x += layout.columnWidths[c] + gap
            }

            var y = cgOrigin.y + gap
            for r in 0..<assignment.row {
                y += layout.rowHeights[r] + gap
            }

            // For now, assume single cell span (colSpan=1, rowSpan=1)
            let width = layout.columnWidths[assignment.col]
            let height = layout.rowHeights[assignment.row]

            let frame = CGRect(x: x, y: y, width: width, height: height)
            windowManager.moveAndResize(window: assignment.window, to: frame)
        }

        // Update the stored layout and overlay
        for screen in NSScreen.screens {
            if BentoLayoutState.shared.getLayout(forScreen: screen) != nil {
                var updatedLayout = layout
                BentoLayoutState.shared.setLayout(updatedLayout, forScreen: screen)

                for overlay in overlayWindows {
                    overlay.updateLayout(updatedLayout)
                }
                break
            }
        }
    }

    // MARK: - Helpers

    private func finishDrag() {
        activeHandle = nil
        dragStartPoint = nil
        dragStartLayout = nil
        dragSourceCell = nil
        isDraggingHandle = false
        isDraggingSwap = false
        NSCursor.arrow.set()
    }

    /// Convert NSEvent mouse location (bottom-left origin) to CG coordinates (top-left origin).
    private func convertToCGCoordinates(_ nsPoint: NSPoint) -> CGPoint {
        guard let mainScreen = NSScreen.screens.first else {
            return CGPoint(x: nsPoint.x, y: nsPoint.y)
        }
        let mainHeight = mainScreen.frame.height
        return CGPoint(x: nsPoint.x, y: mainHeight - nsPoint.y)
    }

    private func screenForOverlay(_ overlay: OverlayWindow) -> NSScreen? {
        return overlay.screen
    }
}
