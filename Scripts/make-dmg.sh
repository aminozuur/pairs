#!/bin/bash
# Makes build/Pairs.dmg: a window with Pairs on the left, an arrow, and Applications on the right.
# Needs build/Pairs.app (run ./build.sh first). Finder lays out the window, so macOS may ask
# once to let Terminal (or Claude) control Finder.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=build/Pairs.app
VOL="Pairs"
STAGE=build/dmg-stage
RW=build/Pairs-rw.dmg
OUT=build/Pairs.dmg

[ -d "$APP" ] || { echo "No $APP; run ./build.sh first"; exit 1; }

# Unmount a leftover copy from an earlier run.
[ -d "/Volumes/$VOL" ] && hdiutil detach "/Volumes/$VOL" -quiet -force || true

rm -rf "$STAGE" "$RW" "$OUT"
mkdir -p "$STAGE/.background"
ditto "$APP" "$STAGE/Pairs.app"
ln -s /Applications "$STAGE/Applications"
cp Resources/dmg-background.tiff "$STAGE/.background/background.tiff"

hdiutil create -quiet -srcfolder "$STAGE" -volname "$VOL" -fs HFS+ -format UDRW -ov "$RW"
hdiutil attach -readwrite -noverify -noautoopen -quiet "$RW"
# Wait until Finder sees the disk.
for _ in $(seq 1 20); do
    osascript -e "tell application \"Finder\" to exists disk \"$VOL\"" | grep -q true && break
    sleep 0.5
done

osascript <<EOF
tell application "Finder"
    tell disk "$VOL"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {200, 120, 800, 528}
        set opts to the icon view options of container window
        set arrangement of opts to not arranged
        set icon size of opts to 112
        set text size of opts to 13
        set background picture of opts to file ".background:background.tiff"
        set position of item "Pairs.app" of container window to {160, 170}
        set position of item "Applications" of container window to {440, 170}
        update without registering applications
        delay 1
        close
    end tell
end tell
EOF

sync
hdiutil detach "/Volumes/$VOL" -quiet
hdiutil convert -quiet "$RW" -format ULMO -o "$OUT"
rm -rf "$STAGE" "$RW"

# Sign the DMG, let Apple check it (notarize), then attach Apple's approval (staple).
# Needs the "pairs-notary" login once: xcrun notarytool store-credentials pairs-notary ...
codesign --sign "Developer ID Application: Amin Eftegarie (54WR7RZZJ9)" --timestamp "$OUT"
if xcrun notarytool history --keychain-profile pairs-notary >/dev/null 2>&1; then
    xcrun notarytool submit "$OUT" --keychain-profile pairs-notary --wait
    xcrun stapler staple "$OUT"
else
    echo "Not notarized: no pairs-notary login saved yet."
fi
echo "Release DMG: $OUT ($(du -k "$OUT" | cut -f1) KB)"
