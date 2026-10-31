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

"${SWIFTC[@]}" -parse-as-library -o build/tests Sources/Config.swift Sources/HotkeyTarget.swift Sources/HotkeyChord.swift \
  tests/HotkeyChordTests.swift
build/tests | grep -v '^PASS' || true
build/tests > /dev/null

APP="build/TotalMix Hotkey.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
"${SWIFTC[@]}" -O -module-name TotalMixHotkey -o "$APP/Contents/MacOS/TotalMixHotkey" Sources/*.swift
cp Resources/Info.plist "$APP/Contents/Info.plist"
# Ad-hoc signatures change on every build and silently void the Accessibility grant, so prefer
# the local self-signed identity when present: the grant then survives rebuilds.
LOCAL_IDENTITY="USB Instrument Monitor Dev"
if [[ -z "${SIGN_IDENTITY:-}" ]] && security find-identity -v -p codesigning | grep -q "\"$LOCAL_IDENTITY\""; then
  SIGN_IDENTITY="$LOCAL_IDENTITY"
fi
if ! codesign --force --sign "${SIGN_IDENTITY:--}" --identifier com.dor.totalmix-hotkey "$APP"; then
  # A locked keychain (e.g. a non-interactive shell) refuses the identity's private key.
  echo "warning: signing with '${SIGN_IDENTITY:-}' failed; ad-hoc signed, re-grant Accessibility" >&2
  codesign --force --sign - --identifier com.dor.totalmix-hotkey "$APP"
fi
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
