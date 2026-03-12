import Cocoa

// MARK: - Grid Divider Type

enum GridDivider: Equatable {
    case column(Int) // between column i and i+1 (0..4)
    case row(Int)    // between row j and j+1 (0..3)
}

// MARK: - Grid Geometry Helper

struct GridGeometry {
    let colX: [CGFloat]
    let colW: [CGFloat]
    let rowY: [CGFloat]   // NS y of bottom edge of each row (row 0 = top)
    let rowH: [CGFloat]
    let scaledGap: CGFloat
    let previewRect: NSRect
    let gridCols: Int
    let gridRows: Int

    /// Compute the rect for a multi-cell span.
    func rectForCell(_ cell: LayoutTemplate.CellSpec) -> NSRect {
        let x = colX[cell.col]
        let endCol = cell.col + cell.colSpan - 1
        let w = (colX[endCol] + colW[endCol]) - x

        let topRow = cell.row
        let botRow = cell.row + cell.rowSpan - 1
        let y = rowY[botRow]
        let h = (rowY[topRow] + rowH[topRow]) - y

        return NSRect(x: x, y: y, width: w, height: h)
    }

    /// Center point of the gap between col i and col i+1.
    func colDividerX(_ i: Int) -> CGFloat {
        return colX[i + 1] - scaledGap / 2
    }

    /// Center point of the gap between row j and row j+1 (in NS view coords).
    /// Row 0 is at the top; the gap below row j is at rowY[j] - scaledGap/2.
    func rowDividerCenterY(_ j: Int) -> CGFloat {
        return rowY[j] - scaledGap / 2
    }

    /// Hit-test for a divider near the given point (in view coords).
    func dividerAt(_ point: NSPoint, hitRadius: CGFloat = 6) -> GridDivider? {
        // Check column dividers
        for i in 0..<(gridCols - 1) {
            let cx = colDividerX(i)
            if abs(point.x - cx) < hitRadius &&
                point.y >= previewRect.origin.y && point.y <= previewRect.maxY {
                return .column(i)
            }
        }
        // Check row dividers
        for j in 0..<(gridRows - 1) {
            let cy = rowDividerCenterY(j)
            if abs(point.y - cy) < hitRadius &&
                point.x >= previewRect.origin.x && point.x <= previewRect.maxX {
                return .row(j)
            }
        }
        return nil
    }

    /// Hit-test for a tile at the given point (in view coords).
    func tileIndexAt(_ point: NSPoint, template: LayoutTemplate) -> Int? {
        for (i, cell) in template.cells.enumerated() {
            if rectForCell(cell).contains(point) {
                return i
            }
        }
        return nil
    }

    /// Hit-test for a tile edge near the given point.
    /// Returns (tileIndex, edge) if the point is within `edgeWidth` of a tile edge.
    /// Returns nil if the point is in the center of the tile (for drag-to-swap).
    func tileEdgeAt(_ point: NSPoint, template: LayoutTemplate, edgeWidth: CGFloat = 10) -> (Int, GridEditorView.TileEdge)? {
        for (i, cell) in template.cells.enumerated() {
            let rect = rectForCell(cell)
            guard rect.contains(point) else { continue }

            // Check each edge
            if abs(point.x - rect.minX) < edgeWidth && cell.col > 0 {
                return (i, .left)
            }
            if abs(point.x - rect.maxX) < edgeWidth && (cell.col + cell.colSpan) < gridCols {
                return (i, .right)
            }
            // NS coords: maxY = top, minY = bottom
            if abs(point.y - rect.maxY) < edgeWidth && cell.row > 0 {
                return (i, .top)
            }
            if abs(point.y - rect.minY) < edgeWidth && (cell.row + cell.rowSpan) < gridRows {
                return (i, .bottom)
            }
        }
        return nil
    }

    /// Find which grid column a point falls into (0..gridCols-1), or nil.
    func gridColAt(_ x: CGFloat) -> Int? {
        for i in 0..<gridCols {
            if x >= colX[i] && x <= colX[i] + colW[i] {
                return i
            }
        }
        // Also check gap regions — snap to nearest column
        if x < colX[0] { return 0 }
        if x > colX[gridCols - 1] + colW[gridCols - 1] { return gridCols - 1 }
        for i in 0..<(gridCols - 1) {
            let gapStart = colX[i] + colW[i]
            let gapEnd = colX[i + 1]
            if x >= gapStart && x <= gapEnd {
                return (x - gapStart) < (gapEnd - x) ? i : i + 1
            }
        }
        return nil
    }

    /// Find which grid row a point falls into (0..gridRows-1), or nil.
    /// Note: row 0 is at the top (highest y in NS coords).
    func gridRowAt(_ y: CGFloat) -> Int? {
        for i in 0..<gridRows {
            if y >= rowY[i] && y <= rowY[i] + rowH[i] {
                return i
            }
        }
        // Check gaps
        if y > rowY[0] + rowH[0] { return 0 }
        if y < rowY[gridRows - 1] { return gridRows - 1 }
        for i in 0..<(gridRows - 1) {
            // Gap region between row i and row i+1 (in NS coords)
            let gapLow = rowY[i + 1] + rowH[i + 1]
            let gapHigh = rowY[i]
            if y >= gapLow && y <= gapHigh {
                return (y - gapLow) < (gapHigh - y) ? i + 1 : i
            }
        }
        return nil
    }
}

// MARK: - Edit Overlay Window

class OverlayWindow: NSWindow {

    private(set) var gridEditorView: GridEditorView!
    let overlayScreen: NSScreen

    init(screen: NSScreen) {
        self.overlayScreen = screen
        let frame = screen.frame

        super.init(
            contentRect: frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        // Use NSVisualEffectView for background blur
        let blurView = NSVisualEffectView(frame: NSRect(origin: .zero, size: frame.size))
        blurView.material = .fullScreenUI
        blurView.blendingMode = .behindWindow
        blurView.state = .active
        blurView.autoresizingMask = [.width, .height]

        gridEditorView = GridEditorView(frame: NSRect(origin: .zero, size: frame.size))
        gridEditorView.autoresizingMask = [.width, .height]
        blurView.addSubview(gridEditorView)

        // Above menu bar and dock
        self.level = NSWindow.Level(Int(CGWindowLevelForKey(.screenSaverWindow)))
        self.isOpaque = false
        self.backgroundColor = NSColor.black.withAlphaComponent(0.55)
        self.hasShadow = false
        self.collectionBehavior = [.canJoinAllSpaces, .stationary]
        self.ignoresMouseEvents = false
        self.contentView = blurView
    }

    override var canBecomeKey: Bool { true }

    func showEditor(
        template: LayoutTemplate,
        windowNames: [String],
        gapSize: CGFloat,
        colProportions: [CGFloat],
        rowProportions: [CGFloat]
    ) {
        gridEditorView.template = template
        gridEditorView.windowNames = windowNames
        gridEditorView.gapSize = gapSize
        gridEditorView.colProportions = colProportions
        gridEditorView.rowProportions = rowProportions
        gridEditorView.needsDisplay = true
        self.orderFrontRegardless()
        self.makeKey()
    }

    func hideEditor() {
        self.orderOut(nil)
    }

    func updateEditor(template: LayoutTemplate, colProportions: [CGFloat], rowProportions: [CGFloat]) {
        gridEditorView.template = template
        gridEditorView.colProportions = colProportions
        gridEditorView.rowProportions = rowProportions
        gridEditorView.animateTileTransition()
    }

    func updateEditorImmediate(template: LayoutTemplate, colProportions: [CGFloat], rowProportions: [CGFloat]) {
        gridEditorView.template = template
        gridEditorView.colProportions = colProportions
        gridEditorView.rowProportions = rowProportions
        gridEditorView.snapTilesToGeometry()
    }
}

// MARK: - Grid Editor View

class GridEditorView: NSView {

    var template: LayoutTemplate?
    var windowNames: [String] = []
    var gapSize: CGFloat = 16

    var colProportions: [CGFloat] = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridCols), count: LayoutTemplate.gridCols)
    var rowProportions: [CGFloat] = Array(repeating: 1.0 / CGFloat(LayoutTemplate.gridRows), count: LayoutTemplate.gridRows)

    // Interaction state
    private var hoveredDivider: GridDivider?
    private var activeDivider: GridDivider?
    private var dragStartPoint: NSPoint?
    private var isDraggingDivider = false

    private var hoveredTileIndex: Int?
    private var dragSourceTileIndex: Int?
    private var dragTargetTileIndex: Int?
    private var isDraggingTile = false

    // Tile resize state
    enum TileEdge {
        case left, right, top, bottom
    }
    private var hoveredTileEdge: (Int, TileEdge)?   // (tileIndex, edge)
    private var activeTileResize: (Int, TileEdge)?
    private var isDraggingTileEdge = false
    private var tileResizePreviewCell: LayoutTemplate.CellSpec?  // Live preview during drag

    // Callbacks
    var onProportionsChanged: (([CGFloat], [CGFloat]) -> Void)?
    var onTileSwapped: ((Int, Int) -> Void)?
    var onTemplateChanged: ((LayoutTemplate) -> Void)?

    private let cellColors: [NSColor] = [
        .systemBlue, .systemIndigo, .systemTeal,
        .systemOrange, .systemPink, .systemPurple,
        .systemGreen, .systemCyan
    ]

    private let previewScale: CGFloat = 0.70

    // Animation state
    private var animatedTileRects: [Int: NSRect] = [:]  // tileIndex -> current animated rect
    private var targetTileRects: [Int: NSRect] = [:]     // tileIndex -> target rect
    private var animationTimer: Timer?
    private let animationDuration: TimeInterval = 0.35
    private var animationProgress: CGFloat = 1.0
    private var animationStartRects: [Int: NSRect] = [:]

    // Per-tile animation state (for swap preview)
    private struct TileAnimation {
        var startRect: NSRect
        var targetRect: NSRect
        var progress: CGFloat
    }
    private var tileAnimations: [Int: TileAnimation] = [:]
    private var tileAnimTimer: Timer?
    private let tileAnimDuration: TimeInterval = 0.25

    override var acceptsFirstResponder: Bool { true }

    /// Call this when tile positions may have changed to trigger animation.
    func animateTileTransition() {
        guard let template = template else { return }
        let geo = computeGeometry()

        // Save current positions as start
        animationStartRects = animatedTileRects

        // Compute new target positions
        var newTargets: [Int: NSRect] = [:]
        for (i, cell) in template.cells.enumerated() {
            newTargets[i] = geo.rectForCell(cell)
        }
        targetTileRects = newTargets

        // If we have no previous positions, snap immediately
        if animationStartRects.isEmpty {
            animatedTileRects = newTargets
            needsDisplay = true
            return
        }

        // Start animation
        animationProgress = 0
        animationTimer?.invalidate()
        let interval: TimeInterval = 1.0 / 60.0
        animationTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            self.animationProgress += CGFloat(interval / self.animationDuration)
            if self.animationProgress >= 1.0 {
                self.animationProgress = 1.0
                timer.invalidate()
                self.animationTimer = nil
            }

            // Ease-out interpolation
            let t = 1.0 - pow(1.0 - self.animationProgress, 3)

            for (i, target) in self.targetTileRects {
                let start = self.animationStartRects[i] ?? target
                self.animatedTileRects[i] = NSRect(
                    x: start.origin.x + (target.origin.x - start.origin.x) * t,
                    y: start.origin.y + (target.origin.y - start.origin.y) * t,
                    width: start.width + (target.width - start.width) * t,
                    height: start.height + (target.height - start.height) * t
                )
            }
            self.needsDisplay = true
        }
    }

    /// Animate a single tile to a target rect (used for swap preview).
    private func animateTileTo(_ tileIndex: Int, targetRect: NSRect) {
        let startRect = animatedTileRects[tileIndex] ?? targetRect
        tileAnimations[tileIndex] = TileAnimation(startRect: startRect, targetRect: targetRect, progress: 0)
        ensureTileAnimTimerRunning()
    }

    private func ensureTileAnimTimerRunning() {
        guard tileAnimTimer == nil else { return }
        let interval: TimeInterval = 1.0 / 60.0
        tileAnimTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            var allDone = true
            for (idx, var anim) in self.tileAnimations {
                anim.progress += CGFloat(interval / self.tileAnimDuration)
                if anim.progress >= 1.0 {
                    anim.progress = 1.0
                } else {
                    allDone = false
                }
                let t = 1.0 - pow(1.0 - anim.progress, 3)
                self.animatedTileRects[idx] = NSRect(
                    x: anim.startRect.origin.x + (anim.targetRect.origin.x - anim.startRect.origin.x) * t,
                    y: anim.startRect.origin.y + (anim.targetRect.origin.y - anim.startRect.origin.y) * t,
                    width: anim.startRect.width + (anim.targetRect.width - anim.startRect.width) * t,
                    height: anim.startRect.height + (anim.targetRect.height - anim.startRect.height) * t
                )
                self.tileAnimations[idx] = anim
            }
            self.needsDisplay = true
            if allDone {
                self.tileAnimations.removeAll()
                timer.invalidate()
                self.tileAnimTimer = nil
            }
        }
    }

    /// Snap all tiles to their geometry positions immediately (no animation).
    func snapTilesToGeometry() {
        guard let template = template else { return }
        let geo = computeGeometry()
        animationTimer?.invalidate()
        animationTimer = nil
        tileAnimTimer?.invalidate()
        tileAnimTimer = nil
        tileAnimations.removeAll()
        animatedTileRects.removeAll()
        animationStartRects.removeAll()
        for (i, cell) in template.cells.enumerated() {
            animatedTileRects[i] = geo.rectForCell(cell)
        }
        animationProgress = 1.0
        needsDisplay = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas { removeTrackingArea(area) }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .activeAlways, .mouseEnteredAndExited],
            owner: self
        )
        addTrackingArea(area)
    }

    // MARK: - Geometry

    private var previewRect: NSRect {
        let w = bounds.width * previewScale
        let h = bounds.height * previewScale
        let x = (bounds.width - w) / 2
        let y = (bounds.height - h) / 2
        return NSRect(x: x, y: y, width: w, height: h)
    }

    private func computeGeometry() -> GridGeometry {
        let rect = previewRect
        let gridCols = LayoutTemplate.gridCols
        let gridRows = LayoutTemplate.gridRows
        let scaledGap = gapSize * previewScale

        let usableW = rect.width - scaledGap * CGFloat(gridCols + 1)
        let usableH = rect.height - scaledGap * CGFloat(gridRows + 1)

        let colW = colProportions.map { $0 * usableW }
        let rowH = rowProportions.map { $0 * usableH }

        // Column X positions (left to right)
        var colX = [CGFloat]()
        var x = rect.origin.x + scaledGap
        for i in 0..<gridCols {
            colX.append(x)
            x += colW[i] + scaledGap
        }

        // Row Y positions (top to bottom, but NS coords: y goes up)
        // Row 0 is at the top, so rowY[0] has the highest y
        var rowY = [CGFloat]()
        var rowHList = [CGFloat]()
        var y = rect.maxY - scaledGap
        for i in 0..<gridRows {
            let h = rowH[i]
            y -= h
            rowY.append(y)    // bottom of this row
            rowHList.append(h)
            y -= scaledGap
        }

        return GridGeometry(
            colX: colX, colW: colW,
            rowY: rowY, rowH: rowHList,
            scaledGap: scaledGap, previewRect: rect,
            gridCols: gridCols, gridRows: gridRows
        )
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        let geo = computeGeometry()
        let gridCols = LayoutTemplate.gridCols
        let gridRows = LayoutTemplate.gridRows

        // Draw preview background
        let bgPath = NSBezierPath(roundedRect: geo.previewRect, xRadius: 12, yRadius: 12)
        NSColor.black.withAlphaComponent(0.25).setFill()
        bgPath.fill()

        // Draw all grid cells as faint outlines
        for r in 0..<gridRows {
            for c in 0..<gridCols {
                let cellSpec = LayoutTemplate.CellSpec(col: c, row: r, colSpan: 1, rowSpan: 1)
                let rect = geo.rectForCell(cellSpec)
                let path = NSBezierPath(roundedRect: rect, xRadius: 2, yRadius: 2)
                NSColor.white.withAlphaComponent(0.02).setFill()
                path.fill()
                NSColor.white.withAlphaComponent(0.05).setStroke()
                path.lineWidth = 0.5
                path.stroke()
            }
        }

        // Draw colored window tiles (if we have a template)
        if let template = template {
            // Update target rects for non-animated access (skip tiles being animated by per-tile system)
            if animationTimer == nil {
                for (i, cell) in template.cells.enumerated() {
                    if tileAnimations[i] == nil {
                        animatedTileRects[i] = geo.rectForCell(cell)
                    }
                }
            }

            for (i, cell) in template.cells.enumerated() {
                let rect = animatedTileRects[i] ?? geo.rectForCell(cell)
                let baseColor = cellColors[i % cellColors.count]
                let isSource = dragSourceTileIndex == i && isDraggingTile
                let isTarget = dragTargetTileIndex == i

                // Source tile: draw as dashed outline placeholder
                if isSource {
                    let placeholderRect = geo.rectForCell(cell)  // Always at original position
                    let placeholderPath = NSBezierPath(roundedRect: placeholderRect, xRadius: 8, yRadius: 8)
                    baseColor.withAlphaComponent(0.08).setFill()
                    placeholderPath.fill()
                    baseColor.withAlphaComponent(0.2).setStroke()
                    placeholderPath.lineWidth = 1.5
                    placeholderPath.setLineDash([5, 3], count: 2, phase: 0)
                    placeholderPath.stroke()
                    continue
                }

                let path = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
                let isHovered = hoveredTileIndex == i && !isDraggingDivider

                // Fade non-active tiles when resizing
                let isFadedForResize = isDraggingTileEdge && activeTileResize?.0 != i

                if isFadedForResize {
                    baseColor.withAlphaComponent(0.12).setFill()
                } else if isHovered {
                    baseColor.withAlphaComponent(0.55).setFill()
                } else {
                    baseColor.withAlphaComponent(0.45).setFill()
                }
                path.fill()

                let isEdgeHover = hoveredTileEdge?.0 == i
                let borderAlpha: CGFloat = isFadedForResize ? 0.15 : (isHovered ? 0.7 : 0.5)
                baseColor.withAlphaComponent(borderAlpha).setStroke()
                path.lineWidth = isEdgeHover ? 3 : 2
                path.stroke()

                // Draw edge highlight if hovering a resize edge
                if let (edgeIdx, edge) = hoveredTileEdge, edgeIdx == i, !isDraggingDivider {
                    let edgePath = NSBezierPath()
                    switch edge {
                    case .left:
                        edgePath.move(to: NSPoint(x: rect.minX, y: rect.minY + 4))
                        edgePath.line(to: NSPoint(x: rect.minX, y: rect.maxY - 4))
                    case .right:
                        edgePath.move(to: NSPoint(x: rect.maxX, y: rect.minY + 4))
                        edgePath.line(to: NSPoint(x: rect.maxX, y: rect.maxY - 4))
                    case .top:
                        edgePath.move(to: NSPoint(x: rect.minX + 4, y: rect.maxY))
                        edgePath.line(to: NSPoint(x: rect.maxX - 4, y: rect.maxY))
                    case .bottom:
                        edgePath.move(to: NSPoint(x: rect.minX + 4, y: rect.minY))
                        edgePath.line(to: NSPoint(x: rect.maxX - 4, y: rect.minY))
                    }
                    NSColor.white.withAlphaComponent(0.8).setStroke()
                    edgePath.lineWidth = 3
                    edgePath.stroke()
                }

                // Window name label
                let name = i < windowNames.count ? windowNames[i] : "Window \(i + 1)"
                let fontSize: CGFloat = min(14, rect.width / CGFloat(max(name.count, 1)) * 1.5)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.systemFont(ofSize: max(fontSize, 9), weight: .medium),
                    .foregroundColor: NSColor.white.withAlphaComponent(0.85),
                ]
                let labelSize = (name as NSString).size(withAttributes: attrs)
                if labelSize.width < rect.width - 8 {
                    let labelX = rect.midX - labelSize.width / 2
                    let labelY = rect.midY - labelSize.height / 2
                    (name as NSString).draw(at: NSPoint(x: labelX, y: labelY), withAttributes: attrs)
                }
            }
        }

        // Draw tile resize preview ghost
        if isDraggingTileEdge, let previewCell = tileResizePreviewCell, let (tileIdx, _) = activeTileResize {
            let previewRect = geo.rectForCell(previewCell)
            let previewPath = NSBezierPath(roundedRect: previewRect, xRadius: 8, yRadius: 8)
            let baseColor = cellColors[tileIdx % cellColors.count]
            baseColor.withAlphaComponent(0.25).setFill()
            previewPath.fill()
            NSColor.white.withAlphaComponent(0.7).setStroke()
            previewPath.lineWidth = 2
            previewPath.setLineDash([6, 3], count: 2, phase: 0)
            previewPath.stroke()
        }

        // Draw divider highlights — only between cells that touch this divider
        if let divider = hoveredDivider ?? activeDivider, let template = template {
            let isActive = activeDivider != nil
            let color = NSColor.white.withAlphaComponent(isActive ? 0.8 : 0.5)
            let lineWidth: CGFloat = isActive ? 3 : 2

            switch divider {
            case .column(let i):
                let cx = geo.colDividerX(i)
                // Find the vertical extent of cells that actually border this divider
                var minY = geo.previewRect.maxY
                var maxY = geo.previewRect.origin.y
                for cell in template.cells {
                    let leftEdge = cell.col + cell.colSpan - 1
                    let rightEdge = cell.col
                    if leftEdge == i || rightEdge == i + 1 {
                        let cellRect = geo.rectForCell(cell)
                        minY = min(minY, cellRect.minY)
                        maxY = max(maxY, cellRect.maxY)
                    }
                }
                if minY < maxY {
                    let path = NSBezierPath()
                    path.move(to: NSPoint(x: cx, y: minY + 4))
                    path.line(to: NSPoint(x: cx, y: maxY - 4))
                    color.setStroke()
                    path.lineWidth = lineWidth
                    path.setLineDash([6, 4], count: 2, phase: 0)
                    path.stroke()
                }

            case .row(let j):
                let cy = geo.rowDividerCenterY(j)
                // Find the horizontal extent of cells that actually border this divider
                var minX = geo.previewRect.maxX
                var maxX = geo.previewRect.origin.x
                for cell in template.cells {
                    let bottomEdge = cell.row + cell.rowSpan - 1
                    let topEdge = cell.row
                    if bottomEdge == j || topEdge == j + 1 {
                        let cellRect = geo.rectForCell(cell)
                        minX = min(minX, cellRect.minX)
                        maxX = max(maxX, cellRect.maxX)
                    }
                }
                if minX < maxX {
                    let path = NSBezierPath()
                    path.move(to: NSPoint(x: minX + 4, y: cy))
                    path.line(to: NSPoint(x: maxX - 4, y: cy))
                    color.setStroke()
                    path.lineWidth = lineWidth
                    path.setLineDash([6, 4], count: 2, phase: 0)
                    path.stroke()
                }
            }
        }
    }

    // MARK: - Mouse Events

    override func mouseMoved(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let geo = computeGeometry()

        let prevDivider = hoveredDivider
        let prevTile = hoveredTileIndex
        let prevEdge = hoveredTileEdge

        hoveredDivider = geo.dividerAt(point)
        hoveredTileEdge = nil

        if let div = hoveredDivider {
            hoveredTileIndex = nil
            switch div {
            case .column: NSCursor.resizeLeftRight.set()
            case .row: NSCursor.resizeUpDown.set()
            }
        } else if let template = template {
            // Check for tile edge first (resize), then center (swap)
            if let edge = geo.tileEdgeAt(point, template: template) {
                hoveredTileEdge = edge
                hoveredTileIndex = edge.0
                switch edge.1 {
                case .left, .right: NSCursor.resizeLeftRight.set()
                case .top, .bottom: NSCursor.resizeUpDown.set()
                }
            } else {
                hoveredTileIndex = geo.tileIndexAt(point, template: template)
                if hoveredTileIndex != nil {
                    NSCursor.openHand.set()
                } else {
                    NSCursor.arrow.set()
                }
            }
        } else {
            hoveredTileIndex = nil
            NSCursor.arrow.set()
        }

        let edgeChanged = (prevEdge?.0 != hoveredTileEdge?.0) || (prevEdge?.1 != hoveredTileEdge?.1)
        if hoveredDivider != prevDivider || hoveredTileIndex != prevTile || edgeChanged {
            needsDisplay = true
        }
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let geo = computeGeometry()

        // Priority: divider first, then tile edge, then tile center (swap)
        if let divider = geo.dividerAt(point) {
            activeDivider = divider
            isDraggingDivider = true
            dragStartPoint = point
            switch divider {
            case .column: NSCursor.resizeLeftRight.set()
            case .row: NSCursor.resizeUpDown.set()
            }
            needsDisplay = true
            return
        }

        if let template = template, let edge = geo.tileEdgeAt(point, template: template) {
            activeTileResize = edge
            isDraggingTileEdge = true
            switch edge.1 {
            case .left, .right: NSCursor.resizeLeftRight.set()
            case .top, .bottom: NSCursor.resizeUpDown.set()
            }
            needsDisplay = true
            return
        }

        if let template = template, let idx = geo.tileIndexAt(point, template: template) {
            dragSourceTileIndex = idx
            isDraggingTile = true
            NSCursor.closedHand.set()
            needsDisplay = true
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)

        if isDraggingDivider, let divider = activeDivider, let start = dragStartPoint {
            let delta = NSPoint(x: point.x - start.x, y: point.y - start.y)
            dragStartPoint = point

            let geo = computeGeometry()
            let usableW = geo.previewRect.width - geo.scaledGap * CGFloat(geo.gridCols + 1)
            let usableH = geo.previewRect.height - geo.scaledGap * CGFloat(geo.gridRows + 1)
            let minProp: CGFloat = 0.04

            switch divider {
            case .column(let i):
                let propDelta = delta.x / usableW
                let newLeft = colProportions[i] + propDelta
                let newRight = colProportions[i + 1] - propDelta
                if newLeft >= minProp && newRight >= minProp {
                    colProportions[i] = newLeft
                    colProportions[i + 1] = newRight
                }

            case .row(let j):
                // In NS coords, dragging up (positive delta.y) should shrink row j
                let propDelta = -delta.y / usableH
                let newTop = rowProportions[j] + propDelta
                let newBottom = rowProportions[j + 1] - propDelta
                if newTop >= minProp && newBottom >= minProp {
                    rowProportions[j] = newTop
                    rowProportions[j + 1] = newBottom
                }
            }

            needsDisplay = true
            return
        }

        if isDraggingTileEdge, let (tileIdx, edge) = activeTileResize, let template = template {
            let geo = computeGeometry()
            let cell = template.cells[tileIdx]
            var newCol = cell.col, newRow = cell.row
            var newColSpan = cell.colSpan, newRowSpan = cell.rowSpan

            switch edge {
            case .left:
                if let targetCol = geo.gridColAt(point.x), targetCol < cell.col + cell.colSpan {
                    newCol = targetCol; newColSpan = cell.col + cell.colSpan - targetCol
                }
            case .right:
                if let targetCol = geo.gridColAt(point.x), targetCol >= cell.col {
                    newColSpan = targetCol - cell.col + 1
                }
            case .top:
                if let targetRow = geo.gridRowAt(point.y), targetRow < cell.row + cell.rowSpan {
                    newRow = targetRow; newRowSpan = cell.row + cell.rowSpan - targetRow
                }
            case .bottom:
                if let targetRow = geo.gridRowAt(point.y), targetRow >= cell.row {
                    newRowSpan = targetRow - cell.row + 1
                }
            }

            if newColSpan >= 1 && newRowSpan >= 1 &&
                newCol >= 0 && newCol + newColSpan <= LayoutTemplate.gridCols &&
                newRow >= 0 && newRow + newRowSpan <= LayoutTemplate.gridRows {
                let candidate = LayoutTemplate.CellSpec(col: newCol, row: newRow, colSpan: newColSpan, rowSpan: newRowSpan)
                var hasOverlap = false
                for (j, other) in template.cells.enumerated() where j != tileIdx {
                    if cellsOverlap(candidate, other) { hasOverlap = true; break }
                }
                tileResizePreviewCell = hasOverlap ? nil : candidate
            } else {
                tileResizePreviewCell = nil
            }
            needsDisplay = true
            return
        }

        if isDraggingTile, let template = template, let sourceIdx = dragSourceTileIndex {
            let geo = computeGeometry()
            let targetIdx = geo.tileIndexAt(point, template: template)
            let newTarget = (targetIdx != sourceIdx) ? targetIdx : nil

            if newTarget != dragTargetTileIndex {
                let prevTarget = dragTargetTileIndex
                dragTargetTileIndex = newTarget

                // Animate previous target back to its own position
                if let prev = prevTarget {
                    animateTileTo(prev, targetRect: geo.rectForCell(template.cells[prev]))
                }

                // Animate new target to source's position (preview swap)
                if let newT = newTarget {
                    animateTileTo(newT, targetRect: geo.rectForCell(template.cells[sourceIdx]))
                }
            }
            needsDisplay = true
        }
    }

    override func mouseUp(with event: NSEvent) {
        if isDraggingDivider {
            isDraggingDivider = false
            activeDivider = nil
            onProportionsChanged?(colProportions, rowProportions)
            needsDisplay = true
        }

        if isDraggingTileEdge, let (tileIdx, _) = activeTileResize, let template = template {
            // Apply the preview cell if we have a valid one
            if let previewCell = tileResizePreviewCell {
                var cells = template.cells
                cells[tileIdx] = previewCell
                let newTemplate = LayoutTemplate(name: template.name, windowCount: template.windowCount, cells: cells)
                self.template = newTemplate
                onTemplateChanged?(newTemplate)
            }

            isDraggingTileEdge = false
            activeTileResize = nil
            tileResizePreviewCell = nil
            needsDisplay = true
            return
        }

        if isDraggingTile {
            if let source = dragSourceTileIndex, let target = dragTargetTileIndex {
                // Commit the swap — callback will snap tiles to final state
                onTileSwapped?(source, target)
            } else if let template = template {
                // No valid swap — animate any displaced tile back to its original position
                let geo = computeGeometry()
                for (i, cell) in template.cells.enumerated() {
                    let naturalRect = geo.rectForCell(cell)
                    if let current = animatedTileRects[i],
                       abs(current.origin.x - naturalRect.origin.x) > 1 ||
                       abs(current.origin.y - naturalRect.origin.y) > 1 {
                        animateTileTo(i, targetRect: naturalRect)
                    }
                }
            }

            isDraggingTile = false
            dragSourceTileIndex = nil
            dragTargetTileIndex = nil
            NSCursor.arrow.set()
            needsDisplay = true
            return
        }

        isDraggingTileEdge = false
        activeTileResize = nil
        NSCursor.arrow.set()
        needsDisplay = true
    }

    /// Check if two cell specs overlap in the grid.
    private func cellsOverlap(_ a: LayoutTemplate.CellSpec, _ b: LayoutTemplate.CellSpec) -> Bool {
        let aRight = a.col + a.colSpan
        let aBottom = a.row + a.rowSpan
        let bRight = b.col + b.colSpan
        let bBottom = b.row + b.rowSpan
        return a.col < bRight && aRight > b.col && a.row < bBottom && aBottom > b.row
    }

    override func mouseExited(with event: NSEvent) {
        hoveredDivider = nil
        hoveredTileIndex = nil
        NSCursor.arrow.set()
        needsDisplay = true
    }
}

// MARK: - Floating Pill Toast (edit mode controls)

class EditPillWindow: NSWindow {

    var onLayoutSelected: ((LayoutTemplate) -> Void)?
    var onGapChanged: ((Int) -> Void)?
    var onReset: (() -> Void)?
    var onCancel: (() -> Void)?
    var onSave: (() -> Void)?

    private var windowCount: Int = 0
    private let pillHeight: CGFloat = 44
    private let pillPadding: CGFloat = 6
    private let sectionSpacing: CGFloat = 2

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 44),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.level = NSWindow.Level(Int(CGWindowLevelForKey(.maximumWindow)))
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.collectionBehavior = [.canJoinAllSpaces, .stationary]
    }

    override var canBecomeKey: Bool { true }

    /// The screen to position the pill on. Set by InteractiveEditController.
    var targetScreen: NSScreen?

    func configure(windowCount: Int, currentGap: Int, currentLayoutName: String?) {
        self.windowCount = windowCount

        guard let contentView = self.contentView else { return }
        contentView.subviews.forEach { $0.removeFromSuperview() }

        // Background pill with translucent material
        let pill = NSVisualEffectView(frame: contentView.bounds)
        pill.material = .popover
        pill.state = .active
        pill.blendingMode = .behindWindow
        pill.wantsLayer = true
        pill.layer?.cornerRadius = 12
        pill.layer?.masksToBounds = true
        pill.layer?.borderWidth = 0.5
        pill.layer?.borderColor = NSColor.white.withAlphaComponent(0.15).cgColor
        pill.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(pill)

        NSLayoutConstraint.activate([
            pill.topAnchor.constraint(equalTo: contentView.topAnchor),
            pill.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            pill.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            pill.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
        ])

        // Main horizontal stack — symmetric padding
        let mainStack = NSStackView()
        mainStack.orientation = .horizontal
        mainStack.spacing = sectionSpacing
        mainStack.alignment = .centerY
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        pill.addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: pill.topAnchor, constant: pillPadding),
            mainStack.bottomAnchor.constraint(equalTo: pill.bottomAnchor, constant: -pillPadding),
            mainStack.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: pillPadding),
            mainStack.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -pillPadding),
        ])

        // --- Section 1: Layout templates ---
        let layoutStack = NSStackView()
        layoutStack.orientation = .horizontal
        layoutStack.spacing = 2
        layoutStack.alignment = .centerY

        let templates = LayoutTemplates.templates(for: windowCount)
        for template in templates {
            let btn = NSButton(frame: .zero)
            btn.image = LayoutIconRenderer.icon(for: template, size: NSSize(width: 32, height: 20))
            btn.imagePosition = .imageOnly
            btn.isBordered = false
            btn.wantsLayer = true
            btn.layer?.cornerRadius = 5

            if template.name == currentLayoutName {
                btn.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.25).cgColor
            } else {
                btn.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.04).cgColor
            }

            btn.target = self
            btn.action = #selector(layoutButtonClicked(_:))
            btn.tag = templates.firstIndex(of: template) ?? 0

            btn.widthAnchor.constraint(equalToConstant: 34).isActive = true
            btn.heightAnchor.constraint(equalToConstant: 24).isActive = true
            layoutStack.addArrangedSubview(btn)
        }

        mainStack.addArrangedSubview(makeSection(content: layoutStack))

        // --- Section 2: Gap stepper ---
        let gapStack = NSStackView()
        gapStack.orientation = .horizontal
        gapStack.spacing = 2
        gapStack.alignment = .centerY

        let gapLabel = NSTextField(labelWithString: "Gap")
        gapLabel.font = .systemFont(ofSize: 10, weight: .medium)
        gapLabel.textColor = .tertiaryLabelColor
        gapStack.addArrangedSubview(gapLabel)

        let minus = makeCompactButton(title: "\u{2212}", action: #selector(decreaseGap))
        gapStack.addArrangedSubview(minus)

        let gapValue = NSTextField(labelWithString: "\(currentGap)")
        gapValue.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        gapValue.textColor = .secondaryLabelColor
        gapValue.alignment = .center
        gapValue.widthAnchor.constraint(equalToConstant: 20).isActive = true
        gapStack.addArrangedSubview(gapValue)

        let plus = makeCompactButton(title: "+", action: #selector(increaseGap))
        gapStack.addArrangedSubview(plus)

        mainStack.addArrangedSubview(makeSection(content: gapStack))

        // --- Section 3: Actions ---
        let actionStack = NSStackView()
        actionStack.orientation = .horizontal
        actionStack.spacing = 4
        actionStack.alignment = .centerY

        let reset = makePillButton(title: "Reset", action: #selector(resetAction))
        actionStack.addArrangedSubview(reset)

        let cancel = makePillButton(title: "Cancel", action: #selector(cancelAction))
        actionStack.addArrangedSubview(cancel)

        let done = makePillButton(title: "Done", action: #selector(saveAction), isAccent: true)
        done.keyEquivalent = "\r"
        actionStack.addArrangedSubview(done)

        mainStack.addArrangedSubview(makeSection(content: actionStack))

        // Size to fit content exactly
        let fittingWidth = mainStack.fittingSize.width + pillPadding * 2
        self.setContentSize(NSSize(width: fittingWidth, height: pillHeight))

        // Position at top-center of the target screen (or main)
        let screen = targetScreen ?? NSScreen.main
        if let screen = screen {
            let x = screen.frame.midX - fittingWidth / 2
            let y = screen.frame.maxY - 64
            self.setFrameOrigin(NSPoint(x: x, y: y))
        }
    }

    /// Wraps content in a subtle rounded section container.
    private func makeSection(content: NSView) -> NSView {
        let container = NSView()
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.05).cgColor
        container.layer?.cornerRadius = 7
        content.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(content)
        container.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: container.topAnchor, constant: 4),
            content.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -4),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 5),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -5),
        ])
        return container
    }

    /// Small +/- button for gap stepper.
    private func makeCompactButton(title: String, action: Selector) -> NSButton {
        let btn = NSButton(title: title, target: self, action: action)
        btn.isBordered = false
        btn.wantsLayer = true
        btn.layer?.cornerRadius = 4
        btn.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.06).cgColor
        btn.font = .systemFont(ofSize: 12, weight: .medium)
        btn.contentTintColor = .secondaryLabelColor
        btn.widthAnchor.constraint(equalToConstant: 22).isActive = true
        btn.heightAnchor.constraint(equalToConstant: 22).isActive = true
        return btn
    }

    /// Action button (Reset, Cancel, Done).
    private func makePillButton(title: String, action: Selector, isAccent: Bool = false) -> NSButton {
        let btn = NSButton(title: title, target: self, action: action)
        btn.isBordered = false
        btn.wantsLayer = true
        btn.layer?.cornerRadius = 5
        btn.font = .systemFont(ofSize: 11, weight: isAccent ? .semibold : .regular)

        if isAccent {
            btn.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.7).cgColor
            btn.contentTintColor = .white
        } else {
            btn.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.08).cgColor
            btn.contentTintColor = .labelColor
        }

        btn.heightAnchor.constraint(equalToConstant: 24).isActive = true
        return btn
    }

    private var gapSteps = [0, 4, 8, 12, 16, 20, 24, 32]

    @objc private func layoutButtonClicked(_ sender: NSButton) {
        let templates = LayoutTemplates.templates(for: windowCount)
        guard sender.tag < templates.count else { return }
        onLayoutSelected?(templates[sender.tag])
    }

    @objc private func decreaseGap() {
        let current = Preferences.shared.gapSize
        guard let idx = gapSteps.lastIndex(where: { $0 < current }) else { return }
        onGapChanged?(gapSteps[idx])
    }

    @objc private func increaseGap() {
        let current = Preferences.shared.gapSize
        guard let idx = gapSteps.firstIndex(where: { $0 > current }) else { return }
        onGapChanged?(gapSteps[idx])
    }

    @objc private func resetAction() { onReset?() }
    @objc private func cancelAction() { onCancel?() }
    @objc private func saveAction() { onSave?() }
}
