# Research notes

Collected on 2026-12-10 from web searches. Forum posts and blogs are not authoritative, so anything marked "verify" gets checked in M0.

## Competition

- Muzzle: a menu bar app that turns on Do Not Disturb when sharing starts in Zoom, Slack, Skype, Hangouts, BlueJeans and similar apps. It only mutes notifications and leans on the system DND. Most coverage dates from its 2017-2018 launch. [Product Hunt](https://www.producthunt.com/products/muzzle), [AlternativeTo](https://alternativeto.net/software/muzzle/about)
- Nonja: collects notifications from Notification Center into a menu bar list. It does nothing about sharing. [AlternativeTo](https://alternativeto.net/software/nonja/)
- The searches turned up no app that combines muting, hiding windows and warnings about on-screen content. That gap is what Ghost fills.

## Detecting screen sharing

- Apple offers no public API that says another process is capturing the screen. Developers keep asking on the forums without getting an answer. [How to detect screen sharing on macOS?](https://developer.apple.com/forums/thread/667549), [Detecting or restricting ScreenCaptureKit capture](https://developer.apple.com/forums/thread/859592)
- One forum reply suggests checking whether a `screencapture` process is running. That only catches that tool, not Zoom or browsers.
- The workable approach is heuristics: look for each app's "you are sharing" indicator window in `CGWindowListCopyWindowInfo`, plus helper processes (Zoom's `CptHost`), plus a manual mode. Exact window names per app: verify in M0.

## Hiding windows from capture

- Since macOS 15.4, `NSWindow.sharingType = .none` (`kCGWindowSharingStateSharingNone`) no longer excludes a window from ScreenCaptureKit. A post tested on macOS 26.3.1 reports the same. [Apple forum thread 792152](https://developer.apple.com/forums/thread/792152)
- A blog says the flag still works against legacy `CGWindowListCreateImage` captures but not `SCStream`, and that Zoom uses ScreenCaptureKit. Reports about Meet and Teams conflict. [Product Hunt write-up](https://www.producthunt.com/p/jobpath/how-apps-hide-windows-from-screen-capture-and-what-broke-in-macos-15)
- Zoom showed a flickering window with this flag as early as 2023. [Zoom community](https://community.zoom.com/t5/Meetings/Flickering-window-in-the-screen-capture-of-Zoom-Mac-desktop/m-p/110428)
- Consequence for Ghost: treat every Ghost window as visible to viewers. Verify on macOS 26.6 in M0.

## Liquid Glass (macOS 26+)

- SwiftUI: `glassEffect(_:in:)` (default variant `.regular`, default shape capsule), with `.interactive()` and `.tint()` chainable. `GlassEffectContainer` groups glass elements because glass can't sample other glass, and it shares one sampling region for performance. `glassEffectID` with a namespace morphs elements between states. Buttons use `.buttonStyle(.glass)` and `.glassProminent`.
- AppKit: `NSGlassEffectView`.
- Apple advises applying glass to custom controls sparingly.
- Sources: [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass), [WWDC25 session 323](https://developer.apple.com/videos/play/wwdc2025/323/), [Landmarks sample](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass), [LiquidGlassReference](https://github.com/conorluddy/LiquidGlassReference)
- Not found: how `MenuBarExtra` windows pick up glass. Check in M0.

## macOS 27 Golden Gate (released September 2026)

- Adds a slider for Liquid Glass translucency (clear or tinted), removes most menu icons, and makes active windows more distinct. [9to5Mac](https://9to5mac.com/2026/09/14/macos-27-golden-gate-now-available-here-is-everything-new/), [TechRadar](https://www.techradar.com/computing/mac-os/macos-27-golden-gate-announced-at-wwdc-2026-heres-everything-you-need-to-know)
- The searches found no new screen-sharing privacy feature in macOS 27 that would overlap with Ghost.

## Distribution without notarization

- Homebrew 5.0.0 deprecated casks that fail Gatekeeper, and Homebrew disabled them in September 2026 (casks carry `disable_date` 2026-09-01). The `--no-quarantine` flag is deprecated too. [Homebrew 5.0.0](https://brew.sh/2025/11/12/homebrew-5.0.0), [Homebrew 6.0.0](https://brew.sh/2026/06/11/homebrew-6.0.0/)
- An unnotarized app gets blocked on first launch. Users approve it in System Settings or remove the quarantine attribute.

## Notch

- DynamicNotchKit: MIT, wraps SwiftUI views in a notch panel, and falls back to a floating window on Macs without a notch. Sources disagree on the minimum macOS (12 or 13). Latest listed release 1.1.0. Its Liquid Glass support is unknown: verify in M0. [GitHub](https://github.com/MrKai77/DynamicNotchKit), [Swift Package Index](https://swiftpackageindex.com/mrkai77/DynamicNotchKit)
- Other open source notch projects for reference: [OpenNook](https://swiftpackageindex.com/athledev-labs/opennook), [NotchFlow](https://github.com/zzfadi/NotchFlow).
