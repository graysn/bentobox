import Cocoa
import ApplicationServices

/// Represents a window that BentoBox can manage.
struct ManagedWindow {
    let windowID: CGWindowID
    let ownerPID: pid_t
    let ownerName: String
    let bundleIdentifier: String?
    let title: String
    var frame: CGRect
    let axWindow: AXUIElement?

    var appCategory: AppCategory {
        return AppCategories.classify(bundleIdentifier: bundleIdentifier, appName: ownerName)
    }
}

class WindowManager {

    private static let minWindowSize: CGFloat = 50

    /// Get all visible, standard application windows on screen.
    func getVisibleWindows() -> [ManagedWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        var managedWindows: [ManagedWindow] = []
        let ownPID = ProcessInfo.processInfo.processIdentifier

        for windowInfo in windowList {
            guard let windowLayer = windowInfo[kCGWindowLayer as String] as? Int, windowLayer == 0 else {
                continue
            }

            guard let pid = windowInfo[kCGWindowOwnerPID as String] as? pid_t else {
                continue
            }

            if pid == ownPID { continue }

            guard let boundsDict = windowInfo[kCGWindowBounds as String] as? [String: CGFloat],
                  let x = boundsDict["X"],
                  let y = boundsDict["Y"],
                  let width = boundsDict["Width"],
                  let height = boundsDict["Height"] else {
                continue
            }

            if width < WindowManager.minWindowSize || height < WindowManager.minWindowSize {
                continue
            }

            let frame = CGRect(x: x, y: y, width: width, height: height)
            let ownerName = windowInfo[kCGWindowOwnerName as String] as? String ?? ""
            let title = windowInfo[kCGWindowName as String] as? String ?? ""
            let windowID = windowInfo[kCGWindowNumber as String] as? CGWindowID ?? 0

            let bundleID = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
            let axWindow = findAXWindow(pid: pid, windowTitle: title, frame: frame)

            let window = ManagedWindow(
                windowID: windowID,
                ownerPID: pid,
                ownerName: ownerName,
                bundleIdentifier: bundleID,
                title: title,
                frame: frame,
                axWindow: axWindow
            )

            managedWindows.append(window)
        }

        return managedWindows
    }

    /// Move and resize a window to the given frame.
    /// Uses size→position→size pattern for cross-display moves.
    /// Then reads back actual size to handle minimum size constraints.
    func moveAndResize(window: ManagedWindow, to frame: CGRect) {
        guard let axWindow = window.axWindow else { return }

        var position = CGPoint(x: frame.origin.x, y: frame.origin.y)
        var size = CGSize(width: frame.width, height: frame.height)

        // First: set size (may be constrained by current display)
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(axWindow, kAXSizeAttribute as CFString, sizeValue)
        }

        // Second: set position
        if let positionValue = AXValueCreate(.cgPoint, &position) {
            AXUIElementSetAttributeValue(axWindow, kAXPositionAttribute as CFString, positionValue)
        }

        // Third: re-apply size (now on target display)
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(axWindow, kAXSizeAttribute as CFString, sizeValue)
        }

        // Read back actual size — some apps (Spotify, Terminal) have minimum sizes.
        // If the window refused to resize, we accept its actual size.
        let actualSize = readSize(of: axWindow)
        if let actual = actualSize, (actual.width > size.width + 1 || actual.height > size.height + 1) {
            // Window is bigger than requested — it has a minimum size constraint.
            // Re-position to keep it aligned to its target origin.
            if let positionValue = AXValueCreate(.cgPoint, &position) {
                AXUIElementSetAttributeValue(axWindow, kAXPositionAttribute as CFString, positionValue)
            }
        }
    }

    /// Move and resize, then return the actual frame the OS gave us.
    /// Useful for detecting minimum-size constraints.
    func moveAndResizeReturningActual(window: ManagedWindow, to frame: CGRect) -> CGRect {
        moveAndResize(window: window, to: frame)
        guard let ax = window.axWindow else { return frame }
        let actualSize = readSize(of: ax) ?? CGSize(width: frame.width, height: frame.height)
        let actualPos = readPosition(of: ax) ?? frame.origin
        return CGRect(origin: actualPos, size: actualSize)
    }

    /// Minimize a window to the Dock.
    func minimize(window: ManagedWindow) {
        guard let axWindow = window.axWindow else { return }
        AXUIElementSetAttributeValue(axWindow, kAXMinimizedAttribute as CFString, true as CFTypeRef)
    }

    // MARK: - Private

    /// Read the current position of an AXUIElement window.
    private func readPosition(of element: AXUIElement) -> CGPoint? {
        var posRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &posRef)
        guard result == .success, let posValue = posRef else { return nil }
        var pos = CGPoint.zero
        AXValueGetValue(posValue as! AXValue, .cgPoint, &pos)
        return pos
    }

    /// Read the current size of an AXUIElement window.
    private func readSize(of element: AXUIElement) -> CGSize? {
        var sizeRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeRef)
        guard result == .success, let sizeValue = sizeRef else { return nil }
        var size = CGSize.zero
        AXValueGetValue(sizeValue as! AXValue, .cgSize, &size)
        return size
    }

    /// Find the AXUIElement window matching the given criteria.
    private func findAXWindow(pid: pid_t, windowTitle: String, frame: CGRect) -> AXUIElement? {
        let appElement = AXUIElementCreateApplication(pid)

        var windowsRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)
        guard result == .success, let windows = windowsRef as? [AXUIElement] else {
            return nil
        }

        // Match by title first
        for window in windows {
            var titleRef: CFTypeRef?
            AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleRef)
            let axTitle = titleRef as? String ?? ""

            if !windowTitle.isEmpty && axTitle == windowTitle {
                return window
            }
        }

        // Fall back to position match
        for window in windows {
            var positionRef: CFTypeRef?
            let posResult = AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionRef)
            guard posResult == .success else { continue }

            var axPosition = CGPoint.zero
            AXValueGetValue(positionRef as! AXValue, .cgPoint, &axPosition)

            if abs(axPosition.x - frame.origin.x) < 5 && abs(axPosition.y - frame.origin.y) < 5 {
                return window
            }
        }

        return windows.first
    }
}
