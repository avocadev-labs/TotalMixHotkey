# CLAUDE.md — TotalMix Hotkey

Coding guidelines: @~/private-projects/claude-infra/global/guidelines/swift.md

Background macOS agent: Shift+Space+T toggles RME TotalMix FX; Tab+T/R/O/D/A/E toggle TotalMix, the
Rytm/Octa/Deluge monitor panels, Avocado.wav and EVIL PET Studio from any app. It only changes window
visibility and focus. Stack: Swift 5, CGEventTap, LaunchAgent, built with `swiftc` (no SwiftPM).

Team rules (clean code, structure, token efficiency, git workflow) come from the global
`CLAUDE.md`; this file only adds what is specific to this project.

## Branches

- The default checkout branch `feature/shift-t-hotkey` (f680c24) is only the initial commit. Most advanced and
  INSTALLED: `worktree-shift-t` f15864d (Tab layer, chord state machine). Base new work on it.
- Do not touch existing `.claude/worktrees/*`; make a new worktree.

## Commands (quiet variants — always use these)

| Task | Command |
|---|---|
| Tests + build | `./build.sh 2>&1 \| tail -n 20` |
| Install + reload LaunchAgent | `./build.sh --install` |
| Agent log | `tail -n 20 /tmp/com.dor.totalmix-hotkey.log` |
| Agent status | `launchctl print gui/$(id -u)/com.dor.totalmix-hotkey \| head -n 20` |

## Architecture (one line)

`HotkeyTap` (event tap) feeds the pure `HotkeyChord` state machine, which resolves to a `HotkeyTarget` that `AppActivator` shows or hides.

## Where things live

```
Sources/  main.swift  Config.swift (layers, key codes, target paths)  HotkeyChord.swift (pure)
          HotkeyTap.swift  HotkeyTarget.swift  AppActivator.swift
tests/HotkeyChordTests.swift   Resources/   .github/workflows/ci.yml (runs ./build.sh)
```

## Conventions specific to this project

- `swiftc` directly; warnings are errors. `build.sh` compiles and runs the chord tests before building the app.
- Keys match by physical key code (T=17, Space=49, Tab=48) so the Hebrew layout works.
- Never send input to TotalMix: routing and ARC USB assignments must stay untouched. Second press hides, never quits
  (quitting TotalMix kills ARC USB).
- Panel toggles use the distributed notification `local.monitor.togglePanel` (rytm/octa/deluge); a stopped
  monitor app is launched with `--show-<machine>`.

## Workflow

- Plan/decisions: docs/PLAN.md and docs/DECISIONS.md once created by /plan-project.

## Gotchas

- Needs Accessibility permission; the agent arms itself within 2 s of the grant. Ad-hoc re-signing on rebuild drops it
  (toggle off/on). `build.sh` signs with "USB Instrument Monitor Dev" when the keychain is unlocked; background
  sessions fall back to ad-hoc, so install from the user's own terminal.
- Lone Shift+Space and lone Tab are replayed on release; Tab does not auto-repeat.
- Secure input (password fields) hides keys from every event tap.
