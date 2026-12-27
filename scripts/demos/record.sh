#!/bin/zsh
# Records the README scenes from the real app and encodes them into docs/media:
# <scene>.gif for the README, <scene>.mp4 for a landing page, <scene>.jpg as a poster frame.
#
# It takes over the Mac for a few minutes: it hides every app, turns on Dock auto-hide, hides
# the desktop icons, quits Openbar (it draws over the notch), puts a neutral stage under the
# windows and turns Do Not Disturb on and off. Everything is put back on exit, also after
# Ctrl-C. Don't touch the mouse or keyboard while it runs.
#
# Usage: scripts/demos/record.sh [scene ...]     (no scene = all; --list shows them)
set -uo pipefail
zmodload zsh/mathfunc zsh/datetime
cd "${0:A:h:h:h}"
root="$PWD"
demos="$root/scripts/demos"
out="$demos/out"
media="$root/docs/media"
support="$HOME/Library/Application Support/Hideout"
domain=io.github.mf-deev.ghost
port=9334
profile="${TMPDIR:-/tmp}/hideout-demo-chrome"
app="$root/build/DerivedData/Build/Products/Debug/Hideout.app"
scenes=(pov detect hide watch notch setup settings)

if [[ "${1:-}" == "--list" ]]; then
    print -l \
        "pov       under Privacy: the presenter's screen, then what the meeting gets (two takes" \
        "          for scripts/demos/film, which cuts them together)" \
        "detect    the menu while a share is running" \
        "hide      a share starts and Hideout hides an app, a window and the desktop by itself" \
        "watch     a .env file comes to the front while sharing" \
        "notch     the notch surface opening on hover" \
        "setup     first launch and its three permissions" \
        "settings  a walk through the Settings panes"
    exit 0
fi
(( $# )) && scenes=("$@")

mkdir -p "$out/takes" "$media"

# ---------- helpers ----------
click() { "$root/scripts/tools/bin/click" "$@"; }
move() { "$root/scripts/tools/bin/click" "$1" "$2" --move-only; cur_x=$1 cur_y=$2; }
cur_x=300 cur_y=900
# Moves the pointer the way a hand does, eased over about half a second.
glide() { # x y
    local x=$1 y=$2 fx=$cur_x fy=$cur_y n=20 i t
    for i in {1..$n}; do
        t=$(( i / (n * 1.0) )); t=$(( t * t * (3 - 2 * t) ))
        "$root/scripts/tools/bin/click" $(( int(fx + (x - fx) * t) )) $(( int(fy + (y - fy) * t) )) --move-only
        sleep 0.02
    done
    cur_x=$x cur_y=$y
}
hotkey() { osascript -e "tell application \"System Events\" to key code $1 using {control down, option down, command down}"; }
startHideout() { hotkey 5; }
present() { node "$demos/cdp.mjs" $port present >/dev/null; }
stopPresenting() { node "$demos/cdp.mjs" $port stop >/dev/null 2>&1 || true; }
statusItem() {
    osascript -e 'tell application "System Events" to tell process "Hideout" to get {position, size} of menu bar item 1 of menu bar 2' | tr -d ','
}
openMenu() {
    local x y w h
    read x y w h <<< "$(statusItem)"
    click $((x + w / 2)) $((y + h / 2))
    # Off the menu bar, or a neighbour's tooltip shows up once the icons shift.
    sleep 0.3; move $((x + w / 2)) 250
}
closeMenu() { osascript -e 'tell application "System Events" to key code 53'; }
place() { # app, x, y, w, h (top-left points)
    osascript -e "tell application \"$1\" to set bounds of window 1 to {$2, $3, $(($2 + $4)), $(($3 + $5))}" 2>/dev/null
}
# Privacy guard: before every take, only Finder and the demo apps may be visible. Anything else
# is hidden (and shown again at the end); if that fails, the take is skipped.
guardStage() {
    local allowed=($(pgrep -x Finder) $(pgrep -x Hideout) $(pgrep -f "$out/stage") $(pgrep -f -- "--user-data-dir=$profile") $(pgrep -x Preview) $(pgrep -x TextEdit) $(pgrep -x Dock))
    local offenders=(${(f)"$("$out/hideapps" --offenders $allowed)"})
    if (( ${#offenders} )); then
        "$out/hideapps" --hide $offenders
        hidden_pids+=($offenders)
        offenders=(${(f)"$("$out/hideapps" --offenders $allowed)"})
    fi
    if (( ${#offenders} )); then
        print "  privacy guard: $(ps -o comm= -p ${(j:,:)offenders} | tr '\n' ' ') still on screen, skipping the take" >&2
        return 1
    fi
}

record() { # name seconds
    guardStage || return 1
    rm -f "$out/takes/$1.mov"
    screencapture -v -V "$2" "$out/takes/$1.mov" >/dev/null 2>&1 &
    rec_pid=$!
    sleep 1.2
}
waitRecord() { (( rec_pid )) && wait $rec_pid; rec_pid=0; }
rec_pid=0

# Encodes a take. crop is in points of a 1512x982 screen (x y w h); width is the README's width in pixels.
encode() { # name x y w h width poster-second [start] [duration]
    local name=$1 x=$2 y=$3 w=$4 h=$5 width=$6 poster=$7 start=${8:-0} dur=${9:-}
    local take="$out/takes/$name.mov" frames="$out/frames/$name"
    local scale; scale=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$take")
    scale=$(( scale / 1512.0 ))
    local crop="crop=$(( int(w * scale) )):$(( int(h * scale) )):$(( int(x * scale) )):$(( int(y * scale) ))"
    local range=(-ss "$start"); [[ -n "$dur" ]] && range+=(-t "$dur")
    rm -rf "$frames"; mkdir -p "$frames"
    # The GIF has twice the pixels of its width in the README, so it stays sharp on Retina screens.
    ffmpeg -loglevel error "${range[@]}" -i "$take" -vf "$crop,fps=12,scale=$((width * 2)):-2:flags=lanczos" "$frames/f%04d.png"
    gifski --quiet --fps 12 --width $((width * 2)) --quality 95 -o "$media/$name.gif" "$frames"/f*.png
    ffmpeg -loglevel error -y "${range[@]}" -i "$take" -vf "$crop,scale=$((width * 2)):-2:flags=lanczos,fps=30" \
        -c:v libx264 -crf 21 -pix_fmt yuv420p -movflags +faststart -an "$media/$name.mp4"
    ffmpeg -loglevel error -y -ss "$poster" -i "$take" -vf "$crop,scale=$((width * 2)):-2:flags=lanczos" -frames:v 1 \
        -q:v 3 "$media/$name.jpg"
    print "  $name.gif $(( $(stat -f%z "$media/$name.gif") / 1024 )) KB"
}

# ---------- stage ----------
hidden_pids=()
dock_autohide=false
[[ "$(defaults read com.apple.dock autohide 2>/dev/null)" == 1 ]] && dock_autohide=true
openbar_running=0
pgrep -xq Openbar && openbar_running=1
backup="$out/backup"
# Files Hideout, Preview and TextEdit open live outside ~/Desktop, which is behind a privacy prompt.
scratch="${TMPDIR:-/tmp}/hideout-demo"
widgets_hidden=$(defaults read com.apple.WindowManager StandardHideWidgets 2>/dev/null || echo 0)

prepare() {
    print "Preparing the stage"
    rm -rf "$backup"; mkdir -p "$backup"
    cp "$support"/*.json(N) "$backup/" 2>/dev/null || true
    defaults export $domain "$backup/defaults.plist"

    swiftc -O "$demos/hideapps.swift" -o "$out/hideapps" 2>/dev/null
    hidden_pids=(${(f)"$("$out/hideapps" com.apple.finder)"})
    (( openbar_running )) && osascript -e 'tell application "Openbar" to quit' 2>/dev/null
    defaults write com.apple.dock autohide -bool true; killall Dock
    defaults write com.apple.finder CreateDesktop -bool false; killall Finder
    defaults write com.apple.WindowManager StandardHideWidgets -bool true
    sleep 2
    osascript -e 'tell application "Finder" to close every window' 2>/dev/null

    swiftc -O "$demos/stage.swift" -o "$out/stage" 2>/dev/null
    mkdir -p "$root/scripts/tools/bin"
    swiftc "$root/scripts/tools/click.swift" -o "$root/scripts/tools/bin/click" 2>/dev/null
    swiftc "$root/scripts/tools/ax.swift" -o "$root/scripts/tools/bin/ax" 2>/dev/null
    rm -rf "$scratch"; mkdir -p "$scratch"
    swift "$demos/make-assets.swift" "$scratch/docs" >/dev/null
    cp "$demos/assets/stage.png" "$scratch/stage.png"

    "$root/scripts/build.sh" --debug > "$out/build.log" 2>&1 || { print "Debug build failed, see $out/build.log" >&2; exit 1; }
    pkill -x Hideout; sleep 1

    # Demo rules: Preview is a private app; TextEdit windows titled Private or Bank get minimized.
    mkdir -p "$support"
    cat > "$support/curtain.json" <<'JSON'
{ "coverDesktop": true, "rules": [
  { "bundleID": "com.apple.Preview", "name": "Preview", "action": "hideApp" },
  { "bundleID": "com.apple.MobileSMS", "name": "Messages", "action": "hideApp" },
  { "bundleID": "com.apple.TextEdit", "name": "TextEdit", "action": "minimizeMatching", "titlePatterns": ["Private", "Bank"] }
] }
JSON
    rm -f "$support/watch.json"
}

stage() { # [--icons]
    pkill -f "$out/stage" 2>/dev/null
    "$out/stage" "$demos/assets/stage.png" "$@" &!
    sleep 1
}

launchHideout() { # notch on/off, [capturable YES/NO]
    pkill -x Hideout; sleep 0.5
    defaults write $domain showInNotch -bool "$1"
    defaults write $domain showInMenuBar -bool true
    defaults write $domain finishedOnboarding -bool true
    defaults write $domain isEnabled -bool true
    # The recording itself is a screen recording; only the demo meeting should count.
    defaults write $domain detectRecordings -bool false
    open -n "$app" --args -HideoutAllowCapture "${2:-YES}" -HideoutDemoWallpaper "$scratch/stage.png"
    sleep 3
}

launchMeeting() { # [query]
    pkill -f -- "--user-data-dir=$profile" 2>/dev/null; sleep 0.5
    curl -s -o /dev/null http://127.0.0.1:8766/meeting.html || { (cd "$demos" && python3 -m http.server 8766 --bind 127.0.0.1 >/dev/null 2>&1 &!); sleep 1; }
    mkdir -p "$profile"
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --user-data-dir="$profile" \
        --remote-debugging-port=$port --no-first-run --no-default-browser-check --app="http://127.0.0.1:8766/meeting.html${1:-}" \
        --window-position=70,120 --window-size=760,520 --disable-features=UseSCContentSharingPicker \
        "--auto-select-desktop-capture-source=Entire screen" >/dev/null 2>&1 &!
    for _ in {1..40}; do curl -s http://127.0.0.1:$port/json | grep -q meeting.html && break; sleep 0.25; done
    sleep 1.5
}

openDocs() {
    open -a Preview "$scratch/docs/Bank statement.png"; sleep 2; place Preview 840 150 500 380
    open -a TextEdit "$scratch/docs/Private notes.txt"; sleep 2; place TextEdit 840 580 480 230
    osascript -e 'tell application "Google Chrome" to activate' 2>/dev/null
}

quitDocs() {
    osascript -e 'tell application "Preview" to quit' -e 'tell application "TextEdit" to quit saving no' 2>/dev/null
}

cleaned=0
cleanup() {
    (( cleaned )) && return
    cleaned=1
    trap '' INT TERM
    print "Putting everything back"
    stopPresenting
    pkill -f -- "--user-data-dir=$profile" 2>/dev/null
    pkill -f "http.server 8766" 2>/dev/null
    pkill -f "$out/stage" 2>/dev/null
    quitDocs
    pkill -x Hideout
    if [[ -d "$backup" ]]; then
        rm -f "$support/curtain.json" "$support/watch.json"
        cp "$backup"/*.json(N) "$support/" 2>/dev/null || true
        [[ -f "$backup/defaults.plist" ]] && defaults import $domain "$backup/defaults.plist"
    fi
    # A shortcut that hangs must not stop the clean-up.
    shortcuts run "Hideout Focus Off" 2>/dev/null &
    local focus=$!
    for _ in {1..20}; do kill -0 $focus 2>/dev/null || break; sleep 0.5; done
    kill $focus 2>/dev/null
    rm -f "$support/journal.json"
    defaults delete com.apple.finder CreateDesktop 2>/dev/null; killall Finder
    defaults write com.apple.WindowManager StandardHideWidgets -bool $( (( widgets_hidden )) && echo true || echo false )
    defaults write com.apple.dock autohide -bool "$dock_autohide"; killall Dock
    open /Applications/Hideout.app
    (( openbar_running )) && open -a Openbar
    (( ${#hidden_pids} )) && "$out/hideapps" --unhide "${hidden_pids[@]}"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# ---------- scenes ----------
# The two-view film: the same script twice. "you" records the screen with Hideout's windows
# capturable, which is what the presenter sees. "them" leaves Hideout as it ships and keeps
# what Chrome shares, the frames the meeting sends to everyone else. scripts/demos/film
# cuts the two together; events.txt has when each step happened.
# Clicks a meeting button with the pointer. Chrome's "sharing your screen" bar can hold the
# key window, and then the first click only brings the meeting forward, so it clicks again.
pressMeeting() { # present|stop
    local want=true px py; [[ $1 == stop ]] && want=false
    read px py <<< "$(node "$demos/cdp.mjs" $port where $1)"
    glide $px $py; sleep 0.4
    for _ in 1 2 3; do
        click $px $py; sleep 0.6
        [[ "$(node "$demos/cdp.mjs" $port sharing)" == $want ]] && return 0
    done
    print "  the $1 button didn't respond" >&2
    return 1
}

povTake() { # name YES|NO
    local name=$1 capturable=$2 t0
    local events="$out/takes/$name.events"
    mark() { print "$1 $(( EPOCHREALTIME - t0 ))" >> "$events"; }
    stage --icons; launchHideout true "$capturable"; launchMeeting "?record"; openDocs
    move 300 900; rm -f "$events"
    if [[ $capturable == YES ]]; then
        record "$name" 33 || return 1
    else
        guardStage || return 1
    fi
    t0=$EPOCHREALTIME; mark begin
    # Start Hideout also hides the private apps (on by default since 0.1.3), so there's no
    # separate Hide Private Apps step; the times after it stay as the film expects.
    sleep 3; startHideout; mark start
    sleep 1.5; mark hide
    sleep 3; pressMeeting present; mark present
    sleep 4.5; glide 862 14; mark notch
    sleep 4; glide 640 520
    sleep 1; pressMeeting stop; mark stop
    sleep 2; startHideout; mark end
    sleep 6
    if [[ $capturable == YES ]]; then
        waitRecord
    else
        stopPresenting; node "$demos/cdp.mjs" $port save "$out/takes/$name.mp4"
    fi
    mark done
    quitDocs
}

scene_pov() {
    povTake pov-you YES && povTake pov-them NO
}

scene_detect() {
    stage; launchHideout false; launchMeeting
    move 300 900
    record detect 17 || return 1
    sleep 1; openMenu
    sleep 2.5; closeMenu
    sleep 0.5; present
    # Let macOS's own "Do Not Disturb On" banner pass, it closes menus.
    sleep 7; openMenu
    sleep 4.5; closeMenu
    waitRecord
    startHideout; stopPresenting
    encode detect 912 0 600 330 600 13.5
}

scene_hide() {
    stage --icons; launchHideout false; launchMeeting; openDocs
    move 300 900
    record hide 11 || return 1
    # The share starts; Hideout hides the statement, the note and the icons by itself.
    sleep 2; present
    sleep 4.5; openMenu
    sleep 3; closeMenu
    waitRecord
    startHideout; stopPresenting
    encode hide 0 0 1512 982 960 8
    quitDocs
}

scene_watch() {
    stage; launchHideout false; launchMeeting
    open -a TextEdit "$scratch/docs/.env"; sleep 1.5; place TextEdit 560 200 640 300
    osascript -e 'tell application "Google Chrome" to activate' 2>/dev/null
    present; sleep 3
    move 300 900
    record watch 11 || return 1
    sleep 1.5; osascript -e 'tell application "TextEdit" to activate'
    sleep 3; openMenu
    sleep 3.5; closeMenu
    waitRecord
    startHideout; stopPresenting; quitDocs
    encode watch 520 0 992 560 800 6.5
}

scene_notch() {
    stage; launchHideout true
    move 300 900
    record notch 9 || return 1
    sleep 1.5; move 862 14
    sleep 3.5; move 300 900
    waitRecord
    encode notch 560 0 392 220 640 4
}

scene_setup() {
    stage; pkill -x Hideout; sleep 0.5
    defaults write $domain finishedOnboarding -bool false
    defaults write $domain showInNotch -bool false
    open -n "$app" --args -HideoutAllowCapture YES
    sleep 3; move 300 900
    record setup 7 || return 1
    sleep 5
    waitRecord
    local wx wy ww wh
    read wx wy ww wh <<< "$(osascript -e 'tell application "System Events" to tell process "Hideout" to get {position, size} of window "Welcome to Hideout"' | tr -d ',')"
    encode setup $((wx - 20)) $((wy - 20)) $((ww + 40)) $((wh + 40)) 640 3
    defaults write $domain finishedOnboarding -bool true
}

scene_settings() {
    stage; launchHideout false
    open "$app"; sleep 2
    local wx wy ww wh
    read wx wy ww wh <<< "$(osascript -e 'tell application "System Events" to tell process "Hideout" to get {position, size} of window 1' | tr -d ',')"
    move 300 900
    record settings 15 || return 1
    local pane
    for pane in General Detection Quiet Curtain Watch Permissions About; do
        "$root/scripts/tools/bin/ax" press $(pgrep -x Hideout) "Hideout Settings" "$pane" >/dev/null 2>&1
        sleep 1.9
    done
    waitRecord
    encode settings $((wx - 20)) $((wy - 20)) $((ww + 40)) $((wh + 40)) 800 3
}

prepare
osascript -e 'tell application "Finder" to activate'
for scene in "${scenes[@]}"; do
    print "Recording $scene"
    "scene_$scene" || print "  $scene failed" >&2
done
print "Done. Files are in docs/media."
