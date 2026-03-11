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
                continue // Only standard windows (layer 0)
            }

            guard let pid = windowInfo[kCGWindowOwnerPID as String] as? pid_t else {
                continue
            }

            // Skip our own windows
            if pid == ownPID { continue }

            guard let boundsDict = windowInfo[kCGWindowBounds as String] as? [String: CGFloat],
                  let x = boundsDict["X"],
                  let y = boundsDict["Y"],
                  let width = boundsDict["Width"],
                  let height = boundsDict["Height"] else {
                continue
            }

            // Skip tiny windows
            if width < WindowManager.minWindowSize || height < WindowManager.minWindowSize {
                continue
            }

            let frame = CGRect(x: x, y: y, width: width, height: height)
            let ownerName = windowInfo[kCGWindowOwnerName as String] as? String ?? ""
            let title = windowInfo[kCGWindowName as String] as? String ?? ""
            let windowID = windowInfo[kCGWindowNumber as String] as? CGWindowID ?? 0

            // Get bundle identifier for the owning app
            let bundleID = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier

            // Get AXUIElement for this window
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
    /// Uses the double-set pattern (size → position → size) from Rectangle.app
    /// because macOS constrains window sizes to fit the current display. Setting
    /// size first, then position (which may move it to another display), then
    /// size again ensures correct dimensions on the target display.
    func moveAndResize(window: ManagedWindow, to frame: CGRect) {
        guard let axWindow = window.axWindow else { return }

        var position = CGPoint(x: frame.origin.x, y: frame.origin.y)
        var size = CGSize(width: frame.width, height: frame.height)

        // First size set — may be constrained by current display
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(axWindow, kAXSizeAttribute as CFString, sizeValue)
        }

        // Move to target position (possibly a different display)
        if let positionValue = AXValueCreate(.cgPoint, &position) {
            AXUIElementSetAttributeValue(axWindow, kAXPositionAttribute as CFString, positionValue)
        }

        // Second size set — now on the correct display, apply final size
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(axWindow, kAXSizeAttribute as CFString, sizeValue)
        }
    }

    // MARK: - Private

    /// Find the AXUIElement window matching the given criteria.
    private func findAXWindow(pid: pid_t, windowTitle: String, frame: CGRect) -> AXUIElement? {
        let appElement = AXUIElementCreateApplication(pid)

        var windowsRef: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsRef)
        guard result == .success, let windows = windowsRef as? [AXUIElement] else {
            return nil
        }

        // Try to match by title first, fall back to position
        for window in windows {
            var titleRef: CFTypeRef?
            AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleRef)
            let axTitle = titleRef as? String ?? ""

            if !windowTitle.isEmpty && axTitle == windowTitle {
                return window
            }
        }

        // Fall back: match by position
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

        // Last resort: return the first window
        return windows.first
    }
}
