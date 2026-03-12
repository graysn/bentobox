import Cocoa

/// Manages the interactive edit mode for adjusting window proportions.
/// Activated via the menu bar "Edit Layout" toggle. Shows overlay handles
/// on dividers that can be dragged to resize adjacent windows.
class InteractiveEditController {

    private var overlayWindows: [OverlayWindow] = []
    private(set) var isEditModeActive = false
    private var mouseDownMonitor: Any?
    private var mouseDragMonitor: Any?
    private var mouseUpMonitor: Any?
    private var mouseMoveMonitor: Any?
    private var localMouseMoveMonitor: Any?
    private var localMouseDownMonitor: Any?
    private var localMouseDragMonitor: Any?
    private var localMouseUpMonitor: Any?
    private var keyMonitor: Any?

    private var activeHandle: HandleType?
    private var dragStartPoint: CGPoint?
    private var dragStartLayout: BentoLayout?

    private let windowManager = WindowManager()

    func teardown() {
        deactivateEditMode()
    }

    // MARK: - Activation

    func toggleEditMode() {
        if isEditModeActive {
            deactivateEditMode()
        } else {
            activateEditMode()
        }
    }

    func activateEditMode() {
        guard !isEditModeActive else { return }

        let layouts = BentoLayoutState.shared.getAllLayouts()
        guard !layouts.isEmpty else { return }

        isEditModeActive = true

        for screen in NSScreen.screens {
            if let layout = BentoLayoutState.shared.getLayout(forScreen: screen) {
                let overlay = OverlayWindow(screen: screen)
                overlay.showHandles(layout: layout)
                overlayWindows.append(overlay)
            }
        }

        setupMouseMonitors()

        // Press Escape to exit edit mode
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // Escape
                self?.deactivateEditMode()
                return nil
            }
            return event
        }
    }

    func deactivateEditMode() {
        guard isEditModeActive else { return }
        isEditModeActive = false

        finishDrag()

        for overlay in overlayWindows {
            overlay.hideHandles()
        }
        overlayWindows.removeAll()

        removeMouseMonitors()

        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
    }

    // MARK: - Mouse Monitoring

    private func setupMouseMonitors() {
        mouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.handleMouseMoved()
        }

        mouseDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.handleMouseDown()
        }

        mouseDragMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] event in
            self?.handleMouseDragged()
        }

        mouseUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] event in
            self?.handleMouseUp()
        }

        // Also monitor local events for when overlay windows have focus
        localMouseMoveMonitor = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.handleMouseMoved()
            return event
        }
        localMouseDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.handleMouseDown()
            return event
        }
        localMouseDragMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDragged) { [weak self] event in
            self?.handleMouseDragged()
            return event
        }
        localMouseUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseUp) { [weak self] event in
            self?.handleMouseUp()
            return event
        }
    }

    private func removeMouseMonitors() {
        if let m = mouseMoveMonitor { NSEvent.removeMonitor(m); mouseMoveMonitor = nil }
        if let m = mouseDownMonitor { NSEvent.removeMonitor(m); mouseDownMonitor = nil }
        if let m = mouseDragMonitor { NSEvent.removeMonitor(m); mouseDragMonitor = nil }
        if let m = mouseUpMonitor { NSEvent.removeMonitor(m); mouseUpMonitor = nil }
        if let m = localMouseMoveMonitor { NSEvent.removeMonitor(m); localMouseMoveMonitor = nil }
        if let m = localMouseDownMonitor { NSEvent.removeMonitor(m); localMouseDownMonitor = nil }
        if let m = localMouseDragMonitor { NSEvent.removeMonitor(m); localMouseDragMonitor = nil }
        if let m = localMouseUpMonitor { NSEvent.removeMonitor(m); localMouseUpMonitor = nil }
    }

    private func handleMouseMoved() {
        let cgPoint = convertToCGCoordinates(NSEvent.mouseLocation)

        for overlay in overlayWindows {
            if let overlayView = overlay.contentView as? OverlayView {
                let handle = overlayView.handleAt(point: cgPoint)
                overlay.setHoveredHandle(handle)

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

    private func handleMouseDown() {
        let cgPoint = convertToCGCoordinates(NSEvent.mouseLocation)
        dragStartPoint = cgPoint

        for overlay in overlayWindows {
            if let overlayView = overlay.contentView as? OverlayView {
                if let handle = overlayView.handleAt(point: cgPoint) {
                    activeHandle = handle
                    if let screen = overlay.screen,
                       let layout = BentoLayoutState.shared.getLayout(forScreen: screen) {
                        dragStartLayout = layout
                    }
                    return
                }
            }
        }

        // Clicked outside any handle — exit edit mode
        deactivateEditMode()
    }

    private func handleMouseDragged() {
        guard let startPoint = dragStartPoint,
              let layout = dragStartLayout,
              let handle = activeHandle else { return }

        let cgPoint = convertToCGCoordinates(NSEvent.mouseLocation)
        var updatedLayout = layout

        switch handle {
        case .verticalDivider(let colIndex):
            guard colIndex < layout.columnWidths.count - 1 else { return }
            let delta = cgPoint.x - startPoint.x
            let minWidth: CGFloat = 100
            let newLeft = max(minWidth, layout.columnWidths[colIndex] + delta)
            let newRight = max(minWidth, layout.columnWidths[colIndex + 1] - delta)

            if newLeft >= minWidth && newRight >= minWidth {
                updatedLayout.columnWidths[colIndex] = newLeft
                updatedLayout.columnWidths[colIndex + 1] = newRight
            }

        case .horizontalDivider(let rowIndex):
            guard rowIndex < layout.rowHeights.count - 1 else { return }
            let delta = cgPoint.y - startPoint.y
            let minHeight: CGFloat = 80
            let newTop = max(minHeight, layout.rowHeights[rowIndex] + delta)
            let newBottom = max(minHeight, layout.rowHeights[rowIndex + 1] - delta)

            if newTop >= minHeight && newBottom >= minHeight {
                updatedLayout.rowHeights[rowIndex] = newTop
                updatedLayout.rowHeights[rowIndex + 1] = newBottom
            }

        default:
            return
        }

        applyLayoutUpdate(updatedLayout)
    }

    private func handleMouseUp() {
        finishDrag()
    }

    // MARK: - Layout Application

    private func applyLayoutUpdate(_ layout: BentoLayout) {
        let gap = layout.gapSize
        guard let mainScreen = NSScreen.screens.first else { return }
        let mainHeight = mainScreen.frame.height
        let screenOrigin = CGPoint(
            x: layout.screenFrame.origin.x,
            y: mainHeight - layout.screenFrame.origin.y - layout.screenFrame.height
        )

        for assignment in layout.assignments {
            var x = screenOrigin.x + gap
            for c in 0..<assignment.col {
                x += layout.columnWidths[c] + gap
            }

            var y = screenOrigin.y + gap
            for r in 0..<assignment.row {
                y += layout.rowHeights[r] + gap
            }

            let width = layout.columnWidths[min(assignment.col, layout.columnWidths.count - 1)]
            let height = layout.rowHeights[min(assignment.row, layout.rowHeights.count - 1)]
            let frame = CGRect(x: x, y: y, width: width, height: height)
            windowManager.moveAndResize(window: assignment.window, to: frame)
        }

        for screen in NSScreen.screens {
            if BentoLayoutState.shared.getLayout(forScreen: screen) != nil {
                BentoLayoutState.shared.setLayout(layout, forScreen: screen)
                for overlay in overlayWindows {
                    overlay.updateLayout(layout)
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
        NSCursor.arrow.set()
    }

    private func convertToCGCoordinates(_ nsPoint: NSPoint) -> CGPoint {
        guard let mainScreen = NSScreen.screens.first else {
            return CGPoint(x: nsPoint.x, y: nsPoint.y)
        }
        return CGPoint(x: nsPoint.x, y: mainScreen.frame.height - nsPoint.y)
    }
}
