#!/bin/zsh
# Packs the signed Release build into build/Hideout-<version>.dmg, with an Applications link
# to drag onto. Run scripts/build.sh first.
# Usage: scripts/dmg.sh
set -euo pipefail
cd "${0:A:h:h}"

app="build/DerivedData/Build/Products/Release/Hideout.app"
[[ -d "$app" ]] || { echo "No Release build. Run scripts/build.sh first." >&2; exit 1; }
/usr/bin/codesign --verify --deep --strict "$app"

version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
build=$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")
out="build/Hideout-$version.dmg"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

ditto "$app" "$stage/Hideout.app"
ln -s /Applications "$stage/Applications"
rm -f "$out"
hdiutil create -quiet -volname "Hideout $version" -srcfolder "$stage" -fs APFS -format UDZO -ov "$out"
hdiutil verify -quiet "$out"
echo "Built $out (version $version, build $build)"
