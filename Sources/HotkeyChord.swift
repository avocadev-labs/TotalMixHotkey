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
    /// Post the held-back Space key-down first, then let this event through, so a Shift+Space
    /// that did not become the hotkey still reaches the app, in order.
    case replaySpaceThenPass
    /// Drop the event and show TotalMix (or hide it when it is already in front).
    case toggleTotalMix
}

/// Recognises Shift + Space + T: Shift held, Space held, then T. A Shift+Space key-down is held
/// back until it is clear whether T follows; anything else releases it unchanged.
struct HotkeyChord {
    enum Phase: Equatable {
        case idle
        /// Shift+Space went down and was held back.
        case spaceHeld
        /// The hotkey fired; the listed keys are still down and their repeats/releases are eaten.
        case fired(triggerDown: Bool, spaceDown: Bool)
    }

    private(set) var phase: Phase = .idle

    /// Advances the chord by one event.
    /// - Parameter event: the key-down or key-up just received.
    /// - Returns: what the event tap should do with that event.
    mutating func handle(_ event: KeyEvent) -> ChordAction {
        switch phase {
        case .idle: return handleIdle(event)
        case .spaceHeld: return handleSpaceHeld(event)
        case let .fired(triggerDown, spaceDown):
            return handleFired(event, triggerDown: triggerDown, spaceDown: spaceDown)
        }
    }

    /// Forgets any partial chord, e.g. after macOS disabled the tap and key-ups may be lost.
    mutating func reset() {
        phase = .idle
    }

    private mutating func handleIdle(_ event: KeyEvent) -> ChordAction {
        guard Self.isFreshShiftPress(event, of: Config.chordKeyCode) else { return .passThrough }
        phase = .spaceHeld
        return .swallow
    }

    private mutating func handleSpaceHeld(_ event: KeyEvent) -> ChordAction {
        if case let .down(keyCode, _, _, isAutorepeat) = event,
            keyCode == Config.chordKeyCode, isAutorepeat
        {
            return .swallow
        }
        if Self.isFreshShiftPress(event, of: Config.triggerKeyCode) {
            phase = .fired(triggerDown: true, spaceDown: true)
            return .toggleTotalMix
        }
        if case let .up(keyCode) = event, keyCode != Config.chordKeyCode {
            return .passThrough
        }
        phase = .idle
        return .replaySpaceThenPass
    }

    private mutating func handleFired(_ event: KeyEvent, triggerDown: Bool, spaceDown: Bool)
        -> ChordAction
    {
        switch event {
        case let .down(keyCode, _, _, isAutorepeat) where isAutorepeat:
            let held =
                (keyCode == Config.triggerKeyCode && triggerDown)
                || (keyCode == Config.chordKeyCode && spaceDown)
            return held ? .swallow : .passThrough
        case .down where spaceDown && Self.isFreshShiftPress(event, of: Config.triggerKeyCode):
            phase = .fired(triggerDown: true, spaceDown: true)
            return .toggleTotalMix
        case let .down(keyCode, _, _, _) where keyCode == Config.chordKeyCode:
            phase = .idle
            return handleIdle(event)
        case .down:
            return .passThrough
        case let .up(keyCode):
            let releasesTrigger = keyCode == Config.triggerKeyCode && triggerDown
            let releasesSpace = keyCode == Config.chordKeyCode && spaceDown
            guard releasesTrigger || releasesSpace else { return .passThrough }
            let stillTrigger = triggerDown && !releasesTrigger
            let stillSpace = spaceDown && !releasesSpace
            phase = stillTrigger || stillSpace
                ? .fired(triggerDown: stillTrigger, spaceDown: stillSpace) : .idle
            return .swallow
        }
    }

    private static func isFreshShiftPress(_ event: KeyEvent, of key: Int64) -> Bool {
        guard case let .down(keyCode, shift, otherModifiers, isAutorepeat) = event else {
            return false
        }
        return keyCode == key && shift && !otherModifiers && !isAutorepeat
    }
}
