import Cocoa

/// A window's assigned position in the bento grid.
struct WindowAssignment {
    let window: ManagedWindow
    let frame: CGRect
    let row: Int
    let col: Int
}

/// Grid dimensions.
struct GridSpec {
    let rows: Int
    let cols: Int
}

/// Complete layout state for one screen.
struct BentoLayout {
    let screenFrame: CGRect
    let gapSize: CGFloat
    var assignments: [WindowAssignment]
    let grid: GridSpec
    var columnWidths: [CGFloat]   // Width of each column (adjustable via divider drag)
    var rowHeights: [CGFloat]     // Height of each row (adjustable via divider drag)

    /// Get all vertical divider X positions (between columns).
    func verticalDividerPositions(screenOrigin: CGPoint) -> [CGFloat] {
        var positions: [CGFloat] = []
        var x = screenOrigin.x + gapSize

        for i in 0..<(grid.cols - 1) {
            x += columnWidths[i] + gapSize / 2
            positions.append(x)
            x += gapSize / 2
        }

        return positions
    }

    /// Get all horizontal divider Y positions (between rows).
    func horizontalDividerPositions(screenOrigin: CGPoint) -> [CGFloat] {
        var positions: [CGFloat] = []
        var y = screenOrigin.y + gapSize

        for i in 0..<(grid.rows - 1) {
            y += rowHeights[i] + gapSize / 2
            positions.append(y)
            y += gapSize / 2
        }

        return positions
    }

    /// Find which cell contains the given point.
    func cellAt(point: CGPoint) -> (row: Int, col: Int)? {
        for assignment in assignments {
            if assignment.frame.contains(point) {
                return (assignment.row, assignment.col)
            }
        }
        return nil
    }

    /// Find the window assignment at the given cell.
    func assignmentAt(row: Int, col: Int) -> WindowAssignment? {
        return assignments.first { $0.row == row && $0.col == col }
    }
}

/// Global layout state shared between components.
class BentoLayoutState {
    static let shared = BentoLayoutState()

    private var layouts: [String: BentoLayout] = [:] // Keyed by screen identifier

    private init() {}

    func setLayout(_ layout: BentoLayout, forScreen screen: NSScreen) {
        let key = screenKey(screen)
        layouts[key] = layout
    }

    func getLayout(forScreen screen: NSScreen) -> BentoLayout? {
        return layouts[screenKey(screen)]
    }

    func getAllLayouts() -> [BentoLayout] {
        return Array(layouts.values)
    }

    func clear() {
        layouts.removeAll()
    }

    private func screenKey(_ screen: NSScreen) -> String {
        let frame = screen.frame
        return "\(Int(frame.origin.x)),\(Int(frame.origin.y)),\(Int(frame.width)),\(Int(frame.height))"
    }
}
