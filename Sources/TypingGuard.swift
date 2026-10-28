import Foundation

/// Everything the guard needs to know about one key-down event. Kept free of CoreGraphics
/// types so the decision logic is a pure, testable function.
struct KeyContext {
    let keyCode: Int64
    let shift: Bool
    /// Command, Control, Option, Fn or Caps Lock held.
    let otherModifiers: Bool
    let isAutorepeat: Bool
    /// Seconds since the previous non-modifier key-down, or nil if there was none.
    let secondsSincePreviousKey: TimeInterval?
    let focusIsTextInput: Bool
    let totalMixIsFrontmost: Bool
}

enum KeyDecision: Equatable {
    /// Let the keystroke reach the focused app untouched.
    case passThrough
    /// Swallow the keystroke and bring TotalMix forward.
    case trigger
    /// Swallow the keystroke and hide TotalMix (second press while it is in front).
    case hide
    /// Swallow an autorepeat of a keystroke that already triggered.
    case swallow
}

/// Decides whether a key-down is the Shift+T hotkey or ordinary typing.
/// - Parameter context: the event and focus state at the moment of the key press.
/// - Parameter previousTriggered: whether the last T key-down was consumed as the hotkey.
/// - Returns: what the event tap should do with the event.
func decide(_ context: KeyContext, previousTriggered: Bool) -> KeyDecision {
    guard context.keyCode == Config.triggerKeyCode, context.shift, !context.otherModifiers else {
        return .passThrough
    }
    if context.isAutorepeat {
        return previousTriggered ? .swallow : .passThrough
    }
    if context.focusIsTextInput {
        return .passThrough
    }
    if let gap = context.secondsSincePreviousKey, gap < Config.typingWindow {
        return .passThrough
    }
    return context.totalMixIsFrontmost ? .hide : .trigger
}
