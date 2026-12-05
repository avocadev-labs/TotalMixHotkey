import AppKit
import ApplicationServices

/// Shows or hides a hotkey target. Only changes window visibility and focus; it never sends
/// input to the app, so e.g. TotalMix routing, snapshots and ARC USB assignments are untouched.
enum AppActivator {
    /// Shows the target, or hides it when it is already in front. Call on the main thread.
    /// - Parameter target: the app or monitor panel bound to the pressed key.
    static func toggle(_ target: HotkeyTarget) {
        switch target {
        case let .app(bundleID, path):
            if isFrontmost(bundleID) {
                runningInstance(bundleID)?.hide()
            } else {
                bringToFront(bundleID: bundleID, path: path)
            }
        case let .monitorPanel(bundleID, path, machine):
            togglePanel(bundleID: bundleID, path: path, machine: machine)
        }
    }

    private static func isFrontmost(_ bundleID: String) -> Bool {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundleID
    }

    /// Unhides, unminimizes and activates the app, launching it if it is not running.
    private static func bringToFront(bundleID: String, path: String) {
        if let app = runningInstance(bundleID) {
            app.unhide()
            restoreWindows(of: app.processIdentifier)
        }
        // Opening via LaunchServices is the activation path macOS honours from a background
        // agent; NSRunningApplication.activate() alone is ignored under cooperative activation.
        open(path, arguments: [])
    }

    /// A running monitor app toggles the panel itself on the notification; a stopped one is
    /// launched with `--show-<machine>`, which opens that panel at startup.
    private static func togglePanel(bundleID: String, path: String, machine: String) {
        if runningInstance(bundleID) != nil {
            DistributedNotificationCenter.default().postNotificationName(
                Config.monitorPanelNotification, object: machine, userInfo: nil,
                deliverImmediately: true)
        } else {
            open(path, arguments: ["--show-\(machine)"])
        }
    }

    private static func open(_ path: String, arguments: [String]) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        configuration.arguments = arguments
        NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: path), configuration: configuration
        ) { _, error in
            if let error { NSLog("TotalMixHotkey: opening \(path) failed: \(error.localizedDescription)") }
        }
    }

    private static func runningInstance(_ bundleID: String) -> NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
    }

    /// Unminimizes every minimized window and raises the first one.
    private static func restoreWindows(of pid: pid_t) {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, Config.accessibilityTimeout)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
            let windows = value as? [AXUIElement]
        else { return }
        for window in windows {
            AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
        }
        if let first = windows.first {
            AXUIElementPerformAction(first, kAXRaiseAction as CFString)
        }
    }
}
