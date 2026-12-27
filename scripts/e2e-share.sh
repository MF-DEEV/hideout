#!/bin/zsh
# Drives a real Chrome screen share for end to end tests, without a call.
# Starts a local server for scripts/tools/share-test.html and a separate Chrome profile (no sign-in)
# with flags that skip the system picker, then clicks Start or Stop over DevTools.
# Usage: scripts/e2e-share.sh launch | start | stop | state | quit
set -euo pipefail
cd "${0:A:h:h}"

port=9333
profile="${TMPDIR:-/tmp}/hideout-e2e-chrome"
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

case "${1:-}" in
    launch)
        if ! curl -s -o /dev/null http://127.0.0.1:8765/share-test.html; then
            (cd scripts/tools && python3 -m http.server 8765 --bind 127.0.0.1 >/dev/null 2>&1 &)
            sleep 1
        fi
        mkdir -p "$profile"
        "$chrome" --user-data-dir="$profile" --remote-debugging-port=$port --no-first-run \
            --no-default-browser-check --disable-features=UseSCContentSharingPicker \
            "--auto-select-desktop-capture-source=Entire screen" \
            http://127.0.0.1:8765/share-test.html >/dev/null 2>&1 &
        for _ in {1..40}; do
            curl -s http://127.0.0.1:$port/json | grep -q share-test.html && exit 0
            sleep 0.25
        done
        echo "Chrome didn't come up" >&2
        exit 1
        ;;
    start | stop | state)
        node scripts/tools/cdp.mjs $port "$1"
        ;;
    quit)
        pkill -f -- "--user-data-dir=$profile" || true
        pkill -f "http.server 8765" || true
        ;;
    *)
        echo "Usage: $0 launch | start | stop | state | quit" >&2
        exit 2
        ;;
esac
