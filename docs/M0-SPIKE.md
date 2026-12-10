# M0: spike

Goal: answer the questions the rest of the plan depends on before writing the real app. Plan for 1 to 2 days.

Rules for the spike:

- Work on a `spike/m0` branch. Spike code goes in `spike/`, never ships and may be ugly. Compiled binaries go in `spike/bin/` and raw dumps in `spike/dumps/` (both ignored by git).
- Write results in `docs/M0-RESULTS.md`: for each experiment, the answer, how you got it, and what it changes in the plan.
- Raw dumps contain Dawid's real window titles and installed apps. Only scrubbed copies get committed, to `GhostTests/Fixtures/windowlists/`. Write the scrub script first (see experiment 1), and look at every screenshot in `docs/m0/` for private content before committing it.
- Windows dumped without the Screen Recording permission come back with empty titles and a sharing state of 0, so check the permission before trusting a dump.

## What Dawid has to do

The agent can't do these alone. Ask for them at the start:

1. Grant Screen Recording (and later Accessibility) to the terminal app that runs the spike.
2. Approve installing the missing apps with `brew install --cask`. Required: `zoom`. Optional: `slack`, `obs`, `webex`, `loom`, `arc`. CleanShot is paid, so skip it.
3. Sign in with private accounts (Zoom, a private Google account for Meet, Teams, Discord), never company ones.
4. Help with a viewer. On one Mac this works: share from Chrome and join the same call as a guest from Safari (Meet) or the Zoom web client, then look at what the guest sees. Dawid's phone in the call also works.
5. Create the two Focus shortcuts in the Shortcuts app if scripting them fails (experiment 3).
6. Approve `brew install xcodegen`. It is needed from M1 on, not in M0.

## 1. Share indicator signatures

Question: what do the window list and process list look like while each app is sharing, while its share picker is open, and while its indicator is hidden?

How:

1. Write `spike/windowdump.swift`, which writes `CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID)` once a second as JSON lines to `spike/dumps/<app>-<phase>.jsonl`: owner name, bundle id (via PID), window name, layer, bounds, `kCGWindowSharingState`. It also lists running processes.
2. Write `scripts/scrub` (any language) that turns a raw dump into a fixture: window titles that aren't a share indicator become `<redacted>`, names inside indicator titles (meetings, contacts) become placeholders, and processes unrelated to sharing are dropped.
3. Record these phases per app: idle, share picker open, sharing the whole screen, sharing one window, and sharing with the indicator hidden (Chrome's "Hide" button on its sharing bar, Zoom's hidden floating controls).
4. Required apps: Zoom, Google Meet in Chrome, Teams, and a QuickTime screen recording. Best effort: Meet in Safari and Arc, Slack huddle, Discord, FaceTime, Webex, OBS, Loom, `screencapture -v`.
5. For browsers, a local test page that calls `navigator.mediaDevices.getDisplayMedia()` from a button reproduces the real sharing bar without a call. Keep it as `spike/share-test.html`; it becomes the automated E2E later.
6. For recording apps that run all day (OBS, Loom), look for a signal that exists only while recording. Their process alone doesn't count.

Done when: each required app has a signature that appears only while sharing, a second signal that survives a hidden indicator (or a note that none exists), and scrubbed fixtures in `GhostTests/Fixtures/windowlists/`.

## 2. Do the call apps honor `sharingType = .none`?

Already known: on macOS 26.6.2 a `.none` window is absent from `SCStream`, `SCScreenshotManager` and `screencapture` captures, while a normal window next to it shows up (see RESEARCH.md).

Question: do Zoom, Meet (Chrome) and Teams capture the same way?

How: a tiny app with a red window set to `sharingType = .none` and a green normal window. Share the whole screen in each app and check what the viewer sees (see "What Dawid has to do", point 4).

Done when: there is a yes or no per app. If all three say yes, Ghost's warnings may show details while sharing. Otherwise the rule "no names or titles while sharing" stays.

## 3. Focus through Shortcuts

Question: can Ghost turn Focus on and off reliably, and leave a Focus it didn't set alone?

How:

1. Create the shortcuts "Ghost Focus On" and "Ghost Focus Off" with the "Set Focus" action (Do Not Disturb, on and off).
2. Run `shortcuts run "Ghost Focus On"`, send a test notification with `osascript -e 'display notification "test" with title "Ghost"'`, check that no banner appears, then turn Focus off.
3. Measure how long `shortcuts run` takes.
4. Find a way to read the current Focus: `INFocusStatusCenter` (after authorization; it may only say "focused" or "not focused"), or a Shortcuts action that returns the current Focus. Ghost needs this to avoid switching off a Focus it didn't set.
5. Check what happens with "Share across devices" on: does the iPhone follow?
6. Check that `shortcuts sign --mode anyone -i <in> -o <out>` produces a file another user can import in one click, and what it needs (iCloud sign-in?).

Done when: on and off both work, timing is known, reading the current Focus works or there is a fallback, and there is a distribution path for the shortcut files.

## 4. Hiding and restoring windows

Question: do the planned mechanisms work without surprises?

How: `NSRunningApplication.hide()` and `unhide()` on Messages; minimize one Safari window through the Accessibility API (`kAXMinimizedAttribute`) and restore it. Also check: an app that was already hidden, a full-screen window, a window on another Space, and a browser window that holds the call (it must be skipped).

Done when: Ghost hides and restores exactly what it touched, and leaves alone anything that was already hidden or minimized.

## 5. Desktop cover

Question: can a window at desktop-icon level hide the icons without restarting Finder?

How: a borderless window at `CGWindowLevelForKey(.desktopIconWindow) + 1` that shows the current wallpaper (`NSWorkspace.shared.desktopImageURL(for:)`), on every Space. Also check Spaces switching and whether the cover should swallow clicks (safer, so nobody opens a hidden file by accident) or pass them through.

Done when: icons are hidden in a screen share, and windows still sit above the cover.

## 6. Notch and menu bar with Liquid Glass

Question: do DynamicNotchKit and `MenuBarExtra(.window)` look native on macOS 26.6?

How: a sample app with a `MenuBarExtra` in window style holding a small form, and a DynamicNotchKit panel with `glassEffect` content. Take screenshots in light and dark mode and with Reduce Transparency on. There is no external display here, so the no-notch fallback is optional: test it only if DynamicNotchKit can force its floating style.

Done when: we know whether DynamicNotchKit fits or Ghost needs its own `NSPanel` for the notch, and screenshots are saved in `docs/m0/`.

## 7. Detection cost and speed

Question: what does polling cost?

How: run the signature matcher from experiment 1 with 1-second polling for 10 minutes. Measure CPU (Activity Monitor or `top -pid`), and measure the time from clicking "Share" to detection.

Done when: detection happens within 2 seconds and polling uses under 1% CPU. If it doesn't, try event-driven triggers (`NSWorkspace` app activation and launch notifications) to poll faster only when a call app is running.

## After M0

Update `docs/PLAN.md`, `docs/DECISIONS.md` and `AGENTS.md` (Status and the platform facts) with whatever the results change, then start M1 (skeleton) as described in the plan.
