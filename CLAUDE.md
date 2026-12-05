# TotalMix Hotkey

Swift background agent for macOS (LaunchAgent, no Dock icon) that turns global key chords into
"show or hide this app": Shift+Space+T toggles RME TotalMix FX, and Tab+T/R/O/D/A/E toggle
TotalMix, the Rytm/Octa/Deluge monitor panels, Avocado.wav and EVIL PET Studio from any app.
It only changes window visibility and focus; it never sends keys, MIDI or OSC to the targets.

## Commands

| Task | Command |
|---|---|
| Test + build (`build/TotalMix Hotkey.app`) | `./build.sh 2>&1 \| tail -n 20` |
| Install to `~/Applications` + reload LaunchAgent | `./build.sh --install` |
| Agent status | `launchctl print gui/$(id -u)/com.dor.totalmix-hotkey \| head -n 5` |
| Agent log | `tail -n 20 /tmp/com.dor.totalmix-hotkey.log` |

`build.sh` compiles and runs the tests first; a failing test aborts the build. CI
(`.github/workflows/ci.yml`, macos-15) runs the same script. No formatter or linter is set up.

## Structure

```
Sources/main.swift          entry: activation policy, Accessibility prompt, arms the tap
Sources/Config.swift        all tunables: chord layers, key codes, bundle IDs, app paths
Sources/HotkeyTarget.swift  HotkeyTarget (.app / .monitorPanel) and ChordLayer types
Sources/HotkeyChord.swift   pure chord state machine (KeyEvent -> ChordAction), no CoreGraphics
Sources/HotkeyTap.swift     CGEvent tap; feeds HotkeyChord, replays held-back keys
Sources/AppActivator.swift  shows/hides apps, posts panel-toggle notifications
tests/HotkeyChordTests.swift  hand-rolled test runner (PASS/FAIL lines, exit 1 on failure)
Resources/                  Info.plist and the LaunchAgent plist template (__APP__ placeholder)
```

Flow: `HotkeyTap` -> `HotkeyChord` -> `HotkeyTarget` from `Config.layers` -> `AppActivator`.

## Conventions

- Built with `swiftc` directly, not SwiftPM: Swift 5, `-warnings-as-errors`, arm64 macOS 14.
- Tests link only `Config`, `HotkeyTarget` and `HotkeyChord`; keep those free of AppKit and
  CoreGraphics. A new testable file must be added to the test compile line in `build.sh`.
- Add tests as `expect(name, events, expectedActions)` cases in `tests/HotkeyChordTests.swift`.
- Change behaviour in `Config.swift`, not at call sites. Keys are physical key codes
  (T=17, Space=49, Tab=48) so the Hebrew layout works.
- `///` doc comments on types and functions, with `- Parameter` / `- Returns`; `//` comments
  explain why. Log with `NSLog("TotalMixHotkey: ...")`.
- Never send input to TotalMix, and hide it rather than quit it: quitting drops the ARC USB.
- Panels toggle via distributed notification `local.monitor.togglePanel` (object = machine id);
  a monitor app that is not running is launched with `--show-<machine>`.

## Gotchas

- Needs Accessibility permission; the agent polls every 2 s and arms itself once granted.
- `build.sh` signs with the local identity "USB Instrument Monitor Dev" when it exists, else
  ad-hoc. Ad-hoc re-signing voids the Accessibility grant (toggle it off and on).
- A lone Shift+Space or Tab is held back and replayed on release; Tab does not auto-repeat.
- Secure input (password fields) hides keys from every event tap.
- `/tmp/com.dor.totalmix-hotkey.log` is stderr from the installed agent, not the build.
