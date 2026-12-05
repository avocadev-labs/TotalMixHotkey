import Foundation

/// Tunable constants for the hotkey agent. Change behaviour here, not at call sites.
enum Config {
    private static let totalMix = HotkeyTarget.app(
        bundleID: "de.rme-audio.TotalmixFX",
        path: "/Applications/Music Production/Audio Utilities/Totalmix.app")

    /// Chord layers, by physical key code (kVK_*). Key codes are layout-independent, so the
    /// shortcuts also work while the Hebrew input source is selected.
    static let layers: [ChordLayer] = [
        // Shift + Space + T
        ChordLayer(holdKey: 49, shift: true, targets: [17: totalMix]),
        // Tab + T / R / O / D / A / E
        ChordLayer(holdKey: 48, shift: false, targets: [
            17: totalMix,
            15: .monitorPanel(
                bundleID: "local.monitor.elektron", path: "/Applications/Elektron.app", machine: "rytm"),
            31: .monitorPanel(
                bundleID: "local.monitor.elektron", path: "/Applications/Elektron.app", machine: "octa"),
            2: .monitorPanel(
                bundleID: "local.monitor.dlg", path: "/Applications/DLG.app", machine: "deluge"),
            0: .app(bundleID: "com.dor.instantwavetrim", path: "/Applications/Avocado.wav.app"),
            14: .app(bundleID: "studio.evilpet.app", path: "/Applications/EVIL PET Studio.app"),
        ]),
    ]

    /// Distributed notification the monitor apps observe to toggle one machine's panel.
    static let monitorPanelNotification = Notification.Name("local.monitor.togglePanel")

    /// Upper bound for Accessibility calls on a target's windows, so a hung app can never
    /// stall the agent.
    static let accessibilityTimeout: Float = 0.15
}
