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
//
// Design principles:
// - No cell should be too wide/short or too tall/narrow (min ~3 cols × 3 rows)
// - Layouts use staggered column/row breaks for dynamic, non-uniform grids
// - Column splits in one row intentionally differ from the next row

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
    // Equal horizontal split (was 5/3 — the 3-row strip was too short)
    static let twoTopBottom = LayoutTemplate(name: "Top / Bottom", windowCount: 2, cells: [
        .init(col: 0, row: 0, colSpan: 12, rowSpan: 4),
        .init(col: 0, row: 4, colSpan: 12, rowSpan: 4),
    ])
    // Slightly asymmetric vertical split (was full-width 3-row strip — unusable)
    static let twoTopWide = LayoutTemplate(name: "Golden Split", windowCount: 2, cells: [
        .init(col: 0, row: 0, colSpan: 7, rowSpan: 8),
        .init(col: 7, row: 0, colSpan: 5, rowSpan: 8),
    ])

    // ── 3 Windows (6 options) ─────────────────────────────

    // Even right-side split (was 5/3 — now balanced 4/4)
    static let threeLeftStack = LayoutTemplate(name: "1 Large + 2 Right", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 8, row: 4, colSpan: 4, rowSpan: 4),
    ])
    // Even left-side split (was 5/3 — now balanced 4/4)
    static let threeRightStack = LayoutTemplate(name: "2 Left + 1 Large", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 0, row: 4, colSpan: 4, rowSpan: 4),
        .init(col: 4, row: 0, colSpan: 8, rowSpan: 8),
    ])
    static let threeColumns = LayoutTemplate(name: "Three Columns", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 8),
        .init(col: 4, row: 0, colSpan: 4, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 8),
    ])
    // Staggered bottom: unequal widths 7/5 instead of even 6/6
    static let threeTopWide = LayoutTemplate(name: "1 Top + 2 Bottom", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 12, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 7, rowSpan: 3),
        .init(col: 7, row: 5, colSpan: 5, rowSpan: 3),
    ])
    // Staggered top: unequal widths 5/7 instead of even 6/6
    static let threeBottomWide = LayoutTemplate(name: "2 Top + 1 Bottom", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 5, rowSpan: 3),
        .init(col: 5, row: 0, colSpan: 7, rowSpan: 3),
        .init(col: 0, row: 3, colSpan: 12, rowSpan: 5),
    ])
    // Wider sidebars (was 2-col — too narrow at 320px; now 3-col = 480px)
    static let threeCenter = LayoutTemplate(name: "Center Focus", windowCount: 3, cells: [
        .init(col: 0, row: 0, colSpan: 3, rowSpan: 8),
        .init(col: 3, row: 0, colSpan: 6, rowSpan: 8),
        .init(col: 9, row: 0, colSpan: 3, rowSpan: 8),
    ])

    // ── 4 Windows (6 options) ─────────────────────────────

    // Staggered 2×2: column break shifts between rows (7/5 top, 5/7 bottom)
    static let fourGrid = LayoutTemplate(name: "Staggered Grid", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 7, rowSpan: 4),
        .init(col: 7, row: 0, colSpan: 5, rowSpan: 4),
        .init(col: 0, row: 4, colSpan: 5, rowSpan: 4),
        .init(col: 5, row: 4, colSpan: 7, rowSpan: 4),
    ])
    static let fourLeftStack3 = LayoutTemplate(name: "1 Large + 3 Stack", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 8),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 3, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 6, colSpan: 4, rowSpan: 2),
    ])
    // Staggered bottom: 5/7 instead of aligned 4/8
    static let fourTopBottomPairs = LayoutTemplate(name: "Diagonal Bento", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 5),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 5, rowSpan: 3),
        .init(col: 5, row: 5, colSpan: 7, rowSpan: 3),
    ])
    static let fourTallBento = LayoutTemplate(name: "Tall Bento", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 6, rowSpan: 5),
        .init(col: 6, row: 0, colSpan: 6, rowSpan: 3),
        .init(col: 0, row: 5, colSpan: 6, rowSpan: 3),
        .init(col: 6, row: 3, colSpan: 6, rowSpan: 5),
    ])
    // Pinwheel: staggered column breaks 7/5 top vs 5/7 bottom with unequal rows
    // (replaces Four Columns which had 2-col panels — too narrow)
    static let fourFourColumns = LayoutTemplate(name: "Pinwheel", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 7, rowSpan: 5),
        .init(col: 7, row: 0, colSpan: 5, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 5, rowSpan: 3),
        .init(col: 5, row: 5, colSpan: 7, rowSpan: 3),
    ])
    // Diagonal cascade: column breaks shift across rows (5/7 ↔ 7/5)
    // (replaces Center Split which had 2-row bottom cells — too short)
    static let fourCenterSplit = LayoutTemplate(name: "Cascade", windowCount: 4, cells: [
        .init(col: 0, row: 0, colSpan: 5, rowSpan: 5),
        .init(col: 5, row: 0, colSpan: 7, rowSpan: 3),
        .init(col: 5, row: 3, colSpan: 7, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 5, rowSpan: 3),
    ])

    // ── 5 Windows (6 options) ─────────────────────────────

    static let fiveBento = LayoutTemplate(name: "Bento", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 8, rowSpan: 5),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 5, colSpan: 4, rowSpan: 3),
    ])
    // Staggered: top row 7/5, bottom row 4/5/3 — no aligned column breaks
    static let fiveTopTwoBottom3 = LayoutTemplate(name: "2 Top + 3 Bottom", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 7, rowSpan: 5),
        .init(col: 7, row: 0, colSpan: 5, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 5, colSpan: 5, rowSpan: 3),
        .init(col: 9, row: 5, colSpan: 3, rowSpan: 3),
    ])
    // Staggered mosaic: large panel with offset secondary panels
    // (replaces 1 Large + 4 Stack which had a 1-row cell — unusable)
    static let fiveLeftRight = LayoutTemplate(name: "Mosaic Wide", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 7, rowSpan: 5),
        .init(col: 7, row: 0, colSpan: 5, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 4, row: 5, colSpan: 4, rowSpan: 3),
        .init(col: 8, row: 5, colSpan: 4, rowSpan: 3),
    ])
    // Staggered mosaic: column breaks shift at each row boundary
    // (replaces old Mosaic which had a 2×2 cell — too small)
    static let fiveMosaic = LayoutTemplate(name: "Mosaic", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 7, rowSpan: 5),
        .init(col: 7, row: 0, colSpan: 5, rowSpan: 3),
        .init(col: 7, row: 3, colSpan: 5, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 3, rowSpan: 3),
        .init(col: 3, row: 5, colSpan: 4, rowSpan: 3),
    ])
    // Staggered: top 5/4/3, bottom 7/5 — every break offset
    static let fiveThreeTop2Bottom = LayoutTemplate(name: "3 Top + 2 Bottom", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 5, rowSpan: 5),
        .init(col: 5, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 9, row: 0, colSpan: 3, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 7, rowSpan: 3),
        .init(col: 7, row: 5, colSpan: 5, rowSpan: 3),
    ])
    // Dynamic grid: 3 equal top + 2 staggered bottom
    // (replaces T-Shape which had 12×2 top bar and 6×1 cell — both unusable)
    static let fiveTShape = LayoutTemplate(name: "Dynamic Grid", windowCount: 5, cells: [
        .init(col: 0, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 4, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 8, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 0, row: 4, colSpan: 5, rowSpan: 4),
        .init(col: 5, row: 4, colSpan: 7, rowSpan: 4),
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
    // Staggered bento: top 5/4/3, bottom 3/5/4 — pinwheel offset
    // (replaces old Bento which had a 4×2 cell — too short)
    static let sixBento = LayoutTemplate(name: "Bento", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 5, rowSpan: 5),
        .init(col: 5, row: 0, colSpan: 4, rowSpan: 5),
        .init(col: 9, row: 0, colSpan: 3, rowSpan: 5),
        .init(col: 0, row: 5, colSpan: 3, rowSpan: 3),
        .init(col: 3, row: 5, colSpan: 5, rowSpan: 3),
        .init(col: 8, row: 5, colSpan: 4, rowSpan: 3),
    ])
    // Pinwheel: column breaks 5/4/3 top vs 3/5/4 bottom — all cells ≥ 3×4
    // (replaces 1 Large + 5 Stack which had 4×1 cells — unusable)
    static let sixLeftRight = LayoutTemplate(name: "Pinwheel", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 5, rowSpan: 4),
        .init(col: 5, row: 0, colSpan: 4, rowSpan: 4),
        .init(col: 9, row: 0, colSpan: 3, rowSpan: 4),
        .init(col: 0, row: 4, colSpan: 3, rowSpan: 4),
        .init(col: 3, row: 4, colSpan: 5, rowSpan: 4),
        .init(col: 8, row: 4, colSpan: 4, rowSpan: 4),
    ])
    // Staggered 3 rows: column breaks shift each row (7/5 → 5/7 → 5/7)
    static let sixThreeRows = LayoutTemplate(name: "3 Rows", windowCount: 6, cells: [
        .init(col: 0, row: 0, colSpan: 7, rowSpan: 3),
        .init(col: 7, row: 0, colSpan: 5, rowSpan: 3),
        .init(col: 0, row: 3, colSpan: 5, rowSpan: 3),
        .init(col: 5, row: 3, colSpan: 7, rowSpan: 3),
        .init(col: 0, row: 6, colSpan: 5, rowSpan: 2),
        .init(col: 5, row: 6, colSpan: 7, rowSpan: 2),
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
