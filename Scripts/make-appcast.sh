#!/bin/sh
# Writes site/appcast.xml for the DMG in build/, which Pairs reads once a day.
# Run after build.sh, then: create the GitHub release vX.Y with build/Pairs.dmg,
# and deploy the site (cd site && npx -y wrangler deploy).
set -e
cd "$(dirname "$0")/.."
PLIST=build/Pairs.app/Contents/Info.plist
SHORT=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$PLIST")
BUILD=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$PLIST")
MIN=$(/usr/libexec/PlistBuddy -c "Print LSMinimumSystemVersion" "$PLIST")
# Signs with the private key in the login keychain (backup: ~/.config/pairs-signing/).
SIG=$(vendor/sparkle-2.11.0/bin/sign_update --account pairs build/Pairs.dmg)
DATE=$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")
cat > site/appcast.xml <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Pairs</title>
    <item>
      <title>Pairs $SHORT</title>
      <pubDate>$DATE</pubDate>
      <sparkle:version>$BUILD</sparkle:version>
      <sparkle:shortVersionString>$SHORT</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MIN</sparkle:minimumSystemVersion>
      <enclosure url="https://github.com/aminozuur/pairs/releases/download/v$SHORT/Pairs.dmg" $SIG type="application/octet-stream"/>
    </item>
  </channel>
</rss>
XML
echo "Wrote site/appcast.xml for Pairs $SHORT (build $BUILD)"
