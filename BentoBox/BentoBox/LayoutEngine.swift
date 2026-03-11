import Cocoa

class LayoutEngine {

    /// Compute a bento-box grid layout for the given windows on a screen.
    func computeLayout(windows: [ManagedWindow], screenFrame: CGRect, gapSize: CGFloat) -> BentoLayout {
        guard !windows.isEmpty else {
            return BentoLayout(screenFrame: screenFrame, gapSize: gapSize, assignments: [], grid: GridSpec(rows: 0, cols: 0), columnWidths: [], rowHeights: [])
        }

        // Sort windows: large apps first
        let sorted = windows.sorted { $0.appCategory.rawValue > $1.appCategory.rawValue }

        let n = sorted.count
        let (rows, cols) = optimalGrid(windowCount: n, hasLargeWindows: sorted.first?.appCategory == .large)

        // Build the grid with smart sizing
        let (columnWidths, rowHeights, cellAssignments) = assignCellsSmartly(
            windows: sorted,
            rows: rows,
            cols: cols,
            screenFrame: screenFrame,
            gapSize: gapSize
        )

        // Convert cell assignments to absolute frames
        var assignments: [WindowAssignment] = []
        let adjustedFrame = convertScreenFrame(screenFrame)

        for assignment in cellAssignments {
            let frame = cellToFrame(
                row: assignment.row,
                col: assignment.col,
                rowSpan: assignment.rowSpan,
                colSpan: assignment.colSpan,
                columnWidths: columnWidths,
                rowHeights: rowHeights,
                screenOrigin: adjustedFrame.origin,
                gapSize: gapSize
            )
            assignments.append(WindowAssignment(window: assignment.window, frame: frame, row: assignment.row, col: assignment.col))
        }

        let grid = GridSpec(rows: rows, cols: cols)
        return BentoLayout(screenFrame: screenFrame, gapSize: gapSize, assignments: assignments, grid: grid, columnWidths: columnWidths, rowHeights: rowHeights)
    }

    // MARK: - Grid Computation

    /// Determine optimal grid dimensions for N windows.
    private func optimalGrid(windowCount n: Int, hasLargeWindows: Bool) -> (rows: Int, cols: Int) {
        if n == 1 { return (1, 1) }
        if n == 2 { return (1, 2) }
        if n == 3 { return hasLargeWindows ? (2, 2) : (1, 3) }

        // Find the most square-like grid that fits all windows
        let sqrtN = Int(ceil(sqrt(Double(n))))
        var bestRows = sqrtN
        var bestCols = sqrtN

        // Try to minimize wasted cells while keeping it roughly square
        for r in 1...n {
            let c = Int(ceil(Double(n) / Double(r)))
            if r * c >= n {
                let waste = r * c - n
                let bestWaste = bestRows * bestCols - n
                let squareness = abs(r - c)
                let bestSquareness = abs(bestRows - bestCols)

                if waste < bestWaste || (waste == bestWaste && squareness < bestSquareness) {
                    bestRows = r
                    bestCols = c
                }
            }
        }

        return (bestRows, bestCols)
    }

    // MARK: - Smart Cell Assignment

    private struct CellAssignment {
        let window: ManagedWindow
        let row: Int
        let col: Int
        let rowSpan: Int
        let colSpan: Int
    }

    /// Assign windows to grid cells with smart sizing (large apps span 2 columns).
    private func assignCellsSmartly(
        windows: [ManagedWindow],
        rows: Int,
        cols: Int,
        screenFrame: CGRect,
        gapSize: CGFloat
    ) -> ([CGFloat], [CGFloat], [CellAssignment]) {

        let adjustedFrame = convertScreenFrame(screenFrame)
        let totalWidth = adjustedFrame.width
        let totalHeight = adjustedFrame.height

        // Determine base column widths
        // Large windows get 2x width share, small get 1x
        var assignments: [CellAssignment] = []
        var grid = Array(repeating: Array(repeating: false, count: cols), count: rows) // occupied cells

        var currentRow = 0
        var currentCol = 0

        for window in windows {
            // Find next available cell
            while currentRow < rows {
                if currentCol >= cols {
                    currentCol = 0
                    currentRow += 1
                    continue
                }
                if currentRow < rows && !grid[currentRow][currentCol] {
                    break
                }
                currentCol += 1
            }

            guard currentRow < rows else { break }

            let isLarge = window.appCategory == .large
            var colSpan = 1

            // Large windows try to span 2 columns if space available
            if isLarge && cols >= 2 && currentCol + 1 < cols && !grid[currentRow][currentCol + 1] {
                colSpan = 2
            }

            // Mark cells as occupied
            for c in currentCol..<(currentCol + colSpan) {
                if currentRow < rows && c < cols {
                    grid[currentRow][c] = true
                }
            }

            assignments.append(CellAssignment(
                window: window,
                row: currentRow,
                col: currentCol,
                rowSpan: 1,
                colSpan: colSpan
            ))

            currentCol += colSpan
        }

        // Calculate column widths based on equal distribution
        let usableWidth = totalWidth - gapSize * CGFloat(cols + 1)
        let usableHeight = totalHeight - gapSize * CGFloat(rows + 1)
        let baseColWidth = usableWidth / CGFloat(cols)
        let baseRowHeight = usableHeight / CGFloat(rows)

        let columnWidths = Array(repeating: baseColWidth, count: cols)
        let rowHeights = Array(repeating: baseRowHeight, count: rows)

        return (columnWidths, rowHeights, assignments)
    }

    // MARK: - Frame Calculation

    /// Convert a cell position to an absolute frame on screen.
    private func cellToFrame(
        row: Int,
        col: Int,
        rowSpan: Int,
        colSpan: Int,
        columnWidths: [CGFloat],
        rowHeights: [CGFloat],
        screenOrigin: CGPoint,
        gapSize: CGFloat
    ) -> CGRect {

        // X position: sum of previous column widths + gaps
        var x = screenOrigin.x + gapSize
        for c in 0..<col {
            x += columnWidths[c] + gapSize
        }

        // Y position: sum of previous row heights + gaps
        var y = screenOrigin.y + gapSize
        for r in 0..<row {
            y += rowHeights[r] + gapSize
        }

        // Width: sum of spanned columns + internal gaps
        var width: CGFloat = 0
        for c in col..<(col + colSpan) {
            width += columnWidths[c]
        }
        width += gapSize * CGFloat(colSpan - 1)

        // Height: sum of spanned rows + internal gaps
        var height: CGFloat = 0
        for r in row..<(row + rowSpan) {
            height += rowHeights[r]
        }
        height += gapSize * CGFloat(rowSpan - 1)

        return CGRect(x: x, y: y, width: width, height: height)
    }

    /// Convert NSScreen frame (origin at bottom-left) to CG coordinates (origin at top-left).
    private func convertScreenFrame(_ screenFrame: CGRect) -> CGRect {
        guard let mainScreen = NSScreen.screens.first else { return screenFrame }
        let mainHeight = mainScreen.frame.height
        let visibleFrame = screenFrame

        // NSScreen has origin at bottom-left; CG/AX coordinates have origin at top-left
        let y = mainHeight - visibleFrame.origin.y - visibleFrame.height
        return CGRect(x: visibleFrame.origin.x, y: y, width: visibleFrame.width, height: visibleFrame.height)
    }
}
