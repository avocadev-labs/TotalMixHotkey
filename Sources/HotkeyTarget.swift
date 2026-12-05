import Foundation

/// What one Shift + Space + <key> chord shows or hides.
enum HotkeyTarget: Equatable {
    /// A regular app: brought forward, or hidden when it is already in front.
    case app(bundleID: String, path: String)
    /// One machine's menu-bar panel in a USB Instrument Monitor app (Elektron.app, DLG.app).
    /// - Parameter machine: the monitor's machine id: "rytm", "octa" or "deluge".
    case monitorPanel(bundleID: String, path: String, machine: String)
}

/// One chord layer: a held key (with or without Shift), then a target key.
struct ChordLayer {
    /// Physical key code held first (kVK_Space, kVK_Tab).
    let holdKey: Int64
    /// Whether Shift must be down for the hold key and the target key.
    let shift: Bool
    /// Targets by physical key code (kVK_ANSI_*).
    let targets: [Int64: HotkeyTarget]
}
