# TotalMix Hotkey

Background agent: **Shift + T** brings RME TotalMix FX to the front from any app (Ableton
Live included), even when TotalMix is hidden or minimized. If it is not running, it is launched.

Press **Shift + T again** while TotalMix is in front to hide it. It keeps running, so the ARC
USB stays live.

It only changes window visibility and focus. It never sends keys, MIDI or OSC to TotalMix, so
routing, snapshots and ARC USB assignments are untouched.

## When Shift + T does NOT trigger (types a normal capital T)

| Situation | Why |
|---|---|
| Focus is a text field, text area, search or combo box, or any element with an editable text selection | typing |
| Another key was pressed less than 0.6 s before | mid-sentence capital T |
| Command, Control, Option, Fn or Caps Lock is also held | other apps' shortcuts stay intact |
| TotalMix is in front and you are typing in it (text field or within 0.6 s) | lets you type names inside TotalMix |
| Secure input is on (password fields) | macOS hides keys from all event taps |

The T key is matched by physical key code (17), so it works with the Hebrew layout too.
Tunables (typing window, roles, TotalMix path) live in `Sources/Config.swift`.

Known edge: an app that draws its own text box without exposing it to Accessibility, where
you pause for more than 0.6 s before typing a capital T, will get TotalMix instead.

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
