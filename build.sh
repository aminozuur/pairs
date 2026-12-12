#!/bin/sh
# ./build.sh        test, build Pairs.app and install it in ~/Applications
# ./build.sh test   only run the engine tests
set -e
cd "$(dirname "$0")"
APP=build/Pairs.app
ID=com.eftegarie.Pairs
SWIFTC="swiftc -swift-version 5 -target arm64-apple-macos15 -module-cache-path build/module-cache"
mkdir -p build/module-cache

$SWIFTC Sources/Engine.swift Tests/main.swift -o build/engine-tests
build/engine-tests
[ "$1" = "test" ] && exit 0

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
$SWIFTC -O Sources/*.swift -o "$APP/Contents/MacOS/Pairs"
# Remove debug names (smaller app). Signing below happens after this.
strip -x "$APP/Contents/MacOS/Pairs"

# App icon from Resources/icon-1024.png (redraw it with Scripts/make-icon.swift).
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET" && mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/icon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) Resources/icon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Stable signature, so the Accessibility permission survives rebuilds.
codesign --force --sign - --identifier "$ID" --requirements "=designated => identifier \"$ID\"" "$APP"
pkill -x Pairs 2>/dev/null || true
rm -rf ~/Applications/Pairs.app
cp -R "$APP" ~/Applications/Pairs.app
echo "Installed ~/Applications/Pairs.app"
