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

    /// Physical key code of the Space bar (kVK_Space), held together with Shift before T.
    static let chordKeyCode: Int64 = 49

    /// Upper bound for Accessibility calls on TotalMix's windows, so a hung TotalMix can never
    /// stall the agent.
    static let accessibilityTimeout: Float = 0.15
}
