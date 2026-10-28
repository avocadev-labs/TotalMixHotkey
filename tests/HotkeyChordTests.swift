import Foundation

// Minimal test runner, compiled together with Sources/HotkeyChord.swift and Config.swift.
var failures = 0

let space = Config.chordKeyCode
let tKey = Config.triggerKeyCode
let aKey: Int64 = 0

func down(_ key: Int64, shift: Bool = true, other: Bool = false, repeated: Bool = false)
    -> KeyEvent
{
    .down(keyCode: key, shift: shift, otherModifiers: other, isAutorepeat: repeated)
}

/// Feeds events to a fresh chord and compares the actions it returns.
func expect(_ name: String, _ events: [KeyEvent], _ expected: [ChordAction]) {
    var chord = HotkeyChord()
    let actual = events.map { chord.handle($0) }
    if actual == expected {
        print("PASS \(name)")
    } else {
        print("FAIL \(name): got \(actual), expected \(expected)")
        failures += 1
    }
}

@main
enum HotkeyChordTests {
    static func main() {
        expect("Shift+Space+T toggles and eats every key",
            [down(space), down(tKey), .up(keyCode: tKey), .up(keyCode: space)],
            [.swallow, .toggleTotalMix, .swallow, .swallow])
        expect("releasing Space before T is also eaten",
            [down(space), down(tKey), .up(keyCode: space), .up(keyCode: tKey)],
            [.swallow, .toggleTotalMix, .swallow, .swallow])
        expect("held chord repeats are eaten",
            [down(space), down(space, repeated: true), down(tKey), down(tKey, repeated: true)],
            [.swallow, .swallow, .toggleTotalMix, .swallow])
        expect("T again with Space still held toggles back",
            [down(space), down(tKey), .up(keyCode: tKey), down(tKey)],
            [.swallow, .toggleTotalMix, .swallow, .toggleTotalMix])
        expect("Shift+Space alone still reaches the app",
            [down(space), .up(keyCode: space)],
            [.swallow, .replaySpaceThenPass])
        expect("Shift+Space then another key replays the space first",
            [down(space), down(aKey), .up(keyCode: space)],
            [.swallow, .replaySpaceThenPass, .passThrough])
        expect("Space then lowercase t is typing",
            [down(space), down(tKey, shift: false)],
            [.swallow, .replaySpaceThenPass])
        expect("Shift+T without Space types a capital T",
            [down(tKey), .up(keyCode: tKey)], [.passThrough, .passThrough])
        expect("plain Space is untouched",
            [down(space, shift: false), .up(keyCode: space)], [.passThrough, .passThrough])
        expect("Cmd+Shift+Space is untouched",
            [down(space, other: true)], [.passThrough])
        expect("modifier added before T replays the space",
            [down(space), down(tKey, other: true)], [.swallow, .replaySpaceThenPass])
        expect("other key-up while Space is held passes",
            [down(space), .up(keyCode: aKey), down(tKey)],
            [.swallow, .passThrough, .toggleTotalMix])
        expect("chord re-arms after a full release",
            [down(space), down(tKey), .up(keyCode: tKey), .up(keyCode: space), down(space)],
            [.swallow, .toggleTotalMix, .swallow, .swallow, .swallow])
        expect("typing after the chord passes",
            [down(space), down(tKey), .up(keyCode: tKey), .up(keyCode: space), down(aKey)],
            [.swallow, .toggleTotalMix, .swallow, .swallow, .passThrough])
        exit(failures == 0 ? 0 : 1)
    }
}
