import AppKit
import CoreGraphics

/// Session-wide keyboard event tap that turns each `Config.layers` chord (Shift + Space + T,
/// Tab + R, ...) into "show or hide that key's target" in every app, and lets every other keystroke through unchanged and in order.
final class HotkeyTap {
    private static let otherModifiers: CGEventFlags = [
        .maskCommand, .maskControl, .maskAlternate, .maskSecondaryFn, .maskAlphaShift,
    ]

    private var tap: CFMachPort?
    private var chords = Config.layers.map { HotkeyChord(layer: $0) }
    /// Per layer, the hold key-down being held back, replayed if the chord does not complete.
    private var heldKeys = [CGEvent?](repeating: nil, count: Config.layers.count)

    /// Installs the tap on the current run loop.
    /// - Returns: false when macOS refuses the tap (Accessibility permission missing).
    func start() -> Bool {
        let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        let callback: CGEventTapCallBack = { proxy, type, event, refcon in
            let tap = Unmanaged<HotkeyTap>.fromOpaque(refcon!).takeUnretainedValue()
            return tap.handle(proxy: proxy, type: type, event: event)
        }
        guard
            let port = CGEvent.tapCreate(
                tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                eventsOfInterest: CGEventMask(mask), callback: callback,
                userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return false }
        tap = port
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        return true
    }

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent)
        -> Unmanaged<CGEvent>?
    {
        guard let keyEvent = Self.keyEvent(type: type, event: event) else {
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                // Key-ups may have been lost while disabled; never stay stuck mid-chord.
                for index in chords.indices { chords[index].reset() }
                heldKeys = heldKeys.map { _ in nil }
                if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            }
            return Unmanaged.passUnretained(event)
        }
        // A layer mid-chord sees the event first; the first layer that acts on it wins.
        let order = chords.indices.sorted { chords[$0].phase != .idle && chords[$1].phase == .idle }
        for index in order {
            if let result = handle(keyEvent, event, layer: index, proxy: proxy) { return result }
        }
        return Unmanaged.passUnretained(event)
    }

    /// Feeds one event to one layer.
    /// - Returns: nil when the layer lets the event pass untouched, else the tap's result.
    private func handle(
        _ keyEvent: KeyEvent, _ event: CGEvent, layer index: Int, proxy: CGEventTapProxy
    ) -> Unmanaged<CGEvent>?? {
        let wasIdle = chords[index].phase == .idle
        switch chords[index].handle(keyEvent) {
        case .passThrough:
            return nil
        case .swallow:
            if wasIdle, chords[index].phase == .keyHeld { heldKeys[index] = event.copy() }
            return .some(nil)
        case .replayHeldThenPass:
            // tapPostEvent enters the stream right after this tap, ahead of the returned event.
            heldKeys[index]?.tapPostEvent(proxy)
            heldKeys[index] = nil
            return Unmanaged.passUnretained(event)
        case let .toggle(keyCode):
            heldKeys[index] = nil
            if let target = chords[index].layer.targets[keyCode] {
                DispatchQueue.main.async { AppActivator.toggle(target) }
            }
            return .some(nil)
        }
    }

    private static func keyEvent(type: CGEventType, event: CGEvent) -> KeyEvent? {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        switch type {
        case .keyDown:
            return .down(
                keyCode: keyCode,
                shift: event.flags.contains(.maskShift),
                otherModifiers: !event.flags.isDisjoint(with: otherModifiers),
                isAutorepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0)
        case .keyUp:
            return .up(keyCode: keyCode)
        default:
            return nil
        }
    }
}
