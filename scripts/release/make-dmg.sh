#!/bin/bash
# Keep the image outside the Sparkle input directory. Only the ZIP is an update.
set -euo pipefail
app=${1:?expected path to stapled SirinIsland.app}
identity=${2:?expected Developer ID Application identity}
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/SirinIsland.app"
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname SirinIsland -fs HFS+ -format UDZO -srcfolder "$stage" "$DMG"
codesign --force --timestamp --sign "$identity" "$DMG"
