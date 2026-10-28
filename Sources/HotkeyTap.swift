import AppKit
import CoreGraphics

/// Session-wide keyboard event tap that turns a deliberate Shift+T into "show TotalMix"
/// and lets every other keystroke, including typed capital T's, through unchanged.
final class HotkeyTap {
    private static let otherModifiers: CGEventFlags = [
        .maskCommand, .maskControl, .maskAlternate, .maskSecondaryFn, .maskAlphaShift,
    ]

    private var tap: CFMachPort?
    private var lastKeyDown: Date?
    private var lastTriggerConsumed = false
    private var swallowNextTriggerKeyUp = false

    /// Installs the tap on the current run loop.
    /// - Returns: false when macOS refuses the tap (Accessibility permission missing).
    func start() -> Bool {
        let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        let callback: CGEventTapCallBack = { _, type, event, refcon in
            let tap = Unmanaged<HotkeyTap>.fromOpaque(refcon!).takeUnretainedValue()
            return tap.handle(type: type, event: event)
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

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        case .keyUp:
            return handleKeyUp(event)
        case .keyDown:
            return handleKeyDown(event)
        default:
            return Unmanaged.passUnretained(event)
        }
    }

    /// Swallows the key-up of a consumed hotkey so no stray T release reaches any app.
    private func handleKeyUp(_ event: CGEvent) -> Unmanaged<CGEvent>? {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        guard swallowNextTriggerKeyUp, keyCode == Config.triggerKeyCode else {
            return Unmanaged.passUnretained(event)
        }
        swallowNextTriggerKeyUp = false
        return nil
    }

    private func handleKeyDown(_ event: CGEvent) -> Unmanaged<CGEvent>? {
        let now = Date()
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let isAutorepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        let gap = lastKeyDown.map { now.timeIntervalSince($0) }
        if !isAutorepeat { lastKeyDown = now }

        let flags = event.flags
        let shift = flags.contains(.maskShift)
        let otherModifiers = !flags.isDisjoint(with: Self.otherModifiers)
        // Accessibility is only queried for a fresh, bare Shift+T; every other key stays cheap.
        let needsFocusCheck =
            keyCode == Config.triggerKeyCode && shift && !otherModifiers && !isAutorepeat
        let context = KeyContext(
            keyCode: keyCode,
            shift: shift,
            otherModifiers: otherModifiers,
            isAutorepeat: isAutorepeat,
            secondsSincePreviousKey: gap,
            focusIsTextInput: needsFocusCheck && FocusInspector.focusIsTextInput(),
            totalMixIsFrontmost: needsFocusCheck && TotalMixActivator.isFrontmost())

        let decision = decide(context, previousTriggered: lastTriggerConsumed)
        if keyCode == Config.triggerKeyCode && !isAutorepeat {
            lastTriggerConsumed = decision == .trigger || decision == .hide
        }
        switch decision {
        case .passThrough:
            return Unmanaged.passUnretained(event)
        case .swallow:
            return nil
        case .trigger:
            return consume { TotalMixActivator.bringToFront() }
        case .hide:
            return consume { TotalMixActivator.hide() }
        }
    }

    /// Swallows the hotkey and runs its action after the tap returns, so input never stalls.
    private func consume(_ action: @escaping () -> Void) -> Unmanaged<CGEvent>? {
        swallowNextTriggerKeyUp = true
        DispatchQueue.main.async(execute: action)
        return nil
    }
}
