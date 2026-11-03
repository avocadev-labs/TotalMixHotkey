# TotalMix Hotkey

Background agent with two chord layers that work from any app (Live, text fields, browsers):

| Chord | Shows / hides |
|---|---|
| Shift+Space+T or Tab+T | RME TotalMix FX |
| Tab+R / Tab+O / Tab+D | Rytm / Octatrack / Deluge panel in its menu-bar app |
| Tab+A / Tab+E | Avocado.wav / EVIL PET Studio |

Hold the first key(s), press the letter; press again to hide (TotalMix keeps running so ARC USB stays live).
It only changes visibility and focus; it never sends keys, MIDI or OSC to the targets.

Status: installed from branch `worktree-shift-t` (the default branch is only the initial commit).

## Build / install

```sh
./build.sh            # chord tests + build/TotalMix Hotkey.app
./build.sh --install  # copy to ~/Applications, load LaunchAgent com.dor.totalmix-hotkey
```

Requirements: macOS 14+, Command Line Tools (MacOSX SDK). Grant Accessibility to "TotalMix Hotkey" on first run
and again after rebuilds that re-sign ad-hoc. Layers and key codes: `Sources/Config.swift`. Log: `/tmp/com.dor.totalmix-hotkey.log`.
