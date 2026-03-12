import Cocoa

class WelcomeWindowController: NSWindowController, NSWindowDelegate {

    private let onComplete: () -> Void
    private var accessibilityCheckTimer: Timer?
    private var grantButton: NSButton?
    private var statusLabel: NSTextField?
    private var continueButton: NSButton?

    init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 420),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Welcome to BentoBox"
        window.center()
        window.isMovableByWindowBackground = true

        super.init(window: window)
        window.delegate = self

        setupUI()
        updateAccessibilityStatus()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - UI Setup

    private func setupUI() {
        guard let contentView = window?.contentView else { return }
        contentView.wantsLayer = true

        let container = NSStackView()
        container.orientation = .vertical
        container.alignment = .centerX
        container.spacing = 16
        container.translatesAutoresizingMaskIntoConstraints = false
        container.edgeInsets = NSEdgeInsets(top: 32, left: 40, bottom: 32, right: 40)
        contentView.addSubview(container)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: contentView.topAnchor),
            container.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            container.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
        ])

        // App icon using SF Symbol
        let iconView = NSImageView()
        if let image = NSImage(systemSymbolName: "square.grid.2x2", accessibilityDescription: "BentoBox") {
            let config = NSImage.SymbolConfiguration(pointSize: 56, weight: .light)
            iconView.image = image.withSymbolConfiguration(config)
        }
        iconView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iconView.widthAnchor.constraint(equalToConstant: 72),
            iconView.heightAnchor.constraint(equalToConstant: 72),
        ])
        container.addArrangedSubview(iconView)

        // Title
        let titleLabel = NSTextField(labelWithString: "BentoBox")
        titleLabel.font = .systemFont(ofSize: 28, weight: .bold)
        titleLabel.alignment = .center
        container.addArrangedSubview(titleLabel)

        // Description
        let descLabel = NSTextField(wrappingLabelWithString:
            "BentoBox automatically arranges your windows into a clean grid layout, like a bento box. Click the grid icon in your menu bar to get started.")
        descLabel.font = .systemFont(ofSize: 13)
        descLabel.alignment = .center
        descLabel.textColor = .secondaryLabelColor
        descLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            descLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 380),
        ])
        container.addArrangedSubview(descLabel)

        // Spacer
        let spacer = NSView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.heightAnchor.constraint(equalToConstant: 8).isActive = true
        container.addArrangedSubview(spacer)

        // Accessibility section
        let accessibilityBox = NSBox()
        accessibilityBox.boxType = .custom
        accessibilityBox.cornerRadius = 10
        accessibilityBox.borderColor = .separatorColor
        accessibilityBox.borderWidth = 1
        accessibilityBox.fillColor = NSColor.controlBackgroundColor
        accessibilityBox.titlePosition = .noTitle
        accessibilityBox.translatesAutoresizingMaskIntoConstraints = false

        let boxStack = NSStackView()
        boxStack.orientation = .vertical
        boxStack.alignment = .centerX
        boxStack.spacing = 12
        boxStack.translatesAutoresizingMaskIntoConstraints = false
        boxStack.edgeInsets = NSEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
        accessibilityBox.contentView = boxStack

        let accessTitle = NSTextField(labelWithString: "Accessibility Permission Required")
        accessTitle.font = .systemFont(ofSize: 13, weight: .semibold)
        boxStack.addArrangedSubview(accessTitle)

        let accessDesc = NSTextField(wrappingLabelWithString:
            "BentoBox needs Accessibility access to move and resize your windows.")
        accessDesc.font = .systemFont(ofSize: 12)
        accessDesc.alignment = .center
        accessDesc.textColor = .secondaryLabelColor
        accessDesc.translatesAutoresizingMaskIntoConstraints = false
        accessDesc.widthAnchor.constraint(lessThanOrEqualToConstant: 340).isActive = true
        boxStack.addArrangedSubview(accessDesc)

        // Status indicator
        let status = NSTextField(labelWithString: "")
        status.font = .systemFont(ofSize: 12, weight: .medium)
        status.alignment = .center
        self.statusLabel = status
        boxStack.addArrangedSubview(status)

        // Grant access button
        let grant = NSButton(title: "Grant Accessibility Access...", target: self, action: #selector(grantAccessibility))
        grant.bezelStyle = .rounded
        grant.controlSize = .large
        self.grantButton = grant
        boxStack.addArrangedSubview(grant)

        NSLayoutConstraint.activate([
            accessibilityBox.widthAnchor.constraint(equalToConstant: 400),
        ])
        container.addArrangedSubview(accessibilityBox)

        // Spacer
        let spacer2 = NSView()
        spacer2.translatesAutoresizingMaskIntoConstraints = false
        spacer2.heightAnchor.constraint(equalToConstant: 4).isActive = true
        container.addArrangedSubview(spacer2)

        // Continue button
        let continueBtn = NSButton(title: "Get Started", target: self, action: #selector(continueAction))
        continueBtn.bezelStyle = .rounded
        continueBtn.controlSize = .large
        continueBtn.keyEquivalent = "\r"
        self.continueButton = continueBtn
        container.addArrangedSubview(continueBtn)
    }

    // MARK: - Accessibility

    @objc private func grantAccessibility() {
        // This triggers the system prompt and opens System Settings
        AccessibilityHelper.checkAndRequestPermission()

        // Start polling for permission grant
        startAccessibilityPolling()
    }

    private func startAccessibilityPolling() {
        accessibilityCheckTimer?.invalidate()
        accessibilityCheckTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateAccessibilityStatus()
        }
    }

    private func updateAccessibilityStatus() {
        let granted = AccessibilityHelper.isAccessibilityEnabled()

        if granted {
            statusLabel?.stringValue = "Accessibility access granted"
            statusLabel?.textColor = .systemGreen
            grantButton?.isHidden = true
            continueButton?.title = "Get Started"
            accessibilityCheckTimer?.invalidate()
            accessibilityCheckTimer = nil
        } else {
            statusLabel?.stringValue = "Not yet granted"
            statusLabel?.textColor = .systemOrange
            grantButton?.isHidden = false
            continueButton?.title = "Skip for Now"
        }
    }

    // MARK: - Actions

    @objc private func continueAction() {
        accessibilityCheckTimer?.invalidate()
        accessibilityCheckTimer = nil
        window?.close()
        onComplete()
    }

    // MARK: - NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        accessibilityCheckTimer?.invalidate()
        accessibilityCheckTimer = nil
        onComplete()
    }
}
