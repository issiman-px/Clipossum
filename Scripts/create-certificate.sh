#!/bin/zsh
# Creates a free, self-signed certificate for signing the app. Needed once per developer.
#
# It does not replace notarization by Apple: macOS still warns before the first launch. But all versions
# signed with it count as the same app, so permissions survive updates. Whoever has the private key can
# sign as you, so never share it, and keep a backup: a new certificate means that all users have to
# grant the permissions again.
set -euo pipefail

NAME="${CLIPOSSUM_IDENTITY:-Clipossum Self-Signed}"
KEYCHAIN="${CLIPOSSUM_KEYCHAIN:-$HOME/Library/Keychains/login.keychain-db}"
if security find-certificate -c "$NAME" "$KEYCHAIN" > /dev/null 2>&1; then
    echo "The certificate \"$NAME\" already exists."
    exit 0
fi

FOLDER="$(mktemp -d)"
trap 'rm -rf "$FOLDER"' EXIT
PASSWORD="$(/usr/bin/openssl rand -hex 16)"
/usr/bin/openssl req -x509 -newkey rsa:3072 -sha256 -days 7300 -nodes \
    -keyout "$FOLDER/key.pem" -out "$FOLDER/certificate.pem" -config /dev/stdin 2> /dev/null <<CONFIG
[req]
distinguished_name = name
x509_extensions = extensions
prompt = no
[name]
CN = $NAME
[extensions]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CONFIG
/usr/bin/openssl pkcs12 -export -inkey "$FOLDER/key.pem" -in "$FOLDER/certificate.pem" \
    -name "$NAME" -passout "pass:$PASSWORD" -out "$FOLDER/identity.p12"
security import "$FOLDER/identity.p12" -k "$KEYCHAIN" -P "$PASSWORD" -T /usr/bin/codesign > /dev/null
echo "Created \"$NAME\". macOS asks for your password the first time it is used; choose \"Always Allow\"."
