#!/bin/zsh
# Builds Hideout.app, adds the Focus shortcuts and signs it with "Ghost Local Signing".
# Usage: scripts/build.sh [--debug] [--install] [--adhoc]
#   --debug    Debug configuration (enables the -HideoutAllowCapture launch argument)
#   --install  quit the running Hideout, copy the app to /Applications and open it
#   --adhoc    sign ad hoc instead; grants won't survive the next build
set -euo pipefail

root="${0:A:h:h}"
cd "$root"

configuration=Release
install=0
adhoc=0
for arg in "$@"; do
    case "$arg" in
        --debug) configuration=Debug ;;
        --install) install=1 ;;
        --adhoc) adhoc=1 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

identity="Ghost Local Signing"
keychain="$HOME/Library/Keychains/ghost-signing.keychain-db"
if (( ! adhoc )); then
    scripts/signing.sh --check
fi

xcodegen generate --quiet
xcodebuild -project Hideout.xcodeproj -scheme Hideout -configuration "$configuration" \
    -derivedDataPath build/DerivedData -destination 'platform=macOS,arch=arm64' \
    CODE_SIGNING_ALLOWED=NO build -quiet

app="build/DerivedData/Build/Products/$configuration/Hideout.app"
mkdir -p build/shortcuts
scripts/make-focus-shortcuts.py build/shortcuts >/dev/null
mkdir -p "$app/Contents/Resources/Shortcuts"
install -m 644 build/shortcuts/*.shortcut "$app/Contents/Resources/Shortcuts/"

xattr -cr "$app"
if (( adhoc )); then
    /usr/bin/codesign --force --sign - "$app"
else
    security unlock-keychain -p ghost-signing "$keychain"
    /usr/bin/codesign --force --sign "$identity" --keychain "$keychain" "$app"
fi
/usr/bin/codesign --verify --deep --strict "$app"
echo "Built $app ($configuration)"

if (( install )); then
    osascript -e 'tell application id "io.github.mf-deev.ghost" to quit' 2>/dev/null || true
    for _ in {1..20}; do
        pgrep -xq Hideout || break
        sleep 0.25
    done
    pkill -x Hideout 2>/dev/null || true
    # The app was called Ghost before 2026-12-10; same bundle ID, so drop the old copy.
    osascript -e 'tell application "/Applications/Ghost.app" to quit' 2>/dev/null || true
    pkill -x Ghost 2>/dev/null || true
    rm -rf /Applications/Ghost.app /Applications/Hideout.app
    ditto "$app" /Applications/Hideout.app
    open /Applications/Hideout.app
    echo "Installed /Applications/Hideout.app"
fi
