import Cocoa

// MARK: - Layout Templates (5-row x 6-column bento grid)

struct LayoutTemplate: Equatable {
    let name: String
    let windowCount: Int
    let cells: [CellSpec]

    struct CellSpec: Equatable {
        let col: Int
        let row: Int
        let colSpan: Int
        let rowSpan: Int
    }

    static let gridCols = 12
    static let gridRows = 8
}

/// Generates an NSImage icon representing a layout template.
struct LayoutIconRenderer {
    static func icon(for template: LayoutTemplate, size: NSSize = NSSize(width: 36, height: 24)) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()

        let gap: CGFloat = 1.0
        let cellW = (size.width - gap * CGFloat(LayoutTemplate.gridCols + 1)) / CGFloat(LayoutTemplate.gridCols)
        let cellH = (size.height - gap * CGFloat(LayoutTemplate.gridRows + 1)) / CGFloat(LayoutTemplate.gridRows)

        for (i, cell) in template.cells.enumerated() {
            let x = gap + CGFloat(cell.col) * (cellW + gap)
            let y = size.height - gap - CGFloat(cell.row + cell.rowSpan) * (cellH + gap) + gap
            let w = CGFloat(cell.colSpan) * cellW + CGFloat(cell.colSpan - 1) * gap
            let h = CGFloat(cell.rowSpan) * cellH + CGFloat(cell.rowSpan - 1) * gap

            let rect = NSRect(x: x, y: y, width: w, height: h)
            let path = NSBezierPath(roundedRect: rect, xRadius: 1.5, yRadius: 1.5)

            let colors: [NSColor] = [
                .systemBlue, .systemIndigo, .systemTeal,
                .systemOrange, .systemPink, .systemPurple,
                .systemGreen, .systemYellow, .systemCyan
            ]
            colors[i % colors.count].withAlphaComponent(0.55).setFill()
            path.fill()

            NSColor.labelColor.withAlphaComponent(0.15).setStroke()
            path.lineWidth = 0.5
            path.stroke()
        }

        image.unlockFocus()
        image.isTemplate = false
        return image
    }
}

// MARK: - Template Library (8x12 grid)

struct LayoutTemplates {

    // ── 2 Windows (5 options) ─────────────────────────────

    static let twoEqual = LayoutTemplate(name: "Equal Split", windowCount: 2, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 8),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 8),
    ])
    static let twoLeftWide = LayoutTemplate(name: "Left Wide", windowCount: 2, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 8),
    ])
    static let twoRightWide = LayoutTemplate(name: "Right Wide", windowCount: 2, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 8),
        .init(col: 4, row: 0, colSpan: 8, rowSpan: 8),
    ])
    static let twoTopBottom = LayoutTemplate(name: "Top / Bottom", windowCount: 2, cells: [
        .init(col: 0, row: 0, colSpan: 12, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 12, rowSpan: 3),
    ])
    static let twoTopWide = LayoutTemplate(name: "Bottom Wide", windowCount: 2, cells: [
        .init(col: 0, row: 0, colSpan: 12, rowSpan: 3),
        .init(col: 0, row: 3, colSpan: 12, rowSpan: 5),
    ])

    // ── 3 Windows (6 options) ─────────────────────────────

    static let threeLeftStack = LayoutTemplate(name: "1 Large + 2 Right", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 8, row: 5, colSpan: 4, rowSpan: 3),
    ])
    static let threeRightStack = LayoutTemplate(name: "2 Left + 1 Large", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 0, colSpan: 8, rowSpan: 8),
    ])
    static let threeColumns = LayoutTemplate(name: "Three Columns", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 8),
        .init(col: 4, row: 0, colSpan: 4, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 8),
    ])
    static let threeTopWide = LayoutTemplate(name: "1 Top + 2 Bottom", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 12, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 5, colSpan: 6, rowSpan: 3),
    ])
    static let threeBottomWide = LayoutTemplate(name: "2 Top + 1 Bottom", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 3),
        .init(col: 0, row: 3, colSpan: 12, rowSpan: 5),
    ])
    static let threeCenter = LayoutTemplate(name: "Center Focus", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 2, rowSpan: 8),
        .init(col: 2, row: 0, colSpan: 8, rowSpan: 8),
        .init(col: 10, row: 0, colSpan: 2, rowSpan: 8),
    ])

    // ── 4 Windows (6 options) ─────────────────────────────

    static let fourGrid = LayoutTemplate(name: "2x2 Grid", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 4),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 4),
        .init(col: 0, row: 4, colSpan: 6, rowSpan: 4),
        .init(col: 6, row: 4, colSpan: 6, rowSpan: 4),
    ])
    static let fourLeftStack3 = LayoutTemplate(name: "1 Large + 3 Stack", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 3, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 6, colSpan: 4, rowSpan: 2),
    ])
    static let fourTopBottomPairs = LayoutTemplate(name: "Diagonal Bento", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 5),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 5, colSpan: 8, rowSpan: 3),
    ])
    static let fourTallBento = LayoutTemplate(name: "Tall Bento", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 5),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 3),
        .init(col: 0, row: 5, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 3, colSpan: 6, rowSpan: 5),
    ])
    static let fourFourColumns = LayoutTemplate(name: "Four Columns", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 8),
        .init(col: 4, row: 0, colSpan: 2, rowSpan: 8),
        .init(col: 6, row: 0, colSpan: 2, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 8),
    ])
    static let fourCenterSplit = LayoutTemplate(name: "Center Split", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 6),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 6),
        .init(col: 0, row: 6, colSpan: 6, rowSpan: 2),
        .init(col: 6, row: 6, colSpan: 6, rowSpan: 2),
    ])

    // ── 5 Windows (6 options) ─────────────────────────────

    static let fiveBento = LayoutTemplate(name: "Bento", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 5),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 5, colSpan: 4, rowSpan: 3),
    ])
    static let fiveTopTwoBottom3 = LayoutTemplate(name: "2 Top + 3 Bottom", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 5),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 5, colSpan: 4, rowSpan: 3),
    ])
    static let fiveLeftRight = LayoutTemplate(name: "1 Large + 4 Stack", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 8),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 3, colSpan: 6, rowSpan: 2),
        .init(col: 6, row: 5, colSpan: 6, rowSpan: 2),
        .init(col: 6, row: 7, colSpan: 6, rowSpan: 1),
    ])
    static let fiveMosaic = LayoutTemplate(name: "Mosaic", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 6),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 3, colSpan: 6, rowSpan: 5),
        .init(col: 0, row: 6, colSpan: 4, rowSpan: 2),
        .init(col: 4, row: 6, colSpan: 2, rowSpan: 2),
    ])
    static let fiveThreeTop2Bottom = LayoutTemplate(name: "3 Top + 2 Bottom", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 4, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 5, colSpan: 6, rowSpan: 3),
    ])
    static let fiveTShape = LayoutTemplate(name: "T-Shape", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 12, rowSpan: 2),
        .init(col: 0, row: 2, colSpan: 6, rowSpan: 6),
        .init(col: 6, row: 2, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 5, colSpan: 6, rowSpan: 2),
        .init(col: 6, row: 7, colSpan: 6, rowSpan: 1),
    ])

    // ── 6 Windows (5 options) ─────────────────────────────

    static let sixGrid = LayoutTemplate(name: "2x3 Grid", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 4, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 0, row: 4, colSpan: 4, rowSpan: 4),
        .init(col: 4, row: 4, colSpan: 4, rowSpan: 4),
        .init(col: 8, row: 4, colSpan: 4, rowSpan: 4),
    ])
    static let sixBento = LayoutTemplate(name: "Bento", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 5),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 3, colSpan: 4, rowSpan: 2),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 5, colSpan: 4, rowSpan: 3),
    ])
    static let sixLeftRight = LayoutTemplate(name: "1 Large + 5 Stack", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 2),
        .init(col: 8, row: 2, colSpan: 4, rowSpan: 2),
        .init(col: 8, row: 4, colSpan: 4, rowSpan: 2),
        .init(col: 8, row: 6, colSpan: 4, rowSpan: 1),
        .init(col: 8, row: 7, colSpan: 4, rowSpan: 1),
    ])
    static let sixThreeRows = LayoutTemplate(name: "3 Rows", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 3),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 3),
        .init(col: 0, row: 3, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 3, colSpan: 8, rowSpan: 3),
        .init(col: 0, row: 6, colSpan: 6, rowSpan: 2),
        .init(col: 6, row: 6, colSpan: 6, rowSpan: 2),
    ])
    static let sixMosaic = LayoutTemplate(name: "Mosaic", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 4, row: 0, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 3),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 3, colSpan: 4, rowSpan: 5),
        .init(col: 8, row: 3, colSpan: 4, rowSpan: 5),
    ])

    // ── 7+ Dynamic ────────────────────────────────────────

    static func dynamicGrid(for n: Int) -> LayoutTemplate {
        guard n > 0 else {
            return LayoutTemplate(name: "Empty", windowCount: 0, cells: [])
        }
        let cols = Int(ceil(Double(n) / Double(LayoutTemplate.gridRows)))
        let rows = Int(ceil(Double(n) / Double(cols)))

        var cells: [LayoutTemplate.CellSpec] = []
        for i in 0..<n {
            let r = i / cols
            let c = i % cols
            let windowsInRow = (r == rows - 1) ? n - r * cols : cols
            let cellColSpan = LayoutTemplate.gridCols / windowsInRow
            let cellRowSpan = LayoutTemplate.gridRows / rows
            cells.append(.init(col: c * cellColSpan, row: r * cellRowSpan, colSpan: cellColSpan, rowSpan: cellRowSpan))
        }
        return LayoutTemplate(name: "\(n) Windows", windowCount: n, cells: cells)
    }

    // ── Template registry ─────────────────────────────────

    static func templates(for count: Int) -> [LayoutTemplate] {
        switch count {
        case 1: return [dynamicGrid(for: 1)]
        case 2: return [twoEqual, twoLeftWide, twoRightWide, twoTopBottom, twoTopWide]
        case 3: return [threeLeftStack, threeRightStack, threeColumns, threeTopWide, threeBottomWide, threeCenter]
        case 4: return [fourGrid, fourLeftStack3, fourTopBottomPairs, fourTallBento, fourFourColumns, fourCenterSplit]
        case 5: return [fiveBento, fiveTopTwoBottom3, fiveLeftRight, fiveMosaic, fiveThreeTop2Bottom, fiveTShape]
        case 6: return [sixGrid, sixBento, sixLeftRight, sixThreeRows, sixMosaic]
        default: return [dynamicGrid(for: count)]
        }
    }

    static func defaultTemplate(for count: Int) -> LayoutTemplate {
        switch count {
        case 1: return dynamicGrid(for: 1)
        case 2: return twoEqual
        case 3: return threeLeftStack
        case 4: return fourGrid
        case 5: return fiveBento
        case 6: return sixGrid
        default: return dynamicGrid(for: count)
        }
    }
}

// MARK: - Layout Engine

class LayoutEngine {

    /// Convert a template into absolute window frames for a screen.
    /// Supports optional custom column/row proportions for the grid editor.
    /// Convert a template into absolute window frames for a screen.
    /// Set `preserveOrder` to true when the caller manages window order (e.g., after tile swaps).
    func computeLayout(
        windows: [ManagedWindow],
        screenFrame: CGRect,
        gapSize: CGFloat,
        template: LayoutTemplate? = nil,
        colProportions: [CGFloat]? = nil,
        rowProportions: [CGFloat]? = nil,
        preserveOrder: Bool = false
    ) -> BentoLayout {
        guard !windows.isEmpty else {
            return BentoLayout(
                screenFrame: screenFrame, gapSize: gapSize, assignments: [],
                grid: GridSpec(rows: 0, cols: 0), columnWidths: [], rowHeights: []
            )
        }

        let tmpl = template ?? LayoutTemplates.defaultTemplate(for: windows.count)
        let cgFrame = convertScreenFrame(screenFrame)
        let sorted = preserveOrder ? windows : windows.sorted { $0.appCategory.rawValue > $1.appCategory.rawValue }

        let gridCols = LayoutTemplate.gridCols
        let gridRows = LayoutTemplate.gridRows
        let totalGapH = gapSize * CGFloat(gridCols + 1)
        let totalGapV = gapSize * CGFloat(gridRows + 1)
        let usableW = cgFrame.width - totalGapH
        let usableH = cgFrame.height - totalGapV

        // Column widths
        let colW: [CGFloat]
        if let props = colProportions, props.count == gridCols {
            colW = props.map { $0 * usableW }
        } else {
            colW = Array(repeating: usableW / CGFloat(gridCols), count: gridCols)
        }

        // Row heights
        let rowH: [CGFloat]
        if let props = rowProportions, props.count == gridRows {
            rowH = props.map { $0 * usableH }
        } else {
            rowH = Array(repeating: usableH / CGFloat(gridRows), count: gridRows)
        }

        // Compute column X positions
        var colX = [CGFloat]()
        var x = cgFrame.origin.x + gapSize
        for i in 0..<gridCols {
            colX.append(x)
            x += colW[i] + gapSize
        }

        // Compute row Y positions (top-down in CG coords)
        var rowY = [CGFloat]()
        var y = cgFrame.origin.y + gapSize
        for i in 0..<gridRows {
            rowY.append(y)
            y += rowH[i] + gapSize
        }

        var assignments: [WindowAssignment] = []
        for (i, window) in sorted.enumerated() {
            guard i < tmpl.cells.count else { break }
            let cell = tmpl.cells[i]

            let fx = colX[cell.col]
            let fy = rowY[cell.row]
            let fw = (cell.col..<cell.col + cell.colSpan).reduce(CGFloat(0)) { $0 + colW[$1] }
                + gapSize * CGFloat(cell.colSpan - 1)
            let fh = (cell.row..<cell.row + cell.rowSpan).reduce(CGFloat(0)) { $0 + rowH[$1] }
                + gapSize * CGFloat(cell.rowSpan - 1)

            let frame = CGRect(x: fx, y: fy, width: fw, height: fh)
            assignments.append(WindowAssignment(window: window, frame: frame, row: cell.row, col: cell.col))
        }

        return BentoLayout(
            screenFrame: screenFrame, gapSize: gapSize, assignments: assignments,
            grid: GridSpec(rows: gridRows, cols: gridCols),
            columnWidths: colW, rowHeights: rowH
        )
    }

    /// Convert NSScreen frame (bottom-left origin) to CG/AX coordinates (top-left origin).
    private func convertScreenFrame(_ screenFrame: CGRect) -> CGRect {
        guard let mainScreen = NSScreen.screens.first else { return screenFrame }
        let mainHeight = mainScreen.frame.height
        let y = mainHeight - screenFrame.origin.y - screenFrame.height
        return CGRect(x: screenFrame.origin.x, y: y, width: screenFrame.width, height: screenFrame.height)
    }
}
