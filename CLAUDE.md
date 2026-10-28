# TotalMix Hotkey

Swift background agent: Shift+T brings TotalMix FX forward unless the user is typing.

| Task | Command |
|---|---|
| Test + build | `./build.sh 2>&1 \| tail -n 20` |
| Install + reload agent | `./build.sh --install` |
| Agent log | `tail -n 20 /tmp/com.dor.totalmix-hotkey.log` |

- Built with `swiftc` directly (SwiftPM is broken on this machine); warnings are errors.
- `Sources/TypingGuard.swift` is the pure decision function; tests in `tests/` cover it.
- Never send input to TotalMix: routing and ARC USB assignments must stay untouched.
