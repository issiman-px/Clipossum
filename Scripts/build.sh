#!/bin/zsh
# Builds the signed release version as Clipboard.app inside the given folder.
# Usage: Scripts/build.sh <folder>
set -euo pipefail
cd "${0:A:h}/.."

OUTPUT="${1:?Usage: Scripts/build.sh <folder>}"
IDENTITY="${CLIPBOARD_IDENTITY:-Clipboard Self-Signed}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

# Built outside the project and removed afterwards, so macOS never lists a second copy of the app.
BUILD_DIR="$(mktemp -d)"
BUILT_APP="$BUILD_DIR/Build/Products/Release/Clipboard.app"
cleanup() {
    "$LSREGISTER" -u "$BUILT_APP" > /dev/null 2>&1 || true
    rm -rf "$BUILD_DIR"
}
trap cleanup EXIT

xcodebuild -project Clipboard.xcodeproj -scheme Clipboard -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath "$BUILD_DIR" -quiet \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO build

# With a certificate, macOS recognises updates as the same app and keeps its permissions.
KEYCHAIN_OPTION=()
if [[ -n "${CLIPBOARD_KEYCHAIN:-}" ]]; then KEYCHAIN_OPTION=(--keychain "$CLIPBOARD_KEYCHAIN"); fi
if security find-certificate -c "$IDENTITY" ${CLIPBOARD_KEYCHAIN:-} > /dev/null 2>&1; then
    for bundle in "$BUILT_APP/Contents/PlugIns/ClipboardWidget.appex" "$BUILT_APP"; do
        codesign --force --sign "$IDENTITY" "${KEYCHAIN_OPTION[@]}" --timestamp=none \
            --preserve-metadata=identifier,entitlements,flags "$bundle"
    done
else
    echo "Note: no certificate \"$IDENTITY\", so the app is signed ad hoc. macOS will forget its"
    echo "permissions after every update. Scripts/create-certificate.sh solves this."
fi
codesign --verify --deep --strict "$BUILT_APP"

mkdir -p "$OUTPUT"
rm -rf "$OUTPUT/Clipboard.app"
ditto "$BUILT_APP" "$OUTPUT/Clipboard.app"
