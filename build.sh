#!/bin/zsh
# Builds build/TotalMix Hotkey.app and runs the tests. Usage: ./build.sh [--install]
#   --install  copies the app to ~/Applications and (re)loads the login LaunchAgent
set -euo pipefail
cd "$(dirname "$0")"

INSTALL=0
for arg in "$@"; do
  case "$arg" in
    --install) INSTALL=1 ;;
    *) echo "unknown option: $arg" >&2; exit 1 ;;
  esac
done

# swiftc directly: SwiftPM's manifest library is broken on some Command Line Tools installs.
SDK_DIR=/Library/Developer/CommandLineTools/SDKs
SDK="${SDKROOT:-}"
if [[ -z "$SDK" ]]; then
  for candidate in MacOSX26.5.sdk MacOSX26.sdk MacOSX15.2.sdk MacOSX.sdk; do
    [[ -d "$SDK_DIR/$candidate" ]] && { SDK="$SDK_DIR/$candidate"; break; }
  done
fi
SWIFTC=(swiftc -swift-version 5 -warnings-as-errors -sdk "$SDK" -target arm64-apple-macos14.0)
mkdir -p build

"${SWIFTC[@]}" -parse-as-library -o build/tests Sources/Config.swift Sources/HotkeyChord.swift \
  tests/HotkeyChordTests.swift
build/tests | grep -v '^PASS' || true
build/tests > /dev/null

APP="build/TotalMix Hotkey.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
"${SWIFTC[@]}" -O -module-name TotalMixHotkey -o "$APP/Contents/MacOS/TotalMixHotkey" Sources/*.swift
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign "${SIGN_IDENTITY:--}" "$APP"
echo "built $APP"

(( INSTALL )) || exit 0
DEST="$HOME/Applications/TotalMix Hotkey.app"
AGENT="$HOME/Library/LaunchAgents/com.dor.totalmix-hotkey.plist"
launchctl bootout "gui/$(id -u)/com.dor.totalmix-hotkey" 2>/dev/null || true
rm -rf "$DEST"
cp -R "$APP" "$DEST"
sed "s|__APP__|$DEST|" Resources/com.dor.totalmix-hotkey.plist > "$AGENT"
launchctl bootstrap "gui/$(id -u)" "$AGENT"
echo "installed $DEST and loaded $AGENT"
