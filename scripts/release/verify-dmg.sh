#!/bin/bash
set -euo pipefail
app=${1:?expected path to verified SirinIsland.app from ZIP}
codesign --verify --strict -R="anchor apple generic and certificate leaf[subject.OU] = \"$APPLE_TEAM_ID\" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists" "$DMG"
xcrun stapler validate "$DMG"
hdiutil verify -quiet "$DMG"
mount=$(mktemp -d)
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$mount" "$DMG"
trap 'hdiutil detach -quiet "$mount"; rmdir "$mount"' EXIT
[[ "$(readlink "$mount/Applications")" == /Applications ]]
codesign --verify --deep --strict "$mount/SirinIsland.app"
xcrun stapler validate "$mount/SirinIsland.app"
diff -qr --no-dereference "$app" "$mount/SirinIsland.app"
