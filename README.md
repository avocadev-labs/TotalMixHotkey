# TotalMix Hotkey

Background agent: **Shift + Space + T** brings RME TotalMix FX to the front from any app
(Ableton Live, text fields, browsers, everything), even when TotalMix is hidden or minimized.
If it is not running, it is launched.

Hold **Shift**, hold **Space**, press **T**. Press **T** again (or the whole chord again) while
TotalMix is in front to hide it. It keeps running, so the ARC USB stays live.

It only changes window visibility and focus. It never sends keys, MIDI or OSC to TotalMix, so
routing, snapshots and ARC USB assignments are untouched.

## How Shift + Space stays usable

While Shift is held, a Space press is held back until it is clear whether T follows. If you
release Space or press any other key instead, the held Space is replayed first, so Shift+Space
still types a space, or does its usual job (e.g. continue playback in Ableton Live). The only
difference is that a lone Shift+Space now acts on release instead of on press.

| Not the hotkey | Result |
|---|---|
| Shift + T without Space | normal capital T |
| Space then lowercase t | normal typing |
| Command, Control, Option, Fn or Caps Lock also held | other apps' shortcuts stay intact |
| Secure input on (password fields) | macOS hides keys from all event taps |

Keys are matched by physical key code (T = 17, Space = 49), so it works with the Hebrew layout
too. Key codes and the TotalMix path live in `Sources/Config.swift`.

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
