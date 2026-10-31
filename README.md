# TotalMix Hotkey

Background agent with two chord layers that work from any app (Ableton Live, text fields,
browsers, everything):

| Chord | Shows / hides |
|---|---|
| **Shift + Space + T** or **Tab + T** | RME TotalMix FX |
| **Tab + R** | Rytm panel in Elektron.app's menu bar |
| **Tab + O** | Octatrack panel in Elektron.app's menu bar |
| **Tab + D** | Deluge panel in DLG.app's menu bar |
| **Tab + A** | Avocado.wav |
| **Tab + E** | EVIL PET Studio |

Hold the first key(s), press the letter. Press the letter again while its target is in front to
hide it (TotalMix keeps running, so the ARC USB stays live). Apps that are not running are
launched. Menu-bar panels are toggled via the distributed notification
`local.monitor.togglePanel` (object = `rytm` / `octa` / `deluge`); a stopped monitor app is
launched with `--show-<machine>`.

It only changes window visibility and focus. It never sends keys, MIDI or OSC to the targets, so
e.g. TotalMix routing, snapshots and ARC USB assignments are untouched.

## How Shift + Space stays usable

While Shift is held, a Space press is held back until it is clear whether T follows. If you
release Space or press any other key instead, the held Space is replayed first, so Shift+Space
still types a space, or does its usual job (e.g. continue playback in Ableton Live). The only
difference is that a lone Shift+Space now acts on release instead of on press.

Tab works the same way: a Tab press is held back until it is clear whether a target letter
follows, so a lone Tab still works, on release. Holding Tab no longer auto-repeats, and Shift+Tab
is untouched.

| Not the hotkey | Result |
|---|---|
| Shift + T without Space | normal capital T |
| Space then lowercase t | normal typing |
| Command, Control, Option, Fn or Caps Lock also held | other apps' shortcuts stay intact |
| Secure input on (password fields) | macOS hides keys from all event taps |

Keys are matched by physical key code (T = 17, Space = 49, Tab = 48), so it works with the
Hebrew layout too. Layers, key codes and target paths live in `Sources/Config.swift`.

## Build / install

```sh
./build.sh            # tests + build/TotalMix Hotkey.app
./build.sh --install  # copy to ~/Applications, load LaunchAgent com.dor.totalmix-hotkey
```

First run: grant **System Settings → Privacy & Security → Accessibility → TotalMix Hotkey**.
The agent arms itself within 2 s of the grant, no relaunch needed. A rebuild re-signs ad-hoc,
so after reinstalling you may need to toggle the permission off and on.

Uninstall: `launchctl bootout gui/$(id -u)/com.dor.totalmix-hotkey`, then delete
`~/Library/LaunchAgents/com.dor.totalmix-hotkey.plist` and `~/Applications/TotalMix Hotkey.app`.

Log: `/tmp/com.dor.totalmix-hotkey.log`.
