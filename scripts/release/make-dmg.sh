#!/bin/bash
# Keep the image outside the Sparkle input directory. Only the ZIP is an update.
set -euo pipefail
app=${1:?expected path to stapled SirinIsland.app}
identity=${2:?expected Developer ID Application identity}
assets="$(cd "$(dirname "$0")/dmg" && pwd)"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

# dmgbuild writes Finder metadata directly, including on headless CI runners.
python3 -m venv "$stage/tools"
"$stage/tools/bin/python" -m pip install --disable-pip-version-check --quiet \
    --only-binary=:all: --require-hashes -r "$assets/requirements.txt"
# The two representations are combined into a single HiDPI TIFF by dmgbuild.
cp "$assets/Island@2x.png" "$stage/Island@2x.png"
sips -Z 720 "$assets/Island@2x.png" --out "$stage/Island.png" >/dev/null
"$stage/tools/bin/dmgbuild" -s "$assets/layout.py" -D "app=$app" \
    -D "background=$stage/Island.png" SirinIsland "$DMG"
codesign --force --timestamp --sign "$identity" "$DMG"
