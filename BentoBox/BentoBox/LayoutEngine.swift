import Cocoa

// MARK: - Layout Templates

/// A named layout template that defines how N windows are arranged.
struct LayoutTemplate: Equatable {
    let name: String           // Display name, e.g. "Side by Side"
    let icon: String           // ASCII art for the menu, e.g. "[ | ]"
    let windowCount: Int       // How many windows this template handles
    let cells: [CellSpec]      // Each window's cell placement

    struct CellSpec: Equatable {
        let x: CGFloat      // Fractional x position (0.0 - 1.0)
        let y: CGFloat      // Fractional y position (0.0 - 1.0)
        let width: CGFloat   // Fractional width (0.0 - 1.0)
        let height: CGFloat  // Fractional height (0.0 - 1.0)
    }
}

/// All available layout templates, grouped by window count.
struct LayoutTemplates {

    // MARK: - 1 Window

    static let fullscreen = LayoutTemplate(
        name: "Full Screen", icon: "[    ]", windowCount: 1,
        cells: [.init(x: 0, y: 0, width: 1, height: 1)]
    )

    // MARK: - 2 Windows

    static let sideBySide = LayoutTemplate(
        name: "Side by Side", icon: "[ | ]", windowCount: 2,
        cells: [
            .init(x: 0, y: 0, width: 0.5, height: 1),
            .init(x: 0.5, y: 0, width: 0.5, height: 1),
        ]
    )

    static let leftWide2 = LayoutTemplate(
        name: "Left Wide", icon: "[  | ]", windowCount: 2,
        cells: [
            .init(x: 0, y: 0, width: 0.65, height: 1),
            .init(x: 0.65, y: 0, width: 0.35, height: 1),
        ]
    )

    static let rightWide2 = LayoutTemplate(
        name: "Right Wide", icon: "[ |  ]", windowCount: 2,
        cells: [
            .init(x: 0, y: 0, width: 0.35, height: 1),
            .init(x: 0.35, y: 0, width: 0.65, height: 1),
        ]
    )

    static let topBottom2 = LayoutTemplate(
        name: "Top / Bottom", icon: "[-]", windowCount: 2,
        cells: [
            .init(x: 0, y: 0, width: 1, height: 0.5),
            .init(x: 0, y: 0.5, width: 1, height: 0.5),
        ]
    )

    // MARK: - 3 Windows

    static let threeColumns = LayoutTemplate(
        name: "Three Columns", icon: "[ | | ]", windowCount: 3,
        cells: [
            .init(x: 0, y: 0, width: 1.0/3, height: 1),
            .init(x: 1.0/3, y: 0, width: 1.0/3, height: 1),
            .init(x: 2.0/3, y: 0, width: 1.0/3, height: 1),
        ]
    )

    static let leftWideRight2 = LayoutTemplate(
        name: "1 Left + 2 Right", icon: "[  |:]", windowCount: 3,
        cells: [
            .init(x: 0, y: 0, width: 0.6, height: 1),
            .init(x: 0.6, y: 0, width: 0.4, height: 0.5),
            .init(x: 0.6, y: 0.5, width: 0.4, height: 0.5),
        ]
    )

    static let rightWideLeft2 = LayoutTemplate(
        name: "2 Left + 1 Right", icon: "[:|  ]", windowCount: 3,
        cells: [
            .init(x: 0, y: 0, width: 0.4, height: 0.5),
            .init(x: 0, y: 0.5, width: 0.4, height: 0.5),
            .init(x: 0.4, y: 0, width: 0.6, height: 1),
        ]
    )

    static let topWideBottom2 = LayoutTemplate(
        name: "1 Top + 2 Bottom", icon: "[--]\n[|]", windowCount: 3,
        cells: [
            .init(x: 0, y: 0, width: 1, height: 0.5),
            .init(x: 0, y: 0.5, width: 0.5, height: 0.5),
            .init(x: 0.5, y: 0.5, width: 0.5, height: 0.5),
        ]
    )

    // MARK: - 4 Windows

    static let grid2x2 = LayoutTemplate(
        name: "2x2 Grid", icon: "[:|:]", windowCount: 4,
        cells: [
            .init(x: 0, y: 0, width: 0.5, height: 0.5),
            .init(x: 0.5, y: 0, width: 0.5, height: 0.5),
            .init(x: 0, y: 0.5, width: 0.5, height: 0.5),
            .init(x: 0.5, y: 0.5, width: 0.5, height: 0.5),
        ]
    )

    static let leftWideRight3 = LayoutTemplate(
        name: "1 Left + 3 Right", icon: "[  |:]", windowCount: 4,
        cells: [
            .init(x: 0, y: 0, width: 0.55, height: 1),
            .init(x: 0.55, y: 0, width: 0.45, height: 1.0/3),
            .init(x: 0.55, y: 1.0/3, width: 0.45, height: 1.0/3),
            .init(x: 0.55, y: 2.0/3, width: 0.45, height: 1.0/3),
        ]
    )

    static let fourColumns = LayoutTemplate(
        name: "Four Columns", icon: "[ | | | ]", windowCount: 4,
        cells: [
            .init(x: 0, y: 0, width: 0.25, height: 1),
            .init(x: 0.25, y: 0, width: 0.25, height: 1),
            .init(x: 0.5, y: 0, width: 0.25, height: 1),
            .init(x: 0.75, y: 0, width: 0.25, height: 1),
        ]
    )

    static let topRow2BottomRow2 = LayoutTemplate(
        name: "Wide Top + 2 Bottom", icon: "[--]\n[|]", windowCount: 4,
        cells: [
            .init(x: 0, y: 0, width: 0.5, height: 0.5),
            .init(x: 0.5, y: 0, width: 0.5, height: 0.5),
            .init(x: 0, y: 0.5, width: 0.5, height: 0.5),
            .init(x: 0.5, y: 0.5, width: 0.5, height: 0.5),
        ]
    )

    // MARK: - 5 Windows

    static let top2Bottom3 = LayoutTemplate(
        name: "2 Top + 3 Bottom", icon: "[ | ]\n[|||]", windowCount: 5,
        cells: [
            .init(x: 0, y: 0, width: 0.5, height: 0.5),
            .init(x: 0.5, y: 0, width: 0.5, height: 0.5),
            .init(x: 0, y: 0.5, width: 1.0/3, height: 0.5),
            .init(x: 1.0/3, y: 0.5, width: 1.0/3, height: 0.5),
            .init(x: 2.0/3, y: 0.5, width: 1.0/3, height: 0.5),
        ]
    )

    static let top3Bottom2 = LayoutTemplate(
        name: "3 Top + 2 Bottom", icon: "[|||]\n[ | ]", windowCount: 5,
        cells: [
            .init(x: 0, y: 0, width: 1.0/3, height: 0.5),
            .init(x: 1.0/3, y: 0, width: 1.0/3, height: 0.5),
            .init(x: 2.0/3, y: 0, width: 1.0/3, height: 0.5),
            .init(x: 0, y: 0.5, width: 0.5, height: 0.5),
            .init(x: 0.5, y: 0.5, width: 0.5, height: 0.5),
        ]
    )

    static let leftWideRight4 = LayoutTemplate(
        name: "1 Left + 4 Right", icon: "[  |::]", windowCount: 5,
        cells: [
            .init(x: 0, y: 0, width: 0.5, height: 1),
            .init(x: 0.5, y: 0, width: 0.25, height: 0.5),
            .init(x: 0.75, y: 0, width: 0.25, height: 0.5),
            .init(x: 0.5, y: 0.5, width: 0.25, height: 0.5),
            .init(x: 0.75, y: 0.5, width: 0.25, height: 0.5),
        ]
    )

    // MARK: - 6+ Windows (dynamic grid fallback)

    static let grid2x3 = LayoutTemplate(
        name: "2x3 Grid", icon: "[:::]", windowCount: 6,
        cells: [
            .init(x: 0, y: 0, width: 1.0/3, height: 0.5),
            .init(x: 1.0/3, y: 0, width: 1.0/3, height: 0.5),
            .init(x: 2.0/3, y: 0, width: 1.0/3, height: 0.5),
            .init(x: 0, y: 0.5, width: 1.0/3, height: 0.5),
            .init(x: 1.0/3, y: 0.5, width: 1.0/3, height: 0.5),
            .init(x: 2.0/3, y: 0.5, width: 1.0/3, height: 0.5),
        ]
    )

    static let grid3x3 = LayoutTemplate(
        name: "3x3 Grid", icon: "[:::]", windowCount: 9,
        cells: (0..<3).flatMap { row in
            (0..<3).map { col in
                LayoutTemplate.CellSpec(
                    x: CGFloat(col) / 3, y: CGFloat(row) / 3,
                    width: 1.0/3, height: 1.0/3
                )
            }
        }
    )

    /// Get all template options for a given window count.
    static func templates(for windowCount: Int) -> [LayoutTemplate] {
        switch windowCount {
        case 1:
            return [fullscreen]
        case 2:
            return [sideBySide, leftWide2, rightWide2, topBottom2]
        case 3:
            return [leftWideRight2, rightWideLeft2, threeColumns, topWideBottom2]
        case 4:
            return [grid2x2, leftWideRight3, topRow2BottomRow2, fourColumns]
        case 5:
            return [top2Bottom3, top3Bottom2, leftWideRight4]
        case 6:
            return [grid2x3]
        default:
            return [dynamicGrid(for: windowCount)]
        }
    }

    /// Default template for a given window count.
    static func defaultTemplate(for windowCount: Int) -> LayoutTemplate {
        switch windowCount {
        case 1: return fullscreen
        case 2: return sideBySide
        case 3: return leftWideRight2
        case 4: return grid2x2
        case 5: return top2Bottom3
        case 6: return grid2x3
        default: return dynamicGrid(for: windowCount)
        }
    }

    /// Generate a dynamic grid for arbitrary window counts.
    static func dynamicGrid(for n: Int) -> LayoutTemplate {
        guard n > 0 else {
            return LayoutTemplate(name: "Empty", icon: "[ ]", windowCount: 0, cells: [])
        }
        let cols = Int(ceil(sqrt(Double(n))))
        let rows = Int(ceil(Double(n) / Double(cols)))

        var cells: [LayoutTemplate.CellSpec] = []
        for i in 0..<n {
            let row = i / cols
            let col = i % cols
            // For the last row, center windows if fewer than cols
            let windowsInRow = (row == rows - 1) ? n - row * cols : cols
            let cellWidth = 1.0 / CGFloat(windowsInRow)
            let colInRow = col  // col index within the row
            let xOffset: CGFloat
            if windowsInRow < cols {
                // Center the partial last row
                let totalWidth = CGFloat(windowsInRow) * cellWidth
                xOffset = (1.0 - totalWidth) / 2 + CGFloat(colInRow) * cellWidth
            } else {
                xOffset = CGFloat(col) * cellWidth
            }

            cells.append(.init(
                x: xOffset,
                y: CGFloat(row) / CGFloat(rows),
                width: cellWidth,
                height: 1.0 / CGFloat(rows)
            ))
        }

        return LayoutTemplate(
            name: "\(rows)x\(cols) Grid", icon: "[grid]", windowCount: n, cells: cells
        )
    }
}

// MARK: - Layout Engine

class LayoutEngine {

    /// Apply a layout template to windows on a screen.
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
        let adjustedFrame = convertScreenFrame(screenFrame)

        // Sort windows: large apps first so they get the bigger cells
        let sorted = windows.sorted { $0.appCategory.rawValue > $1.appCategory.rawValue }

        var assignments: [WindowAssignment] = []
        let usableWidth = adjustedFrame.width
        let usableHeight = adjustedFrame.height

        for (i, window) in sorted.enumerated() {
            guard i < tmpl.cells.count else { break }
            let cell = tmpl.cells[i]

            // Convert fractional coordinates to absolute coordinates with gaps
            let cellX = adjustedFrame.origin.x + gapSize + cell.x * (usableWidth - gapSize)
            let cellY = adjustedFrame.origin.y + gapSize + cell.y * (usableHeight - gapSize)
            let cellW = cell.width * (usableWidth - gapSize) - gapSize
            let cellH = cell.height * (usableHeight - gapSize) - gapSize

            let frame = CGRect(x: cellX, y: cellY, width: cellW, height: cellH)
            assignments.append(WindowAssignment(window: window, frame: frame, row: 0, col: i))
        }

        // Derive grid spec from template for overlay compatibility
        let grid = GridSpec(rows: 1, cols: sorted.count)
        let colWidths = assignments.map { $0.frame.width }
        let rowHeights = assignments.isEmpty ? [] : [assignments[0].frame.height]

        return BentoLayout(
            screenFrame: screenFrame, gapSize: gapSize, assignments: assignments,
            grid: grid, columnWidths: colWidths, rowHeights: rowHeights
        )
    }

    /// Convert NSScreen frame (origin at bottom-left) to CG coordinates (origin at top-left).
    private func convertScreenFrame(_ screenFrame: CGRect) -> CGRect {
        guard let mainScreen = NSScreen.screens.first else { return screenFrame }
        let mainHeight = mainScreen.frame.height
        let y = mainHeight - screenFrame.origin.y - screenFrame.height
        return CGRect(x: screenFrame.origin.x, y: y, width: screenFrame.width, height: screenFrame.height)
    }
}
