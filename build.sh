#!/bin/bash
# Builds BatteryCap.app into build/BatteryCap.app.
# Usage: ./build.sh [--debug] [--install]
#   --install  copies the app to /Applications (replacing an older BatteryCap.app) and launches it.
set -euo pipefail
cd "$(dirname "$0")"

CONFIG=release
INSTALL=0
for arg in "$@"; do
	case "$arg" in
		--debug) CONFIG=debug ;;
		--install) INSTALL=1 ;;
		*) echo "Unknown option: $arg" >&2; exit 2 ;;
	esac
done

swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
APP="build/BatteryCap.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/BatteryCap" "$APP/Contents/MacOS/BatteryCap"
cp "$BIN_DIR/batterycapd" "$APP/Contents/MacOS/batterycapd"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp "Resources/com.hexwarrior6.batterycap.helper.plist" Resources/AppIcon.icns "$APP/Contents/Resources/"

codesign --force --sign - "$APP/Contents/MacOS/batterycapd" >/dev/null
codesign --force --sign - "$APP" >/dev/null
echo "Built $APP"

if [ "$INSTALL" = 1 ]; then
	pkill -x BatteryCap 2>/dev/null || true
	rm -rf /Applications/BatteryCap.app
	ditto "$APP" /Applications/BatteryCap.app
	open /Applications/BatteryCap.app
	echo "Installed /Applications/BatteryCap.app and launched it"
fi
