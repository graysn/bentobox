import Cocoa

class WelcomeWindowController: NSWindowController, NSWindowDelegate {

    private let onComplete: () -> Void
    private var accessibilityCheckTimer: Timer?
    private var grantButton: NSButton?
    private var statusImageView: NSImageView?
    private var statusLabel: NSTextField?
    private var continueButton: NSButton?

    init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 380),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = ""
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.center()
        window.isMovableByWindowBackground = true

        super.init(window: window)
        window.delegate = self

        setupUI()
        updateAccessibilityStatus()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    // MARK: - UI

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        // Icon
        let iconView = NSImageView(frame: .zero)
        if let img = NSImage(systemSymbolName: "square.grid.2x2.fill", accessibilityDescription: "BentoBox") {
            let config = NSImage.SymbolConfiguration(pointSize: 48, weight: .light)
            iconView.image = img.withSymbolConfiguration(config)
            iconView.contentTintColor = .controlAccentColor
        }
        iconView.translatesAutoresizingMaskIntoConstraints = false

        // Title
        let title = NSTextField(labelWithString: "Welcome to BentoBox")
        title.font = .systemFont(ofSize: 24, weight: .bold)
        title.alignment = .center
        title.translatesAutoresizingMaskIntoConstraints = false

        // Description
        let desc = NSTextField(wrappingLabelWithString:
            "Automatically arrange your windows into clean grid layouts.\nClick the grid icon in your menu bar to get started.")
        desc.font = .systemFont(ofSize: 13)
        desc.alignment = .center
        desc.textColor = .secondaryLabelColor
        desc.translatesAutoresizingMaskIntoConstraints = false

        // Accessibility box
        let box = NSBox()
        box.boxType = .custom
        box.cornerRadius = 8
        box.borderColor = .separatorColor
        box.borderWidth = 1
        box.fillColor = .windowBackgroundColor
        box.titlePosition = .noTitle
        box.translatesAutoresizingMaskIntoConstraints = false

        let boxContent = NSView()
        boxContent.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(boxContent)

        let accessTitle = NSTextField(labelWithString: "Accessibility Permission Required")
        accessTitle.font = .systemFont(ofSize: 13, weight: .semibold)
        accessTitle.translatesAutoresizingMaskIntoConstraints = false

        let accessDesc = NSTextField(wrappingLabelWithString:
            "BentoBox needs Accessibility access to move and resize windows.")
        accessDesc.font = .systemFont(ofSize: 11)
        accessDesc.textColor = .secondaryLabelColor
        accessDesc.translatesAutoresizingMaskIntoConstraints = false

        let statusIcon = NSImageView(frame: .zero)
        statusIcon.translatesAutoresizingMaskIntoConstraints = false
        self.statusImageView = statusIcon

        let status = NSTextField(labelWithString: "")
        status.font = .systemFont(ofSize: 11, weight: .medium)
        status.translatesAutoresizingMaskIntoConstraints = false
        self.statusLabel = status

        let grant = NSButton(title: "Grant Access...", target: self, action: #selector(grantAccessibility))
        grant.bezelStyle = .rounded
        grant.translatesAutoresizingMaskIntoConstraints = false
        self.grantButton = grant

        boxContent.addSubview(accessTitle)
        boxContent.addSubview(accessDesc)
        boxContent.addSubview(statusIcon)
        boxContent.addSubview(status)
        boxContent.addSubview(grant)

        // Continue button
        let continueBtn = NSButton(title: "Get Started", target: self, action: #selector(continueAction))
        continueBtn.bezelStyle = .rounded
        continueBtn.controlSize = .large
        continueBtn.keyEquivalent = "\r"
        continueBtn.translatesAutoresizingMaskIntoConstraints = false
        self.continueButton = continueBtn

        contentView.addSubview(iconView)
        contentView.addSubview(title)
        contentView.addSubview(desc)
        contentView.addSubview(box)
        contentView.addSubview(continueBtn)

        NSLayoutConstraint.activate([
            // Icon
            iconView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 36),
            iconView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 56),
            iconView.heightAnchor.constraint(equalToConstant: 56),

            // Title
            title.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 12),
            title.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),

            // Description
            desc.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 8),
            desc.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 40),
            desc.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -40),

            // Accessibility box
            box.topAnchor.constraint(equalTo: desc.bottomAnchor, constant: 20),
            box.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 30),
            box.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -30),

            // Box content
            boxContent.topAnchor.constraint(equalTo: box.topAnchor, constant: 12),
            boxContent.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16),
            boxContent.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16),
            boxContent.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -12),

            accessTitle.topAnchor.constraint(equalTo: boxContent.topAnchor),
            accessTitle.leadingAnchor.constraint(equalTo: boxContent.leadingAnchor),

            accessDesc.topAnchor.constraint(equalTo: accessTitle.bottomAnchor, constant: 4),
            accessDesc.leadingAnchor.constraint(equalTo: boxContent.leadingAnchor),
            accessDesc.trailingAnchor.constraint(equalTo: boxContent.trailingAnchor),

            statusIcon.topAnchor.constraint(equalTo: accessDesc.bottomAnchor, constant: 10),
            statusIcon.leadingAnchor.constraint(equalTo: boxContent.leadingAnchor),
            statusIcon.widthAnchor.constraint(equalToConstant: 14),
            statusIcon.heightAnchor.constraint(equalToConstant: 14),

            status.centerYAnchor.constraint(equalTo: statusIcon.centerYAnchor),
            status.leadingAnchor.constraint(equalTo: statusIcon.trailingAnchor, constant: 4),

            grant.centerYAnchor.constraint(equalTo: statusIcon.centerYAnchor),
            grant.trailingAnchor.constraint(equalTo: boxContent.trailingAnchor),
            grant.bottomAnchor.constraint(equalTo: boxContent.bottomAnchor),

            // Continue
            continueBtn.topAnchor.constraint(equalTo: box.bottomAnchor, constant: 20),
            continueBtn.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            continueBtn.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -24),
        ])
    }

    // MARK: - Accessibility

    @objc private func grantAccessibility() {
        AccessibilityHelper.checkAndRequestPermission()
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
            statusLabel?.stringValue = "Access granted"
            statusLabel?.textColor = .systemGreen
            if let img = NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: nil) {
                statusImageView?.image = img
                statusImageView?.contentTintColor = .systemGreen
            }
            grantButton?.isHidden = true
            continueButton?.title = "Get Started"
            accessibilityCheckTimer?.invalidate()
            accessibilityCheckTimer = nil
        } else {
            statusLabel?.stringValue = "Not granted"
            statusLabel?.textColor = .systemOrange
            if let img = NSImage(systemSymbolName: "exclamationmark.circle.fill", accessibilityDescription: nil) {
                statusImageView?.image = img
                statusImageView?.contentTintColor = .systemOrange
            }
            grantButton?.isHidden = false
            continueButton?.title = "Skip for Now"
        }
    }

    @objc private func continueAction() {
        accessibilityCheckTimer?.invalidate()
        accessibilityCheckTimer = nil
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        accessibilityCheckTimer?.invalidate()
        accessibilityCheckTimer = nil
        onComplete()
    }
}
