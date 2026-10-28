import Foundation

/// Tunable constants for the hotkey agent. Change behaviour here, not at call sites.
enum Config {
    /// TotalMix FX bundle identifier, used to find the running instance.
    static let totalMixBundleID = "de.rme-audio.TotalmixFX"

    /// Where TotalMix lives on this Mac; used to activate it (and launch it if not running).
    static let totalMixPath = "/Applications/Music Production/Audio Utilities/Totalmix.app"

    /// Physical key code of the T key (kVK_ANSI_T). Key codes are layout-independent, so the
    /// shortcut also works while the Hebrew input source is selected.
    static let triggerKeyCode: Int64 = 17

    /// A Shift+T within this many seconds of another keystroke counts as typing, not a hotkey.
    /// Typing a capital T mid-sentence ("Hello. The") always follows a recent keystroke.
    static let typingWindow: TimeInterval = 0.6

    /// Upper bound for Accessibility queries made inside the event tap, so a hung app can
    /// never stall keyboard input system-wide.
    static let accessibilityTimeout: Float = 0.15

    /// Accessibility roles that accept text input. Shift+T always types into these.
    static let textInputRoles: Set<String> = [
        "AXTextField", "AXTextArea", "AXComboBox", "AXSearchField", "AXSecureTextField",
    ]
}
