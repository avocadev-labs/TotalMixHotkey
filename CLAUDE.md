# TotalMix Hotkey

Swift background agent: Shift + Space + T toggles TotalMix FX; Tab + T/R/O/D/A/E toggle
TotalMix, Rytm/Octa/Deluge monitor panels, Avocado.wav and EVIL PET Studio from any app.

| Task | Command |
|---|---|
| Test + build | `./build.sh 2>&1 \| tail -n 20` |
| Install + reload agent | `./build.sh --install` |
| Agent log | `tail -n 20 /tmp/com.dor.totalmix-hotkey.log` |

- Built with `swiftc` directly (SwiftPM is broken on this machine); warnings are errors.
- `Sources/HotkeyChord.swift` is the pure chord state machine; tests in `tests/` cover it.
- Panel toggles need the monitor app (Documents/ChatGPT/SNAPS חלונות/Deluge USB Monitor) to
  observe `local.monitor.togglePanel`.
- Never send input to TotalMix: routing and ARC USB assignments must stay untouched.
