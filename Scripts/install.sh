#!/bin/zsh
# Builds the release version and installs it in the Applications folder.
set -euo pipefail

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
"${0:A:h}/build.sh" "$STAGING"

pkill -x Clipboard || true
while pgrep -x Clipboard > /dev/null; do sleep 0.1; done
rm -rf /Applications/Clipboard.app
mv "$STAGING/Clipboard.app" /Applications/Clipboard.app
open /Applications/Clipboard.app
echo "Clipboard is installed and running."
