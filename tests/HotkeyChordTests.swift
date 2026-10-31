import Foundation

// Minimal test runner, compiled together with Sources/HotkeyChord.swift, HotkeyTarget.swift
// and Config.swift.
var failures = 0

let space: Int64 = 49
let tab: Int64 = 48
let tKey: Int64 = 17
let rKey: Int64 = 15
let otherKey: Int64 = 1  // S: not a target

func down(_ key: Int64, shift: Bool = true, other: Bool = false, repeated: Bool = false)
    -> KeyEvent
{
    .down(keyCode: key, shift: shift, otherModifiers: other, isAutorepeat: repeated)
}

/// Feeds events to a fresh chord and compares the actions it returns.
func expect(
    _ name: String, _ events: [KeyEvent], _ expected: [ChordAction],
    layer: ChordLayer = Config.layers[0]
) {
    var chord = HotkeyChord(layer: layer)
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
            [.swallow, .toggle(keyCode: tKey), .swallow, .swallow])
        expect("releasing Space before T is also eaten",
            [down(space), down(tKey), .up(keyCode: space), .up(keyCode: tKey)],
            [.swallow, .toggle(keyCode: tKey), .swallow, .swallow])
        expect("held chord repeats are eaten",
            [down(space), down(space, repeated: true), down(tKey), down(tKey, repeated: true)],
            [.swallow, .swallow, .toggle(keyCode: tKey), .swallow])
        expect("T again with Space still held toggles back",
            [down(space), down(tKey), .up(keyCode: tKey), down(tKey)],
            [.swallow, .toggle(keyCode: tKey), .swallow, .toggle(keyCode: tKey)])
        expect("Shift+Space alone still reaches the app",
            [down(space), .up(keyCode: space)],
            [.swallow, .replayHeldThenPass])
        expect("Shift+Space then another key replays the space first",
            [down(space), down(otherKey), .up(keyCode: space)],
            [.swallow, .replayHeldThenPass, .passThrough])
        expect("Space then lowercase t is typing",
            [down(space), down(tKey, shift: false)],
            [.swallow, .replayHeldThenPass])
        expect("Shift+T without Space types a capital T",
            [down(tKey), .up(keyCode: tKey)], [.passThrough, .passThrough])
        expect("plain Space is untouched",
            [down(space, shift: false), .up(keyCode: space)], [.passThrough, .passThrough])
        expect("Cmd+Shift+Space is untouched",
            [down(space, other: true)], [.passThrough])
        expect("modifier added before T replays the space",
            [down(space), down(tKey, other: true)], [.swallow, .replayHeldThenPass])
        expect("other key-up while Space is held passes",
            [down(space), .up(keyCode: otherKey), down(tKey)],
            [.swallow, .passThrough, .toggle(keyCode: tKey)])
        expect("chord re-arms after a full release",
            [down(space), down(tKey), .up(keyCode: tKey), .up(keyCode: space), down(space)],
            [.swallow, .toggle(keyCode: tKey), .swallow, .swallow, .swallow])
        expect("typing after the chord passes",
            [down(space), down(tKey), .up(keyCode: tKey), .up(keyCode: space), down(otherKey)],
            [.swallow, .toggle(keyCode: tKey), .swallow, .swallow, .passThrough])
        expect("Shift+Space+R is not a chord",
            [down(space), down(rKey)], [.swallow, .replayHeldThenPass])
        let tabLayer = Config.layers[1]
        for key: Int64 in [17, 15, 31, 2, 0, 14] where tabLayer.targets[key] == nil {
            print("FAIL Tab layer: key code \(key) has no target"); failures += 1
        }
        expect("Tab+R toggles R's target and eats every key",
            [down(tab, shift: false), down(rKey, shift: false), .up(keyCode: rKey), .up(keyCode: tab)],
            [.swallow, .toggle(keyCode: rKey), .swallow, .swallow], layer: tabLayer)
        expect("Tab alone still reaches the app on release",
            [down(tab, shift: false), .up(keyCode: tab)],
            [.swallow, .replayHeldThenPass], layer: tabLayer)
        expect("Tab then a non-target key types both",
            [down(tab, shift: false), down(otherKey, shift: false)],
            [.swallow, .replayHeldThenPass], layer: tabLayer)
        expect("Shift+Tab is untouched",
            [down(tab)], [.passThrough], layer: tabLayer)
        expect("Tab, R, then O while Tab is held toggles both",
            [down(tab, shift: false), down(rKey, shift: false), .up(keyCode: rKey),
                down(31, shift: false)],
            [.swallow, .toggle(keyCode: rKey), .swallow, .toggle(keyCode: 31)], layer: tabLayer)
        exit(failures == 0 ? 0 : 1)
    }
}
