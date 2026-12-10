#!/bin/zsh
# Creates the stable self-signed identity "Ghost Local Signing" in its own keychain.
# The name dates from when the app was called Ghost. Keep it: renaming the identity changes
# the designated requirement and drops every user's grants.
# Every build signed with it keeps the same designated requirement, so macOS keeps
# the Accessibility and Screen Recording grants across rebuilds.
# Safe to run again: it does nothing when a working identity exists.
# Usage: scripts/signing.sh [--check]
set -euo pipefail

IDENTITY="Ghost Local Signing"
KEYCHAIN="$HOME/Library/Keychains/ghost-signing.keychain-db"
KEYCHAIN_PASSWORD="ghost-signing"

can_sign() {
    security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN" 2>/dev/null || return 1
    local probe ok=1
    probe="$(mktemp)"
    cp /bin/echo "$probe"
    /usr/bin/codesign --force --sign "$IDENTITY" --keychain "$KEYCHAIN" "$probe" >/dev/null 2>&1 && ok=0
    rm -f "$probe"
    return $ok
}

if can_sign; then
    echo "Signing identity \"$IDENTITY\" is ready."
    exit 0
fi

if [[ "${1:-}" == "--check" ]]; then
    echo "Signing identity \"$IDENTITY\" is missing. Run scripts/signing.sh." >&2
    exit 1
fi

if [[ -f "$KEYCHAIN" ]]; then
    echo "$KEYCHAIN exists but can't sign. Remove it by hand if you want a new identity:" >&2
    echo "  security delete-keychain \"$KEYCHAIN\"" >&2
    echo "A new identity drops every Accessibility and Screen Recording grant." >&2
    exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

/usr/bin/openssl req -x509 -newkey rsa:2048 -days 3650 -nodes \
    -keyout "$work/key.pem" -out "$work/cert.pem" \
    -subj "/CN=$IDENTITY" \
    -addext "basicConstraints=critical,CA:false" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=critical,codeSigning" 2>/dev/null

/usr/bin/openssl pkcs12 -export -name "$IDENTITY" \
    -inkey "$work/key.pem" -in "$work/cert.pem" \
    -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 \
    -passout pass:"$KEYCHAIN_PASSWORD" -out "$work/identity.p12"

security create-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security set-keychain-settings "$KEYCHAIN"
security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security import "$work/identity.p12" -k "$KEYCHAIN" -P "$KEYCHAIN_PASSWORD" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$KEYCHAIN_PASSWORD" "$KEYCHAIN" >/dev/null

current=(${(f)"$(security list-keychains -d user | sed -e 's/^ *"//' -e 's/"$//')"})
security list-keychains -d user -s "$KEYCHAIN" "${current[@]}"

if ! can_sign; then
    echo "Imported \"$IDENTITY\", but codesign can't use it." >&2
    exit 1
fi
echo "Created \"$IDENTITY\" in $KEYCHAIN."
