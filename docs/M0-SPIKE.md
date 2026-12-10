# M0: spike

Goal: answer the questions the rest of the plan depends on before writing the real app. Plan for 1 to 2 days.

Rules for the spike:

- Spike code goes in `spike/` on a `spike/m0` branch. It never ships and may be ugly.
- Write results in `docs/M0-RESULTS.md`: for each experiment, the answer, how you got it, and what it changes in the plan.
- Window-list dumps contain Dawid's real window titles. Scrub every title except the share indicator before committing anything.
- Terminal (or whatever runs the scripts) needs the Screen Recording permission, or window titles come back empty.

## 1. Share indicator signatures

Question: what do the window list and process list look like while each app is sharing, and while its share picker is open?

How:

1. Write `spike/windowdump.swift`, which prints `CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID)` once a second as JSON lines: owner name, bundle id (via PID), window name, layer, bounds, `kCGWindowSharingState`. It also lists running processes.
2. Record three phases per app: idle, share picker open, sharing (whole screen and a single window).
3. Apps: Zoom, Google Meet in Chrome, Safari and Arc, Teams, Slack huddle, Discord, FaceTime. Recording: QuickTime screen recording, OBS, CleanShot, `screencapture -v`.
4. For browsers, a local test page that calls `navigator.mediaDevices.getDisplayMedia()` from a button reproduces the real sharing bar without a call. Keep it as `spike/share-test.html`; it becomes the automated E2E later.

Done when: each app has a signature (window or process match) that appears only while sharing, and scrubbed sample dumps are saved as future fixtures.

## 2. Does `sharingType = .none` hide a window?

Question: can Ghost show a warning that only the user sees?

How: a tiny app with one window set to `sharingType = .none`. Share the whole screen in Zoom and in Meet, and record with QuickTime. Check what viewers see: a second device in the call, or the recording.

Done when: there is a yes or no for Zoom, Meet (Chrome) and QuickTime on macOS 26.6. If it is "no" everywhere, the rule "no names or titles in Ghost UI while sharing" stays as is.

## 3. Focus through Shortcuts

Question: can Ghost reliably turn Focus on and off?

How:

1. Create the shortcuts "Ghost Focus On" and "Ghost Focus Off" with the "Set Focus" action (Do Not Disturb, on and off).
2. Run `shortcuts run "Ghost Focus On"`, send a test notification with `osascript -e 'display notification "test" with title "Ghost"'`, check that no banner appears, then turn Focus off.
3. Measure how long `shortcuts run` takes.
4. Check whether `shortcuts sign --mode anyone` can produce a `.shortcut` file that other users can import in one click, and what it needs (iCloud sign-in?).

Done when: on and off both work, timing is known, and there is a distribution path for the shortcut files.

## 4. Hiding and restoring windows

Question: do the planned mechanisms work without surprises?

How: `NSRunningApplication.hide()` and `unhide()` on Messages; minimize one Safari window through the Accessibility API (`kAXMinimizedAttribute`) and restore it; check what happens to an app that was already hidden before Ghost ran.

Done when: Ghost hides and restores exactly what it touched, and leaves alone anything that was already hidden or minimized.

## 5. Desktop cover

Question: can a window at desktop-icon level hide the icons without restarting Finder?

How: a borderless window at `CGWindowLevelForKey(.desktopIconWindow) + 1` that shows the current wallpaper (`NSWorkspace.shared.desktopImageURL(for:)`), on every display and Space.

Done when: icons are hidden in a screen share, and windows still sit above the cover.

## 6. Notch and menu bar with Liquid Glass

Question: do DynamicNotchKit and `MenuBarExtra(.window)` look native on macOS 26.6?

How: a sample app with a `MenuBarExtra` in window style holding a small form, and a DynamicNotchKit panel with `glassEffect` content. Try a Mac with a notch and an external display without one. Take screenshots in light and dark mode and with Reduce Transparency on.

Done when: we know whether DynamicNotchKit fits or Ghost needs its own `NSPanel` for the notch, and screenshots are saved in `docs/m0/`.

## 7. Detection cost and speed

Question: what does polling cost?

How: run the signature matcher from experiment 1 with 1-second polling for 10 minutes. Measure CPU (Activity Monitor or `top -pid`), and measure the time from clicking "Share" to detection.

Done when: detection happens within 2 seconds and polling uses under 1% CPU. If it doesn't, try event-driven triggers (`NSWorkspace` app activation and launch notifications) to poll faster only when a call app is running.

## After M0

Update `docs/PLAN.md` and `docs/DECISIONS.md` with whatever the results change, then start M1 (skeleton) as described in the plan.
