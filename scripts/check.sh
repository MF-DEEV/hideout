#!/bin/zsh
# Local CI: format lint, build and tests. Run before calling anything done.
set -euo pipefail
cd "${0:A:h:h}"

xcrun swift-format lint --strict --recursive Hideout HideoutTests
xcodegen generate --quiet
xcodebuild -project Hideout.xcodeproj -scheme Hideout -configuration Debug \
    -derivedDataPath build/DerivedData -destination 'platform=macOS,arch=arm64' \
    test -quiet
echo "check.sh: all good"
