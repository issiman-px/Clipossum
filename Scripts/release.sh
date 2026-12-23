#!/bin/zsh
# Creates the files for a GitHub release in the folder "dist".
set -euo pipefail
cd "${0:A:h}/.."

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
Scripts/build.sh "$STAGING"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$STAGING/Clipboard.app/Contents/Info.plist")"
ARCHIVE="Clipboard-$VERSION.zip"
mkdir -p dist
rm -f "dist/$ARCHIVE" "dist/$ARCHIVE.sha256"
ditto -c -k --keepParent "$STAGING/Clipboard.app" "dist/$ARCHIVE"
(cd dist && shasum -a 256 "$ARCHIVE" > "$ARCHIVE.sha256")
echo "Created dist/$ARCHIVE"
cat "dist/$ARCHIVE.sha256"
