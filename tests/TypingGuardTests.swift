import Foundation

// Minimal test runner, compiled together with Sources/TypingGuard.swift and Config.swift.
var failures = 0

func expect(_ name: String, _ actual: KeyDecision, _ expected: KeyDecision) {
    if actual == expected {
        print("PASS \(name)")
    } else {
        print("FAIL \(name): got \(actual), expected \(expected)")
        failures += 1
    }
}

func context(
    keyCode: Int64 = Config.triggerKeyCode, shift: Bool = true, otherModifiers: Bool = false,
    isAutorepeat: Bool = false, gap: TimeInterval? = 5, textInput: Bool = false,
    totalMixFront: Bool = false
) -> KeyContext {
    KeyContext(
        keyCode: keyCode, shift: shift, otherModifiers: otherModifiers,
        isAutorepeat: isAutorepeat, secondsSincePreviousKey: gap, focusIsTextInput: textInput,
        totalMixIsFrontmost: totalMixFront)
}

@main
enum TypingGuardTests {
    static func main() {
        expect("deliberate Shift+T triggers", decide(context(), previousTriggered: false), .trigger)
        expect("first key since launch triggers",
            decide(context(gap: nil), previousTriggered: false), .trigger)
        expect("plain t types", decide(context(shift: false), previousTriggered: false), .passThrough)
        expect("other key ignored", decide(context(keyCode: 0), previousTriggered: false), .passThrough)
        expect("Cmd/Ctrl/Opt+Shift+T untouched",
            decide(context(otherModifiers: true), previousTriggered: false), .passThrough)
        expect("capital T in text field types",
            decide(context(textInput: true), previousTriggered: false), .passThrough)
        expect("capital T mid-typing burst types",
            decide(context(gap: 0.2), previousTriggered: false), .passThrough)
        expect("second Shift+T hides TotalMix",
            decide(context(totalMixFront: true), previousTriggered: false), .hide)
        expect("capital T in a TotalMix name field types",
            decide(context(textInput: true, totalMixFront: true), previousTriggered: false),
            .passThrough)
        expect("capital T while typing in TotalMix types",
            decide(context(gap: 0.2, totalMixFront: true), previousTriggered: false), .passThrough)
        expect("held hotkey repeat swallowed",
            decide(context(isAutorepeat: true), previousTriggered: true), .swallow)
        expect("held typed T keeps repeating",
            decide(context(isAutorepeat: true), previousTriggered: false), .passThrough)
        exit(failures == 0 ? 0 : 1)
    }
}
