import Cocoa

// MARK: - Layout Templates (4-row x 6-column bento grid)

/// A named layout template on a 4x6 grid.
/// Each cell spec defines which grid cells a window spans.
struct LayoutTemplate: Equatable {
    let name: String
    let windowCount: Int
    let cells: [CellSpec]

    /// A window's placement on the 4x6 grid.
    struct CellSpec: Equatable {
        let col: Int       // Starting column (0-5)
        let row: Int       // Starting row (0-3)
        let colSpan: Int   // Number of columns to span (1-6)
        let rowSpan: Int   // Number of rows to span (1-4)
    }

    static let gridCols = 6
    static let gridRows = 4
}

/// Generates an NSImage icon representing a layout template.
struct LayoutIconRenderer {
    static func icon(for template: LayoutTemplate, size: NSSize = NSSize(width: 36, height: 24)) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()

        let gap: CGFloat = 1.5
        let cellW = (size.width - gap * CGFloat(LayoutTemplate.gridCols + 1)) / CGFloat(LayoutTemplate.gridCols)
        let cellH = (size.height - gap * CGFloat(LayoutTemplate.gridRows + 1)) / CGFloat(LayoutTemplate.gridRows)

        // Draw each window cell
        for (i, cell) in template.cells.enumerated() {
            let x = gap + CGFloat(cell.col) * (cellW + gap)
            let y = size.height - gap - CGFloat(cell.row + cell.rowSpan) * (cellH + gap) + gap
            let w = CGFloat(cell.colSpan) * cellW + CGFloat(cell.colSpan - 1) * gap
            let h = CGFloat(cell.rowSpan) * cellH + CGFloat(cell.rowSpan - 1) * gap

            let rect = NSRect(x: x, y: y, width: w, height: h)
            let path = NSBezierPath(roundedRect: rect, xRadius: 1.5, yRadius: 1.5)

            // Alternate colors for visual distinction
            let colors: [NSColor] = [
                .systemBlue, .systemIndigo, .systemTeal,
                .systemOrange, .systemPink, .systemPurple,
                .systemGreen, .systemYellow, .systemCyan
            ]
            let color = colors[i % colors.count].withAlphaComponent(0.55)
            color.setFill()
            path.fill()

            // Light border
            NSColor.labelColor.withAlphaComponent(0.15).setStroke()
            path.lineWidth = 0.5
            path.stroke()
        }

        image.unlockFocus()
        image.isTemplate = false
        return image
    }
}

// MARK: - Template Library

struct LayoutTemplates {

    // ── 2 Windows (5 options) ────────────────────────────────

    static let twoEqual = LayoutTemplate(
        name: "Equal Split", windowCount: 2,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 4),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 4),
        ])

    static let twoLeftWide = LayoutTemplate(
        name: "Left Wide", windowCount: 2,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 4),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 4),
        ])

    static let twoRightWide = LayoutTemplate(
        name: "Right Wide", windowCount: 2,
        cells: [
            .init(col: 0, row: 0, colSpan: 2, rowSpan: 4),
            .init(col: 2, row: 0, colSpan: 4, rowSpan: 4),
        ])

    static let twoTopBottom = LayoutTemplate(
        name: "Top / Bottom", windowCount: 2,
        cells: [
            .init(col: 0, row: 0, colSpan: 6, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 6, rowSpan: 2),
        ])

    static let twoTopWide = LayoutTemplate(
        name: "Top Wide", windowCount: 2,
        cells: [
            .init(col: 0, row: 0, colSpan: 6, rowSpan: 3),
            .init(col: 0, row: 3, colSpan: 6, rowSpan: 1),
        ])

    // ── 3 Windows (6 options) ────────────────────────────────

    static let threeLeftStack = LayoutTemplate(
        name: "1 Large + 2 Right", windowCount: 3,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 4),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 2, colSpan: 2, rowSpan: 2),
        ])

    static let threeRightStack = LayoutTemplate(
        name: "2 Left + 1 Large", windowCount: 3,
        cells: [
            .init(col: 0, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 0, colSpan: 4, rowSpan: 4),
        ])

    static let threeColumns = LayoutTemplate(
        name: "Three Columns", windowCount: 3,
        cells: [
            .init(col: 0, row: 0, colSpan: 2, rowSpan: 4),
            .init(col: 2, row: 0, colSpan: 2, rowSpan: 4),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 4),
        ])

    static let threeTopWide = LayoutTemplate(
        name: "1 Top + 2 Bottom", windowCount: 3,
        cells: [
            .init(col: 0, row: 0, colSpan: 6, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 2, colSpan: 3, rowSpan: 2),
        ])

    static let threeBottomWide = LayoutTemplate(
        name: "2 Top + 1 Bottom", windowCount: 3,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 6, rowSpan: 2),
        ])

    static let threeCenter = LayoutTemplate(
        name: "Center Focus", windowCount: 3,
        cells: [
            .init(col: 0, row: 0, colSpan: 1, rowSpan: 4),
            .init(col: 1, row: 0, colSpan: 4, rowSpan: 4),
            .init(col: 5, row: 0, colSpan: 1, rowSpan: 4),
        ])

    // ── 4 Windows (6 options) ────────────────────────────────

    static let fourGrid = LayoutTemplate(
        name: "2x2 Grid", windowCount: 4,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 2, colSpan: 3, rowSpan: 2),
        ])

    static let fourLeftStack3 = LayoutTemplate(
        name: "1 Large + 3 Stack", windowCount: 4,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 4),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 1),
            .init(col: 4, row: 1, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 3, colSpan: 2, rowSpan: 1),
        ])

    static let fourTopBottomPairs = LayoutTemplate(
        name: "Diagonal Bento", windowCount: 4,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 2),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 2, colSpan: 4, rowSpan: 2),
        ])

    static let fourTallBento = LayoutTemplate(
        name: "Tall Bento", windowCount: 4,
        cells: [
            .init(col: 0, row: 0, colSpan: 2, rowSpan: 3),
            .init(col: 2, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 4),
            .init(col: 0, row: 3, colSpan: 4, rowSpan: 1),
        ])

    static let fourFourColumns = LayoutTemplate(
        name: "Four Columns", windowCount: 4,
        cells: [
            .init(col: 0, row: 0, colSpan: 2, rowSpan: 4),
            .init(col: 2, row: 0, colSpan: 1, rowSpan: 4),
            .init(col: 3, row: 0, colSpan: 1, rowSpan: 4),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 4),
        ])

    static let fourCenterSplit = LayoutTemplate(
        name: "Center Split", windowCount: 4,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 3),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 3),
            .init(col: 0, row: 3, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 3, colSpan: 3, rowSpan: 1),
        ])

    // ── 5 Windows (6 options) ────────────────────────────────

    static let fiveBento = LayoutTemplate(
        name: "Bento", windowCount: 5,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 2),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 2, colSpan: 2, rowSpan: 2),
        ])

    static let fiveTopTwoBottom3 = LayoutTemplate(
        name: "2 Top + 3 Bottom", windowCount: 5,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 2, colSpan: 2, rowSpan: 2),
        ])

    static let fiveLeftRight = LayoutTemplate(
        name: "1 Large + 4 Grid", windowCount: 5,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 4),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 1, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 2, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 3, colSpan: 3, rowSpan: 1),
        ])

    static let fiveMosaic = LayoutTemplate(
        name: "Mosaic", windowCount: 5,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 3),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 2, colSpan: 3, rowSpan: 2),
            .init(col: 0, row: 3, colSpan: 2, rowSpan: 1),
            .init(col: 2, row: 3, colSpan: 1, rowSpan: 1),
        ])

    static let fiveThreeTop2Bottom = LayoutTemplate(
        name: "3 Top + 2 Bottom", windowCount: 5,
        cells: [
            .init(col: 0, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 2, colSpan: 3, rowSpan: 2),
        ])

    static let fiveTShape = LayoutTemplate(
        name: "T-Shape", windowCount: 5,
        cells: [
            .init(col: 0, row: 0, colSpan: 6, rowSpan: 1),
            .init(col: 0, row: 1, colSpan: 3, rowSpan: 3),
            .init(col: 3, row: 1, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 2, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 3, colSpan: 3, rowSpan: 1),
        ])

    // ── 6 Windows (5 options) ────────────────────────────────

    static let sixGrid = LayoutTemplate(
        name: "2x3 Grid", windowCount: 6,
        cells: [
            .init(col: 0, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 2),
            .init(col: 0, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 2, colSpan: 2, rowSpan: 2),
        ])

    static let sixBento = LayoutTemplate(
        name: "Bento", windowCount: 6,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 2),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 1),
            .init(col: 4, row: 1, colSpan: 2, rowSpan: 1),
            .init(col: 0, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 4, row: 2, colSpan: 2, rowSpan: 2),
        ])

    static let sixLeftRight = LayoutTemplate(
        name: "1 Large + 5 Stack", windowCount: 6,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 4),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 1),
            .init(col: 4, row: 1, colSpan: 2, rowSpan: 1),
            .init(col: 4, row: 2, colSpan: 2, rowSpan: 1),
            .init(col: 4, row: 3, colSpan: 1, rowSpan: 1),
            .init(col: 5, row: 3, colSpan: 1, rowSpan: 1),
        ])

    static let sixThreeRows = LayoutTemplate(
        name: "3 Rows of 2", windowCount: 6,
        cells: [
            .init(col: 0, row: 0, colSpan: 4, rowSpan: 1),
            .init(col: 4, row: 0, colSpan: 2, rowSpan: 1),
            .init(col: 0, row: 1, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 1, colSpan: 4, rowSpan: 2),
            .init(col: 0, row: 3, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 3, colSpan: 3, rowSpan: 1),
        ])

    static let sixMosaic = LayoutTemplate(
        name: "Mosaic", windowCount: 6,
        cells: [
            .init(col: 0, row: 0, colSpan: 3, rowSpan: 2),
            .init(col: 3, row: 0, colSpan: 3, rowSpan: 1),
            .init(col: 3, row: 1, colSpan: 1, rowSpan: 1),
            .init(col: 4, row: 1, colSpan: 2, rowSpan: 1),
            .init(col: 0, row: 2, colSpan: 2, rowSpan: 2),
            .init(col: 2, row: 2, colSpan: 4, rowSpan: 2),
        ])

    // ── 7+ Dynamic ───────────────────────────────────────────

    static func dynamicGrid(for n: Int) -> LayoutTemplate {
        guard n > 0 else {
            return LayoutTemplate(name: "Empty", windowCount: 0, cells: [])
        }
        // Use a grid that fills 4 rows, compute cols per row
        let cols = Int(ceil(Double(n) / 4.0))
        let rows = Int(ceil(Double(n) / Double(cols)))
        let gridCols = 6
        let gridRows = 4

        var cells: [LayoutTemplate.CellSpec] = []
        for i in 0..<n {
            let r = i / cols
            let c = i % cols
            let windowsInRow = (r == rows - 1) ? n - r * cols : cols
            let cellColSpan = gridCols / windowsInRow
            let cellRowSpan = gridRows / rows
            let startCol = c * cellColSpan
            let startRow = r * cellRowSpan

            cells.append(.init(col: startCol, row: startRow, colSpan: cellColSpan, rowSpan: cellRowSpan))
        }

        return LayoutTemplate(name: "\(n) Windows", windowCount: n, cells: cells)
    }

    // ── Template registry ────────────────────────────────────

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
    func computeLayout(
        windows: [ManagedWindow],
        screenFrame: CGRect,
        gapSize: CGFloat,
        template: LayoutTemplate? = nil
    ) -> BentoLayout {
        guard !windows.isEmpty else {
            return BentoLayout(
                screenFrame: screenFrame, gapSize: gapSize, assignments: [],
                grid: GridSpec(rows: 0, cols: 0), columnWidths: [], rowHeights: []
            )
        }

        let tmpl = template ?? LayoutTemplates.defaultTemplate(for: windows.count)
        let cgFrame = convertScreenFrame(screenFrame)

        // Sort windows: large apps first so they get the bigger cells
        let sorted = windows.sorted { $0.appCategory.rawValue > $1.appCategory.rawValue }

        // Compute grid cell dimensions
        let totalGapH = gapSize * CGFloat(LayoutTemplate.gridCols + 1)
        let totalGapV = gapSize * CGFloat(LayoutTemplate.gridRows + 1)
        let unitW = (cgFrame.width - totalGapH) / CGFloat(LayoutTemplate.gridCols)
        let unitH = (cgFrame.height - totalGapV) / CGFloat(LayoutTemplate.gridRows)

        var assignments: [WindowAssignment] = []

        for (i, window) in sorted.enumerated() {
            guard i < tmpl.cells.count else { break }
            let cell = tmpl.cells[i]

            let x = cgFrame.origin.x + gapSize + CGFloat(cell.col) * (unitW + gapSize)
            let y = cgFrame.origin.y + gapSize + CGFloat(cell.row) * (unitH + gapSize)
            let w = CGFloat(cell.colSpan) * unitW + CGFloat(cell.colSpan - 1) * gapSize
            let h = CGFloat(cell.rowSpan) * unitH + CGFloat(cell.rowSpan - 1) * gapSize

            let frame = CGRect(x: x, y: y, width: w, height: h)
            assignments.append(WindowAssignment(window: window, frame: frame, row: cell.row, col: cell.col))
        }

        // Derive grid info for the BentoLayout struct
        let colWidths = (0..<LayoutTemplate.gridCols).map { _ in unitW }
        let rowHeights = (0..<LayoutTemplate.gridRows).map { _ in unitH }

        return BentoLayout(
            screenFrame: screenFrame, gapSize: gapSize, assignments: assignments,
            grid: GridSpec(rows: LayoutTemplate.gridRows, cols: LayoutTemplate.gridCols),
            columnWidths: colWidths, rowHeights: rowHeights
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
