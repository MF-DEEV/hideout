# M0 results

Status on 2026-12-10: M0 is closed. Experiments 4, 5 and 7 are done; 1, 2, 3 and 6 are done for Chrome, Zoom, QuickTime and `screencapture`. The rest moved to M6 (see "Still open" at the end). PLAN.md, DECISIONS.md and AGENTS.md include these results.

Machine: MacBook Mac16,8 with a notch, macOS 26.6.2, Chrome 158.0.8127.108. Spike code is in `spike/`, scrubbed fixtures in `GhostTests/Fixtures/windowlists/`, screenshots in `docs/m0/`.

Tools written for the spike:

- `spike/windowdump.swift`: window list + process list once a second as JSON lines, `--diff` prints what appears and disappears.
- `scripts/scrub`: raw dump to fixture. Tested on a synthetic dump with fake private titles and on every real dump; the fixtures contain only system item names, share indicator texts and the `127.0.0.1` origin.
- `spike/share-test.html` + `spike/cdp.mjs`: a page that calls `getDisplayMedia()` (screen or this tab), driven over the DevTools protocol in a separate Chrome profile with no sign-in. It can also grab a frame of the captured stream, which is what a call app would send.
- `spike/ax.swift`, `spike/click.swift`: press Accessibility elements and click at screen coordinates, used to drive pickers and the "Hide" link.
- `spike/matcher.swift`: the signature matcher used for experiment 7.

## 1. Share indicator signatures

Done for Chrome (screen, window, tab, hidden bar, picker), Zoom (screen, window, hidden controls, picker), `screencapture -v` and QuickTime. Meet, Teams, Discord and Safari are still open.

### What every app has in common: Control Centre windows

On macOS 26 the system screen picker and the recording indicator are windows owned by Control Centre, visible in `CGWindowListCopyWindowInfo` with the Screen Recording permission:

| Window (owner Control Centre)                                                                                                                              | Layer        | When                                                                                                                                |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------ | ----------------------------------------------------------------------------------------------------------------------------------- |
| `SharedContentPickerDisplayControls`, `...Header`, `...Blur`, `...HintsContainer`, `SharedContentPickerDesktopBlur`, `SharedContentPickerDisplayHighlight` | 499, -1, 498 | the system picker (`SCContentSharingPicker`) is open                                                                                |
| `WindowHighlightOverlay`                                                                                                                                   | 0            | picker open, one per selectable window                                                                                              |
| `AudioVideoModule`, about 48x33, at the left end of the status items                                                                                       | 25           | on screen while something captures the screen (seen for `screencapture -v`, Chrome screen and window shares, an open system picker) |

Chrome 158 sends both "Window" and "Entire screen" through this system picker, and Safari does too, so picker detection works for any app that uses it. Detection fires as soon as the picker opens, before any frame leaves the Mac.

`AudioVideoModule` caveats: it is not always there. After a cancelled Safari picker it vanished from the window list for several minutes, and during the QuickTime recording it was absent (macOS showed a dot on the Control Centre icon instead). It probably also turns on for the microphone and camera, which is untested. Treat it as a supporting signal, never as the only one.

### Chrome (and other Chromium browsers, same strings expected)

| Phase                  | Signature                                                                                                                                                                                                 |
| ---------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Picker open            | window `Choose what to share with <origin>`, owner Google Chrome, layer 0, 608x534, on screen                                                                                                             |
| Sharing the screen     | window `<origin> is sharing your screen.`, layer 25, 459x60, on screen                                                                                                                                    |
| Sharing a window       | window `<origin> is sharing a window.`, layer 25, 445x60, on screen                                                                                                                                       |
| Bar hidden with "Hide" | the same bar window stays in the list with `kCGWindowIsOnscreen` false, `AudioVideoModule` stays on                                                                                                       |
| Stopped                | the bar goes off screen at once and stays in the list, off screen, for about 45 s (seen 12:42:54 to 12:43:40); `AudioVideoModule` turns off within 1 s                                                    |
| Sharing a tab          | no bar window at all. The window title in Accessibility gets the suffix ` – Tab content shared` and the toolbar has a group `Sharing this tab to <origin>`; the CoreGraphics window title does not change |

What this means for Ghost:

- "Bar window present" alone is not enough, because a stopped share leaves the bar in the list off screen for about 45 s, exactly like a hidden bar. Rule: bar on screen = sharing. Bar off screen + `AudioVideoModule` on = hold. Bar off screen + `AudioVideoModule` off = ended.
- Tab sharing is invisible to the window list. It needs the Accessibility permission and a look at Chrome's window titles (the suffix is localized, so Ghost needs the string per language or a structural check). Meet offers "share a tab", so this matters. New for the plan.
- `CGWindowListCopyWindowInfo(.optionAll)` returns all of this without Accessibility, but only with Screen Recording (titles are empty without it).

### Zoom 7.2.5

Recorded in solo meetings (only Dawid's account, camera off, muted). Fixture: `zoom-session.jsonl`, with the timeline of actions in `zoom-session.marks.txt`. The window owner name is `Zoom`, the process is `zoom.us`.

| Phase                           | Signature                                                                                                                                                                                                                                               |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| In a meeting, not sharing       | window `Zoom Meeting` (layer 0); processes `CptHost` and (second meeting) `aomhost` start when the meeting starts, not when sharing starts                                                                                                              |
| Picker open                     | window `Select a window or an application that you want to share`, layer 3, about 1029x641, on screen. It exists off screen during the whole meeting. Zoom uses its own picker, not the system one. While it shows thumbnails, `AudioVideoModule` is on |
| Sharing the screen              | `Annotation - Zoom` (layer 96, full screen size, on screen), `zoom annotation entrypoint` (layer 96, 56x56), `zoom share statusbar window` and `zoom share toolbar window` (layer 97), `AudioVideoModule` on                                            |
| Sharing one window              | the same, but `Annotation - Zoom` has the size of the shared window, and a `Window` label window (66x20) appears, the same one Chrome showed for a window share                                                                                         |
| Floating controls hidden (⌃⌥⌘H) | status bar and toolbar windows stay in the list off screen; `Annotation - Zoom` and `AudioVideoModule` stay on screen                                                                                                                                   |
| Stopped                         | `Annotation - Zoom` and the entrypoint disappear within 1 s, `AudioVideoModule` turns off; the status bar and toolbar windows stay in the list off screen until the meeting ends; `CptHost` and `aomhost` keep running until the meeting ends           |

What this means for Ghost:

- `Annotation - Zoom` on screen is the Zoom signal: it is there for the whole share, survives hidden controls and goes away at once when sharing stops.
- `CptHost` only means "in a meeting". PLAN.md uses it as the example of a sharing-only process; that is wrong for Zoom 7.2.5.
- The camera preview before joining turned `AudioVideoModule` on (14:16:42 to 14:16:58 in the marks), so that indicator also lights up for the camera. Muted in the meeting with the camera off, it stayed off.
- Zoom's meeting preview window title contains the account name (`<name>'s Zoom Meeting`). Window titles must never reach logs, as decided.

### `screencapture -v` and QuickTime

- `screencapture -v`: a `screencapture` process plus `AudioVideoModule` on screen. The indicator turns off about 1 s after the recording ends.
- QuickTime on macOS 26 records through the screenshot toolbar: the process `screencapture -pPviU` runs for the whole recording (spawned with `screencaptureui`), and Control Centre shows a stop button (`Item-0`, 38x33). The `-v` in the process arguments is the clean signal; reading arguments needs `sysctl(KERN_PROCARGS2)` (works for the user's own processes, to be checked in M2). `Item-0` is a generic name and not usable alone.

### Fixtures

`GhostTests/Fixtures/windowlists/`: `zoom-session` (+ `.marks.txt`), `chrome-test-screen`, `chrome-test-window`, `chrome-test-tab`, `chrome-test-hide`, `chrome-test-picker`, `chrome-test-syspicker`, `screencapture-v`, `sc-linger`, `quicktime-screen`, `quicktime-stop`, `idle-av`. Made with `scripts/scrub --every 5`, 4.7 MB in total.

## 2. Do the call apps honor `sharingType = .none`?

- Chrome (the capture path Meet uses): yes. With the red `.none` window and the green normal window from `spike/sharingtype-test.swift` on screen, a frame grabbed from Chrome's own `getDisplayMedia()` stream shows the green window and no red one (`docs/m0/exp2-chrome-capture-red-hidden.png`). This used Chrome's legacy picker (`--disable-features=UseSCContentSharingPicker`); the capture itself goes through ScreenCaptureKit either way.
- `screencapture` (full screen): the red window is missing too, which matches RESEARCH.md.
- Zoom 7.2.5: yes. Sharing the whole screen with the red and green test windows up, Dawid joined from his phone and saw the green window only (`docs/m0/exp2-zoom-viewer-red-hidden.png`, cropped from the phone screenshot; the red window would sit to the left of the green one).
- Teams: skipped on 2026-12-10 (Dawid: no time, probably behaves the same). To check before release, in M6.

Chrome and Zoom say yes, Teams is unchecked. Whether Ghost may show details while sharing before the Teams check is Dawid's call; until then the rule "no names or titles while sharing" stays.

## 3. Focus through Shortcuts

- The shortcuts can be made without the Shortcuts editor (`spike/focus/make-shortcuts.py`): a plist with one `is.workflow.actions.dnd.set` action (Do Not Disturb, `Enabled` 1 with `AssertionType` "Turned Off", or `Enabled` 0), signed with `shortcuts sign --mode anyone`. Signing worked offline in under a second. Opening the signed file shows Shortcuts' import sheet; one click on "Add Shortcut" imports it. Ghost can ship both files and open them during onboarding.
- `shortcuts run "Ghost Focus On"` takes 0.17 to 0.30 s. Running it again while Focus is on changes nothing.
- A test notification sent while Focus was on showed no banner. Notifications before and after did.
- Reading the current Focus: when any Focus is on, Control Centre puts a `FocusModes` window (38x33, layer 25) on screen, and it goes away when Focus is off. It does not say which Focus, which is fine: Ghost only needs "was a Focus already on before I turned mine on". It depends on the menu bar setting for Focus ("Show When Active" is the default). `~/Library/DoNotDisturb/DB/Assertions.json` is blocked by TCC. `INFocusStatusCenter` needs an app bundle, so it waits for M1.
- Not tested: whether the iPhone follows with "Share across devices" on.

## 4. Hiding and restoring windows

- `NSRunningApplication.hide()` and `unhide()` work on Messages, but both return `false` even when they succeed (the change happens a moment later). Ghost has to check `isHidden` after a short delay instead of trusting the return value.
- An app that was hidden before is visible as `isHidden == true`; Ghost leaves it alone and doesn't put it in the restore journal.
- Minimizing a normal Safari window with `kAXMinimizedAttribute` and restoring it works.
- A full screen window ignores the minimize: setting the attribute returns success and nothing happens. Ghost must skip full screen windows (or hide the whole app).
- Accessibility lists only the windows on the current Space. A window that went full screen (its own Space) disappeared from the AX window list. Windows on other Spaces can only be covered by hiding the whole app.
- Not tested: the browser window that holds the call. The sharing app is never hidden (decided), so for browsers Ghost can only minimize the other windows, and it needs a way to find the call window (see experiment 1, tab sharing via Accessibility).

Helper: `spike/hide-restore.swift`.

## 5. Desktop cover

- A borderless window at `desktopIconWindow + 1` (level -2147483602) with `canJoinAllSpaces` and `stationary` hides the icons and sits below every normal window (`docs/m0/exp5-desktop-with-cover.png`, captured with ScreenCaptureKit showing only the wallpaper, the icon layer and the cover).
- `NSWorkspace.desktopImageURL(for:)` returned a default macOS picture, not Dawid's actual wallpaper. The working approach: capture the Dock's `Wallpaper-*` window with ScreenCaptureKit and show that image in the cover.
- Clicks: the cover swallows them by default (safer, nothing on the desktop can be opened by accident). `--pass-through` lets them through.
- Not tested by hand: switching Spaces while the cover is up.

Helper: `spike/desktop-cover.swift`.

## 6. Notch and menu bar with Liquid Glass

Sample app: `spike/notch-demo` (SwiftPM, DynamicNotchKit 1.1.0, MIT). Screenshots in `docs/m0/exp6-*`, captured over the wallpaper only.

- `MenuBarExtra(.window)` gets Liquid Glass with no extra code (`exp6-menubarextra-dark.png`).
- A plain `NSPanel` with `.glassEffect(.regular, in: .rect(cornerRadius: 24))` looks like native glass in both modes (`exp6-glass-*`).
- DynamicNotchKit's notch style draws a black shape that extends the hardware notch (`exp6-notch-*`). That fits the notch.
- DynamicNotchKit's floating style uses `NSVisualEffectView`, the old blur, not Liquid Glass (`exp6-floating-*`). It doesn't meet the "native glass only" rule.
- In an accessory app, panels never become key, so buttons inside them draw as inactive (dimmed). Forcing `.environment(\.controlActiveState, .key)` on the content fixes it.
- On macOS 26 status items are drawn by Control Centre (our item shows up as `Item-0`). With a crowded menu bar the item can end up behind the notch: in the first run Ghost's icon was not visible at all, in a later run it was. This is a real argument for the notch and pill surfaces.
- Not done: screenshots with Reduce Transparency on (needs a System Settings toggle by Dawid).

Recommendation: write Ghost's own notch panel instead of depending on DynamicNotchKit. The notch part is small (shape, size from `NSScreen.safeAreaInsets` and `auxiliaryTopLeftArea`, hover), the pill needs its own glass panel anyway, and one panel class makes `sharingType = .none`, the window level and non-activating behavior consistent. DynamicNotchKit is MIT, so reading it is fine.

## 7. Detection cost and speed

`spike/matcher.swift` polling every second for 10 minutes:

- 599 polls, 4.17 ms per poll on average.
- 0.96 s of CPU over the first 446 s: about 0.2% of one core. Memory 11 MB.
- Time to detection: Chrome's picker 0.23 s after `getDisplayMedia()` was called, the sharing bar 0.58 s after the share started, the end of sharing 0.6 s after stop.

Both targets (under 2 s, under 1% CPU) are met with plain 1 s polling. Event-driven triggers aren't needed.

## Side findings

- System picker automation: synthetic clicks on "Share Entire Screen" worked several times for Chrome and then stopped working (the picker closed and the page never got a stream). For the automated E2E later, Chrome with `--disable-features=UseSCContentSharingPicker` and `--auto-select-desktop-capture-source=Entire screen` is reliable.

## Still open (moved to M6, needs Dawid)

1. Signatures for Meet (Chrome, signed in with a private Google account) and Discord. Teams skipped for now (moved to M6). Meetings only with yourself, nobody gets invited.
2. Experiment 2 for Teams: moved to M6.
3. Safari share signature (its prompt and the system picker didn't accept synthetic clicks).
4. Reduce Transparency screenshots for experiment 6.
5. Window on another Space (experiment 4), Spaces switching with the cover (experiment 5), iPhone and "Share across devices" (experiment 3).

## What changes in the plan

To fold into PLAN.md, DECISIONS.md and AGENTS.md once the open items are done:

- Detection sources: add the system picker (Control Centre `SharedContentPicker*`) as an early, app-independent source, and `AudioVideoModule` as a supporting one. Browser bar on screen = active, bar off screen = needs a second signal.
- Tab sharing in Chromium browsers needs Accessibility. Accessibility becomes a detection permission, not only a hiding one.
- QuickTime: detect `screencapture` with `-v` in its arguments.
- Zoom: `Annotation - Zoom` on screen, not `CptHost`.
- Focus: ship signed shortcut files, read state from the `FocusModes` window.
- Hiding: check `isHidden` after a delay, skip full screen windows, other Spaces only through app hiding.
- Desktop cover: wallpaper from a ScreenCaptureKit capture, not `desktopImageURL`.
- Notch: own `NSPanel`, not DynamicNotchKit.
- Polling every second is enough.
