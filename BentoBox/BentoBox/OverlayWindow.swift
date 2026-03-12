import Cocoa

/// The type of handle being interacted with.
enum HandleType {
    case verticalDivider(colIndex: Int)
    case horizontalDivider(rowIndex: Int)
    case leftEdge
    case rightEdge
    case topEdge
    case bottomEdge
}

// MARK: - Edit Overlay Window (semi-transparent background)

/// Full-screen semi-transparent overlay shown during edit mode.
/// Covers the ENTIRE screen (including menu bar / dock area) so the dark
/// tint reaches every edge.  Bento cells are drawn on top.
class OverlayWindow: NSWindow {

    private var overlayView: OverlayView!

    init(screen: NSScreen) {
        // Use the full screen frame so the dark overlay reaches all edges
        let frame = screen.frame

        super.init(
            contentRect: frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        overlayView = OverlayView(frame: NSRect(origin: .zero, size: frame.size))
        overlayView.autoresizingMask = [.width, .height]
        // Tell the view where the window sits in NS-screen coordinates so it
        // can convert CG-absolute cell frames into view-local drawing rects.
        overlayView.windowOriginInScreen = frame.origin

        self.level = .floating
        self.isOpaque = false
        self.backgroundColor = NSColor.black.withAlphaComponent(0.35)
        self.hasShadow = false
        self.collectionBehavior = [.canJoinAllSpaces, .stationary]
        self.ignoresMouseEvents = false
        self.contentView = overlayView
    }

    func showHandles(layout: BentoLayout) {
        overlayView.layout = layout
        overlayView.hoveredIndex = nil
        overlayView.dragSourceIndex = nil
        overlayView.dragTargetIndex = nil
        overlayView.needsDisplay = true
        self.orderFrontRegardless()
    }

    func hideHandles() {
        self.orderOut(nil)
    }

    func setHoveredHandle(_ handle: HandleType?) {
        // Not used in new design
    }

    func updateLayout(_ layout: BentoLayout) {
        overlayView.layout = layout
        overlayView.needsDisplay = true
    }

    func setHoveredCell(_ index: Int?) {
        overlayView.hoveredIndex = index
        overlayView.needsDisplay = true
    }

    func setDragState(source: Int?, target: Int?) {
        overlayView.dragSourceIndex = source
        overlayView.dragTargetIndex = target
        overlayView.needsDisplay = true
    }

    /// Returns the index of the assignment whose frame contains the point (in CG coords).
    func assignmentIndex(at cgPoint: CGPoint) -> Int? {
        return overlayView.assignmentIndex(at: cgPoint)
    }
}

// MARK: - Overlay View (draws bento cells)

class OverlayView: NSView {

    var layout: BentoLayout?
    var hoveredIndex: Int?
    var dragSourceIndex: Int?
    var dragTargetIndex: Int?
    /// Bottom-left origin of the parent window in NS screen coordinates.
    var windowOriginInScreen: NSPoint = .zero

    private let cellColors: [NSColor] = [
        .systemBlue, .systemIndigo, .systemTeal,
        .systemOrange, .systemPink, .systemPurple,
        .systemGreen, .systemCyan
    ]

    override func draw(_ dirtyRect: NSRect) {
        guard let layout = layout else { return }
        guard let mainScreen = NSScreen.screens.first else { return }
        let mainHeight = mainScreen.frame.height

        for (i, assignment) in layout.assignments.enumerated() {
            // Convert CG absolute frame (top-left origin) -> NS absolute -> view-local
            let cgFrame = assignment.frame

            // CG -> NS absolute: flip Y
            let nsAbsoluteY = mainHeight - cgFrame.origin.y - cgFrame.height

            // NS absolute -> view-local: subtract window origin
            let viewX = cgFrame.origin.x - windowOriginInScreen.x
            let viewY = nsAbsoluteY - windowOriginInScreen.y

            let rect = NSRect(x: viewX, y: viewY, width: cgFrame.width, height: cgFrame.height)

            let path = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)

            // Background color
            let baseColor = cellColors[i % cellColors.count]
            let isSource = dragSourceIndex == i
            let isTarget = dragTargetIndex == i
            let isHovered = hoveredIndex == i

            if isSource {
                baseColor.withAlphaComponent(0.15).setFill()
            } else if isTarget {
                NSColor.white.withAlphaComponent(0.3).setFill()
            } else if isHovered {
                baseColor.withAlphaComponent(0.25).setFill()
            } else {
                baseColor.withAlphaComponent(0.1).setFill()
            }
            path.fill()

            // Border
            let borderAlpha: CGFloat = isTarget ? 0.9 : (isHovered ? 0.6 : 0.35)
            baseColor.withAlphaComponent(borderAlpha).setStroke()
            path.lineWidth = isTarget ? 3 : 2
            path.stroke()

            // Window name label
            let name = assignment.window.ownerName
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 13, weight: .medium),
                .foregroundColor: NSColor.white.withAlphaComponent(0.8),
            ]
            let labelSize = (name as NSString).size(withAttributes: attrs)
            let labelX = rect.midX - labelSize.width / 2
            let labelY = rect.midY - labelSize.height / 2
            (name as NSString).draw(at: NSPoint(x: labelX, y: labelY), withAttributes: attrs)
        }
    }

    /// Find which assignment contains the given CG point.
    func assignmentIndex(at cgPoint: CGPoint) -> Int? {
        guard let layout = layout else { return nil }
        for (i, assignment) in layout.assignments.enumerated() {
            if assignment.frame.contains(cgPoint) {
                return i
            }
        }
        return nil
    }
}

// MARK: - Floating Pill Toast (edit mode controls)

class EditPillWindow: NSWindow {

    var onLayoutSelected: ((LayoutTemplate) -> Void)?
    var onGapChanged: ((Int) -> Void)?
    var onCancel: (() -> Void)?
    var onSave: (() -> Void)?

    private var windowCount: Int = 0

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 52),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        // Must be well above .floating so it sits above the overlay windows
        self.level = NSWindow.Level(Int(CGWindowLevelForKey(.maximumWindow)))
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.collectionBehavior = [.canJoinAllSpaces, .stationary]
    }

    func configure(windowCount: Int, currentGap: Int, currentLayoutName: String?) {
        self.windowCount = windowCount

        guard let contentView = self.contentView else { return }
        contentView.subviews.forEach { $0.removeFromSuperview() }

        // Background pill
        let pill = NSVisualEffectView(frame: contentView.bounds)
        pill.material = .hudWindow
        pill.state = .active
        pill.blendingMode = .behindWindow
        pill.wantsLayer = true
        pill.layer?.cornerRadius = 14
        pill.layer?.masksToBounds = true
        pill.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(pill)

        NSLayoutConstraint.activate([
            pill.topAnchor.constraint(equalTo: contentView.topAnchor),
            pill.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            pill.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            pill.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
        ])

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.alignment = .centerY
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.edgeInsets = NSEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        pill.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: pill.topAnchor),
            stack.bottomAnchor.constraint(equalTo: pill.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: pill.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: pill.trailingAnchor),
        ])

        // Layout template buttons
        let templates = LayoutTemplates.templates(for: windowCount)
        for template in templates {
            let btn = NSButton(frame: .zero)
            btn.image = LayoutIconRenderer.icon(for: template, size: NSSize(width: 36, height: 24))
            btn.imagePosition = .imageOnly
            btn.isBordered = false
            btn.wantsLayer = true
            btn.layer?.cornerRadius = 4

            if template.name == currentLayoutName {
                btn.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.3).cgColor
            }

            btn.target = self
            btn.action = #selector(layoutButtonClicked(_:))
            btn.tag = templates.firstIndex(of: template) ?? 0

            let w = btn.widthAnchor.constraint(equalToConstant: 40)
            let h = btn.heightAnchor.constraint(equalToConstant: 28)
            w.isActive = true
            h.isActive = true

            stack.addArrangedSubview(btn)
        }

        // Separator
        let sep1 = makeSeparator()
        stack.addArrangedSubview(sep1)

        // Gap stepper
        let gapLabel = NSTextField(labelWithString: "Gap")
        gapLabel.font = .systemFont(ofSize: 11)
        gapLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(gapLabel)

        let minus = NSButton(title: "\u{2212}", target: self, action: #selector(decreaseGap))
        minus.bezelStyle = .rounded
        minus.controlSize = .small
        minus.font = .systemFont(ofSize: 12, weight: .medium)
        stack.addArrangedSubview(minus)

        let gapValue = NSTextField(labelWithString: "\(currentGap)px")
        gapValue.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        gapValue.textColor = .labelColor
        gapValue.alignment = .center
        gapValue.tag = 999
        let gvw = gapValue.widthAnchor.constraint(equalToConstant: 32)
        gvw.isActive = true
        stack.addArrangedSubview(gapValue)

        let plus = NSButton(title: "+", target: self, action: #selector(increaseGap))
        plus.bezelStyle = .rounded
        plus.controlSize = .small
        plus.font = .systemFont(ofSize: 12, weight: .medium)
        stack.addArrangedSubview(plus)

        // Separator
        let sep2 = makeSeparator()
        stack.addArrangedSubview(sep2)

        // Cancel / Done
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelAction))
        cancel.bezelStyle = .rounded
        cancel.controlSize = .small
        stack.addArrangedSubview(cancel)

        let done = NSButton(title: "Done", target: self, action: #selector(saveAction))
        done.bezelStyle = .rounded
        done.controlSize = .small
        done.keyEquivalent = "\r"
        stack.addArrangedSubview(done)

        // Size to fit
        let totalWidth = stack.fittingSize.width + 24
        self.setContentSize(NSSize(width: totalWidth, height: 52))

        // Position at top-center of screen, below the menu bar
        if let screen = NSScreen.main {
            let x = screen.frame.midX - totalWidth / 2
            let y = screen.visibleFrame.maxY - 70
            self.setFrameOrigin(NSPoint(x: x, y: y))
        }
    }

    private func makeSeparator() -> NSView {
        let sep = NSView()
        sep.wantsLayer = true
        sep.layer?.backgroundColor = NSColor.separatorColor.cgColor
        sep.translatesAutoresizingMaskIntoConstraints = false
        sep.widthAnchor.constraint(equalToConstant: 1).isActive = true
        sep.heightAnchor.constraint(equalToConstant: 24).isActive = true
        return sep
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

    @objc private func cancelAction() {
        onCancel?()
    }

    @objc private func saveAction() {
        onSave?()
    }
}
