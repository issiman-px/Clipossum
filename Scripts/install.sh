#!/bin/zsh
# Builds the release version and installs it in the Applications folder.
set -euo pipefail

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
"${0:A:h}/build.sh" "$STAGING"

pkill -x Clipossum || true
while pgrep -x Clipossum > /dev/null; do sleep 0.1; done
rm -rf /Applications/Clipossum.app
mv "$STAGING/Clipossum.app" /Applications/Clipossum.app
open /Applications/Clipossum.app
echo "Clipossum is installed and running."
