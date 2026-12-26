#!/bin/zsh
# Builds the signed release version as Clipossum.app inside the given folder.
# Usage: Scripts/build.sh <folder>
set -euo pipefail
cd "${0:A:h}/.."

OUTPUT="${1:?Usage: Scripts/build.sh <folder>}"
IDENTITY="${CLIPOSSUM_IDENTITY:-Clipossum Self-Signed}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

# Built outside the project and removed afterwards, so macOS never lists a second copy of the app.
BUILD_DIR="$(mktemp -d)"
BUILT_APP="$BUILD_DIR/Build/Products/Release/Clipossum.app"
cleanup() {
    "$LSREGISTER" -u "$BUILT_APP" > /dev/null 2>&1 || true
    rm -rf "$BUILD_DIR"
}
trap cleanup EXIT

xcodebuild -project Clipossum.xcodeproj -scheme Clipossum -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath "$BUILD_DIR" -quiet \
    CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO build

# With a certificate, macOS recognises updates as the same app and keeps its permissions.
KEYCHAIN_OPTION=()
if [[ -n "${CLIPOSSUM_KEYCHAIN:-}" ]]; then KEYCHAIN_OPTION=(--keychain "$CLIPOSSUM_KEYCHAIN"); fi
if security find-certificate -c "$IDENTITY" ${CLIPOSSUM_KEYCHAIN:-} > /dev/null 2>&1; then
    codesign --force --sign "$IDENTITY" "${KEYCHAIN_OPTION[@]}" --timestamp=none \
        --preserve-metadata=identifier,entitlements,flags "$BUILT_APP"
else
    echo "Note: no certificate \"$IDENTITY\", so the app is signed ad hoc. macOS will forget its"
    echo "permissions after every update. Scripts/create-certificate.sh solves this."
fi
codesign --verify --deep --strict "$BUILT_APP"

mkdir -p "$OUTPUT"
rm -rf "$OUTPUT/Clipossum.app"
ditto "$BUILT_APP" "$OUTPUT/Clipossum.app"
