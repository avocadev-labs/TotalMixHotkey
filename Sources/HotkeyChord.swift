import Foundation

/// One keyboard event as the chord sees it. Kept free of CoreGraphics types so the chord
/// logic is a pure, testable state machine.
enum KeyEvent: Equatable {
    /// - Parameter otherModifiers: Command, Control, Option, Fn or Caps Lock held.
    case down(keyCode: Int64, shift: Bool, otherModifiers: Bool, isAutorepeat: Bool)
    case up(keyCode: Int64)
}

enum ChordAction: Equatable {
    /// Let the event reach the focused app untouched.
    case passThrough
    /// Drop the event.
    case swallow
    /// Post the held-back hold-key key-down first, then let this event through, so a hold key
    /// that did not become a hotkey still reaches the app, in order.
    case replayHeldThenPass
    /// Drop the event and show the key's target (or hide it when it is already in front).
    case toggle(keyCode: Int64)
}

/// Recognises one `ChordLayer`: the hold key (e.g. Shift+Space or Tab) held, then a target key.
/// The hold key-down is held back until it is clear whether a target key follows; anything else
/// releases it unchanged.
struct HotkeyChord {
    let layer: ChordLayer

    enum Phase: Equatable {
        case idle
        /// The hold key went down and was held back.
        case keyHeld
        /// The hotkey fired; the trigger key (nil once released) and the hold key may still be down,
        /// and their repeats/releases are eaten.
        case fired(triggerKey: Int64?, holdDown: Bool)
    }

    private(set) var phase: Phase = .idle

    /// Advances the chord by one event.
    /// - Parameter event: the key-down or key-up just received.
    /// - Returns: what the event tap should do with that event.
    mutating func handle(_ event: KeyEvent) -> ChordAction {
        switch phase {
        case .idle: return handleIdle(event)
        case .keyHeld: return handleKeyHeld(event)
        case let .fired(triggerKey, holdDown):
            return handleFired(event, triggerKey: triggerKey, holdDown: holdDown)
        }
    }

    /// Forgets any partial chord, e.g. after macOS disabled the tap and key-ups may be lost.
    mutating func reset() {
        phase = .idle
    }

    private mutating func handleIdle(_ event: KeyEvent) -> ChordAction {
        guard isFreshPress(event, of: layer.holdKey) else { return .passThrough }
        phase = .keyHeld
        return .swallow
    }

    private mutating func handleKeyHeld(_ event: KeyEvent) -> ChordAction {
        if case let .down(keyCode, _, _, isAutorepeat) = event,
            keyCode == layer.holdKey, isAutorepeat
        {
            return .swallow
        }
        if let key = freshTrigger(event) {
            phase = .fired(triggerKey: key, holdDown: true)
            return .toggle(keyCode: key)
        }
        if case let .up(keyCode) = event, keyCode != layer.holdKey {
            return .passThrough
        }
        phase = .idle
        return .replayHeldThenPass
    }

    private mutating func handleFired(_ event: KeyEvent, triggerKey: Int64?, holdDown: Bool)
        -> ChordAction
    {
        switch event {
        case let .down(keyCode, _, _, isAutorepeat) where isAutorepeat:
            let held = keyCode == triggerKey || (keyCode == layer.holdKey && holdDown)
            return held ? .swallow : .passThrough
        case .down where holdDown:
            guard let key = freshTrigger(event) else {
                return isChordKey(event) ? restart(event) : .passThrough
            }
            phase = .fired(triggerKey: key, holdDown: true)
            return .toggle(keyCode: key)
        case .down where isChordKey(event):
            return restart(event)
        case .down:
            return .passThrough
        case let .up(keyCode):
            let releasesTrigger = keyCode == triggerKey
            let releasesHold = keyCode == layer.holdKey && holdDown
            guard releasesTrigger || releasesHold else { return .passThrough }
            let stillTrigger = releasesTrigger ? nil : triggerKey
            let stillHold = holdDown && !releasesHold
            phase = stillTrigger != nil || stillHold
                ? .fired(triggerKey: stillTrigger, holdDown: stillHold) : .idle
            return .swallow
        }
    }

    private mutating func restart(_ event: KeyEvent) -> ChordAction {
        phase = .idle
        return handleIdle(event)
    }

    private func isChordKey(_ event: KeyEvent) -> Bool {
        if case let .down(keyCode, _, _, _) = event { return keyCode == layer.holdKey }
        return false
    }

    /// - Returns: the key code when the event is a fresh press of a target key with the layer's Shift state.
    private func freshTrigger(_ event: KeyEvent) -> Int64? {
        guard case let .down(keyCode, _, _, _) = event, layer.targets[keyCode] != nil,
            isFreshPress(event, of: keyCode)
        else { return nil }
        return keyCode
    }

    private func isFreshPress(_ event: KeyEvent, of key: Int64) -> Bool {
        guard case let .down(keyCode, shift, otherModifiers, isAutorepeat) = event else {
            return false
        }
        return keyCode == key && shift == layer.shift && !otherModifiers && !isAutorepeat
    }
}
