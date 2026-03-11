import Cocoa

/// The type of handle being interacted with.
enum HandleType {
    case verticalDivider(colIndex: Int)    // Between column colIndex and colIndex+1
    case horizontalDivider(rowIndex: Int)  // Between row rowIndex and rowIndex+1
    case leftEdge
    case rightEdge
    case topEdge
    case bottomEdge
}

/// Transparent overlay window that draws resize handles between bento cells.
class OverlayWindow: NSWindow {

    private let overlayView: OverlayView

    init(screen: NSScreen) {
        overlayView = OverlayView(frame: screen.frame)

        super.init(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false,
            screen: screen
        )

        self.level = .floating
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.collectionBehavior = [.canJoinAllSpaces, .stationary]
        self.ignoresMouseEvents = true // Start inactive
        self.contentView = overlayView
    }

    /// Show the overlay with handle lines for the given layout.
    func showHandles(layout: BentoLayout) {
        overlayView.layout = layout
        overlayView.hoveredHandle = nil
        overlayView.needsDisplay = true
        self.ignoresMouseEvents = false
        self.orderFrontRegardless()
    }

    /// Hide the overlay.
    func hideHandles() {
        self.ignoresMouseEvents = true
        self.orderOut(nil)
    }

    /// Update which handle is being hovered.
    func setHoveredHandle(_ handle: HandleType?) {
        overlayView.hoveredHandle = handle
        overlayView.needsDisplay = true
    }

    /// Update the layout (e.g., after a drag resize).
    func updateLayout(_ layout: BentoLayout) {
        overlayView.layout = layout
        overlayView.needsDisplay = true
    }
}

/// Custom view that draws the resize handle lines.
class OverlayView: NSView {

    var layout: BentoLayout?
    var hoveredHandle: HandleType?

    private let handleThickness: CGFloat = 4
    private let handleHitZone: CGFloat = 12 // Larger area for mouse detection
    private let normalColor = NSColor.systemBlue.withAlphaComponent(0.3)
    private let hoveredColor = NSColor.systemBlue.withAlphaComponent(0.7)

    override func draw(_ dirtyRect: NSRect) {
        guard let layout = layout else { return }
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        let screenOrigin = layout.screenFrame.origin
        let gap = layout.gapSize

        // Draw vertical dividers (between columns)
        var x = screenOrigin.x + gap
        for i in 0..<layout.grid.cols - 1 {
            x += layout.columnWidths[i]
            let dividerX = x + gap / 2

            let isHovered: Bool
            if case .verticalDivider(let idx) = hoveredHandle, idx == i {
                isHovered = true
            } else {
                isHovered = false
            }

            let color = isHovered ? hoveredColor : normalColor
            context.setFillColor(color.cgColor)

            let rect = CGRect(
                x: dividerX - handleThickness / 2,
                y: screenOrigin.y + gap,
                width: handleThickness,
                height: layout.screenFrame.height - gap * 2
            )
            context.fill(rect)

            x += gap
        }

        // Draw horizontal dividers (between rows)
        var y = screenOrigin.y + gap
        for i in 0..<layout.grid.rows - 1 {
            y += layout.rowHeights[i]
            let dividerY = y + gap / 2

            let isHovered: Bool
            if case .horizontalDivider(let idx) = hoveredHandle, idx == i {
                isHovered = true
            } else {
                isHovered = false
            }

            let color = isHovered ? hoveredColor : normalColor
            context.setFillColor(color.cgColor)

            let rect = CGRect(
                x: screenOrigin.x + gap,
                y: dividerY - handleThickness / 2,
                width: layout.screenFrame.width - gap * 2,
                height: handleThickness
            )
            context.fill(rect)

            y += gap
        }

        // Draw subtle outlines around each cell
        context.setStrokeColor(NSColor.systemBlue.withAlphaComponent(0.15).cgColor)
        context.setLineWidth(1)
        for assignment in layout.assignments {
            let cellRect = assignment.frame
            // Convert from CG to NSView coordinates if needed
            context.stroke(cellRect)
        }
    }

    /// Determine which handle (if any) is near the given point.
    func handleAt(point: CGPoint) -> HandleType? {
        guard let layout = layout else { return nil }

        let screenOrigin = layout.screenFrame.origin
        let gap = layout.gapSize

        // Check vertical dividers
        var x = screenOrigin.x + gap
        for i in 0..<layout.grid.cols - 1 {
            x += layout.columnWidths[i]
            let dividerX = x + gap / 2

            if abs(point.x - dividerX) < handleHitZone {
                return .verticalDivider(colIndex: i)
            }
            x += gap
        }

        // Check horizontal dividers
        var y = screenOrigin.y + gap
        for i in 0..<layout.grid.rows - 1 {
            y += layout.rowHeights[i]
            let dividerY = y + gap / 2

            if abs(point.y - dividerY) < handleHitZone {
                return .horizontalDivider(rowIndex: i)
            }
            y += gap
        }

        return nil
    }
}
