import AppKit
import ApplicationServices

// Background agent: no Dock icon, no menu bar. Started at login by a LaunchAgent.
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let hotkey = HotkeyTap()

/// Arms the tap once Accessibility is granted; polls instead of exiting so launchd does not
/// respawn the agent and re-prompt in a loop.
func armWhenTrusted() {
    guard AXIsProcessTrusted(), hotkey.start() else {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: armWhenTrusted)
        return
    }
    NSLog("TotalMixHotkey: Shift+Space+T and Tab+T/R/O/D/A/E armed.")
}

let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
if !AXIsProcessTrustedWithOptions([promptKey: true] as CFDictionary) {
    NSLog("TotalMixHotkey: waiting for Accessibility permission.")
}
armWhenTrusted()
app.run()
