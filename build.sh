#!/bin/sh
# Builds Pairs.app and installs it in ~/Applications.
set -e
cd "$(dirname "$0")"
APP=build/Pairs.app
ID=com.eftegarie.Pairs
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" build/module-cache
cp Info.plist "$APP/Contents/Info.plist"
swiftc -swift-version 5 -O -target arm64-apple-macos13 -module-cache-path build/module-cache main.swift -o "$APP/Contents/MacOS/Pairs"
# Stable signature, so the Accessibility permission survives rebuilds.
codesign --force --sign - --identifier "$ID" --requirements "=designated => identifier \"$ID\"" "$APP"
pkill -x Pairs 2>/dev/null || true
rm -rf ~/Applications/Pairs.app
cp -R "$APP" ~/Applications/Pairs.app
echo "Installed ~/Applications/Pairs.app"
