#!/bin/sh
# ./build.sh        test, build Pairs.app and install it in ~/Applications
# ./build.sh test   only run the engine tests
# Also makes build/Pairs.zip for a GitHub release.
set -e
cd "$(dirname "$0")"
APP=build/Pairs.app
ID=com.eftegarie.Pairs
SWIFTC="swiftc -swift-version 5 -module-cache-path build/module-cache"
mkdir -p build/module-cache

$SWIFTC -target arm64-apple-macos15 Sources/Engine.swift Tests/main.swift -o build/engine-tests
build/engine-tests
[ "$1" = "test" ] && exit 0

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
# Apple Silicon only.
$SWIFTC -O -target arm64-apple-macos15 Sources/*.swift -o "$APP/Contents/MacOS/Pairs"
# Remove debug names (smaller app). Signing below happens after this.
strip -x "$APP/Contents/MacOS/Pairs"

# App icon from Resources/icon-1024.png (redraw it with Scripts/make-icon.swift).
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET" && mkdir -p "$ICONSET"
# Two sizes only: macOS scales the 1024 px image for most places;
# the 64 px one keeps tiny Finder and menu icons sharp.
cp Resources/icon-1024.png "$ICONSET/icon_512x512@2x.png"
sips -z 64 64 Resources/icon-1024.png --out "$ICONSET/icon_32x32@2x.png" >/dev/null
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Stable signature, so the Accessibility permission survives rebuilds.
codesign --force --sign - --identifier "$ID" --requirements "=designated => identifier \"$ID\"" "$APP"
pkill -x Pairs 2>/dev/null || true
rm -rf ~/Applications/Pairs.app
cp -R "$APP" ~/Applications/Pairs.app
echo "Installed ~/Applications/Pairs.app"

# Zip for a GitHub release (ditto keeps the signature intact).
rm -f build/Pairs.zip
ditto -c -k --keepParent "$APP" build/Pairs.zip
echo "Release zip: build/Pairs.zip"

# Disk image with a drag-to-Applications window.
Scripts/make-dmg.sh
