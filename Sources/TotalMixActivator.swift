import AppKit
import ApplicationServices

/// Brings TotalMix FX to the foreground. Only changes window visibility and focus; it never
/// sends input to TotalMix, so routing, snapshots and ARC USB assignments are untouched.
enum TotalMixActivator {
    /// - Returns: true when TotalMix is the active application.
    static func isFrontmost() -> Bool {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Config.totalMixBundleID
    }

    /// Unhides, unminimizes and activates TotalMix, launching it if it is not running.
    static func bringToFront() {
        if let app = runningInstance() {
            app.unhide()
            restoreWindows(of: app.processIdentifier)
        }
        // Opening via LaunchServices is the activation path macOS honours from a background
        // agent; NSRunningApplication.activate() alone is ignored under cooperative activation.
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: Config.totalMixPath), configuration: configuration
        ) { _, error in
            if let error { NSLog("TotalMixHotkey: activation failed: \(error.localizedDescription)") }
        }
    }

    /// Hides TotalMix, returning focus to the previous app. TotalMix keeps running so the ARC
    /// USB stays live.
    static func hide() {
        runningInstance()?.hide()
    }

    private static func runningInstance() -> NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: Config.totalMixBundleID).first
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
