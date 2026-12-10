# Research notes

Collected on 2026-12-10 from web searches and from tests on Dawid's Mac (macOS 26.6.2, Xcode 27.2). Forum posts and blogs are not authoritative, so anything marked "verify" gets checked in M0.

## Competition

- Muzzle: a menu bar app that turns on Do Not Disturb when sharing starts in Zoom, Slack, Skype, Hangouts, BlueJeans and similar apps. It only mutes notifications and leans on the system DND. Most coverage dates from its 2017-2018 launch. [Product Hunt](https://www.producthunt.com/products/muzzle), [AlternativeTo](https://alternativeto.net/software/muzzle/about)
- Nonja: collects notifications from Notification Center into a menu bar list. It does nothing about sharing. [AlternativeTo](https://alternativeto.net/software/nonja/)
- The searches turned up no app that combines muting, hiding windows and warnings about on-screen content.

## Detecting screen sharing

- Apple offers no public API that says another process is capturing the screen. Developers keep asking on the forums without getting an answer. [How to detect screen sharing on macOS?](https://developer.apple.com/forums/thread/667549), [Detecting or restricting ScreenCaptureKit capture](https://developer.apple.com/forums/thread/859592)
- One forum reply suggests checking whether a `screencapture` process is running. That only catches that tool, not Zoom or browsers.
- The workable approach is heuristics: look for each app's "you are sharing" indicator window in `CGWindowListCopyWindowInfo`, plus processes that exist only while sharing (Zoom's `CptHost`), plus a manual mode. Exact window names per app: verify in M0.
- Tested here: without the Screen Recording permission, other apps' window names come back empty (a few WindowServer and Dock windows keep theirs) and `kCGWindowSharingState` reads 0 for 135 of 139 windows. Owner, PID, layer and bounds are always there.

## Hiding windows from capture

- Forum posts report that since macOS 15.4, `NSWindow.sharingType = .none` (`kCGWindowSharingStateSharingNone`) no longer excludes a window from ScreenCaptureKit, including one tested on macOS 26.3.1. [Apple forum thread 792152](https://developer.apple.com/forums/thread/792152)
- A blog says the flag still works against legacy `CGWindowListCreateImage` captures but not `SCStream`, and that Zoom uses ScreenCaptureKit. Reports about Meet and Teams conflict. [Product Hunt write-up](https://www.producthunt.com/p/jobpath/how-apps-hide-windows-from-screen-capture-and-what-broke-in-macos-15)
- Zoom showed a flickering window with this flag as early as 2023. [Zoom community](https://community.zoom.com/t5/Meetings/Flickering-window-in-the-screen-capture-of-Zoom-Mac-desktop/m-p/110428)
- Tested here on macOS 26.6.2 (2026-12-10), and the result contradicts those posts. One process showed a red borderless window with `sharingType = .none` and a green normal window next to it, both at screen-saver level. A second process captured the display. The green window showed up in an `SCStream` frame, an `SCScreenshotManager` capture, an `SCContentFilter(desktopIndependentWindow:)` capture and `screencapture -x`. The red one showed up in none of them (the per-window capture came back black), even though `SCShareableContent` still lists it. The window list reports `kCGWindowSharingState` 0 for the `.none` window and 1 for the normal one.
- Still unknown: whether Zoom, Meet and Teams capture the same way. That is M0 experiment 2.

## Liquid Glass (macOS 26+)

- SwiftUI: `glassEffect(_:in:)` (default variant `.regular`, default shape capsule), with `.interactive()` and `.tint()` chainable. `GlassEffectContainer` groups glass elements because glass can't sample other glass, and it shares one sampling region for performance. `glassEffectID` with a namespace morphs elements between states. Buttons use `.buttonStyle(.glass)` and `.glassProminent`.
- AppKit: `NSGlassEffectView`.
- All of these, plus `MenuBarExtra` with the window style, typecheck against the Xcode 27.2 SDK with a macOS 26 target.
- Apple advises applying glass to custom controls sparingly.
- Sources: [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass), [WWDC25 session 323](https://developer.apple.com/videos/play/wwdc2025/323/), [Landmarks sample](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass), [LiquidGlassReference](https://github.com/conorluddy/LiquidGlassReference)
- Not found: how `MenuBarExtra` windows pick up glass. Check in M0.

## macOS 26 and 27 appearance settings

- macOS 26.6.2 already has a Liquid Glass look setting in Appearance ("Choose your preferred look for Liquid Glass": Clear or Tinted). It is locked while Reduce Transparency is on (from the system's Appearance strings).
- macOS 27 Golden Gate (released September 2026) adds a translucency slider, removes most menu icons, and makes active windows more distinct. [9to5Mac](https://9to5mac.com/2026/09/14/macos-27-golden-gate-now-available-here-is-everything-new/), [TechRadar](https://www.techradar.com/computing/mac-os/macos-27-golden-gate-announced-at-wwdc-2026-heres-everything-you-need-to-know)
- The searches found no new screen-sharing privacy feature in macOS 27 that would overlap with Ghost.

## Focus and Shortcuts

- The "Set Focus" action exists in Shortcuts on macOS 26.6.2 (WorkflowKit strings).
- `shortcuts run "<name>"` works. `shortcuts sign --mode anyone` is valid but also needs `-i <input>` and `-o <output>`.

## Distribution without notarization

- Homebrew 5.0.0 deprecated casks that fail Gatekeeper, and Homebrew disabled them in September 2026. Affected casks carry `disable! date: "2026-09-01", because: :fails_gatekeeper_check`. The `--no-quarantine` flag is deprecated too. [Homebrew 5.0.0](https://brew.sh/2025/11/12/homebrew-5.0.0), [Homebrew 6.0.0](https://brew.sh/2026/06/11/homebrew-6.0.0/)
- An unnotarized app gets blocked on first launch. Users approve it in System Settings or remove the quarantine attribute.
- `tccutil reset Accessibility <bundle id>` and `tccutil reset ScreenCapture <bundle id>` both work on 26.6.2.

## Notch

- DynamicNotchKit: MIT, wraps SwiftUI views in a notch panel, and falls back to a floating window on Macs without a notch. Release 1.1.0 requires macOS 13 (`Package.swift`). Its Liquid Glass support is unknown: verify in M0. [GitHub](https://github.com/MrKai77/DynamicNotchKit), [Swift Package Index](https://swiftpackageindex.com/mrkai77/DynamicNotchKit)
- Another open source notch framework for reference: [OpenNook](https://github.com/twinkling-reality/opennook) (Apache-2.0, so read only; don't copy into MIT code without attribution).
