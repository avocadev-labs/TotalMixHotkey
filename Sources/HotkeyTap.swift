import AppKit
import CoreGraphics

/// Session-wide keyboard event tap that turns Shift + Space + T into "show or hide TotalMix"
/// in every app, and lets every other keystroke through unchanged and in order.
final class HotkeyTap {
    private static let otherModifiers: CGEventFlags = [
        .maskCommand, .maskControl, .maskAlternate, .maskSecondaryFn, .maskAlphaShift,
    ]

    private var tap: CFMachPort?
    private var chord = HotkeyChord()
    /// The Shift+Space key-down being held back, replayed if the chord does not complete.
    private var heldSpace: CGEvent?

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
                chord.reset()
                heldSpace = nil
                if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            }
            return Unmanaged.passUnretained(event)
        }
        let wasIdle = chord.phase == .idle
        switch chord.handle(keyEvent) {
        case .passThrough:
            return Unmanaged.passUnretained(event)
        case .swallow:
            if wasIdle, chord.phase == .spaceHeld { heldSpace = event.copy() }
            return nil
        case .replaySpaceThenPass:
            // tapPostEvent enters the stream right after this tap, ahead of the returned event.
            if let space = heldSpace { space.tapPostEvent(proxy) }
            heldSpace = nil
            return Unmanaged.passUnretained(event)
        case .toggleTotalMix:
            heldSpace = nil
            let isFront = TotalMixActivator.isFrontmost()
            DispatchQueue.main.async {
                isFront ? TotalMixActivator.hide() : TotalMixActivator.bringToFront()
            }
            return nil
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
