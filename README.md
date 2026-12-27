<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/media/logo-white.svg">
    <img src="docs/media/logo-black.svg" width="600" alt="Hideout">
  </picture>
</h1>

<p align="center">
  <a href="https://github.com/MF-DEEV/hideout/releases/latest"><img alt="Download for macOS" src="https://img.shields.io/badge/download-DMG-454c56?style=flat-square&labelColor=24292f&logo=apple&logoColor=white"></a>
  <a href="https://github.com/MF-DEEV/hideout/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/MF-DEEV/hideout/ci.yml?branch=main&style=flat-square&labelColor=24292f&label=CI"></a>
  <img alt="macOS 26 or newer" src="https://img.shields.io/badge/macOS-26%2B-454c56?style=flat-square&labelColor=24292f">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-454c56?style=flat-square&labelColor=24292f&logo=swift&logoColor=white">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-454c56?style=flat-square&labelColor=24292f"></a>
  <a href="#privacy"><img alt="Sends no data" src="https://img.shields.io/badge/data%20sent-none-454c56?style=flat-square&labelColor=24292f"></a>
</p>

Hideout is a macOS menu bar app for people who share their screen. When you start presenting, it turns on Do Not Disturb and hides the apps you'd rather nobody saw. While you share, it warns you if something private comes to the front. When you stop, everything comes back.

https://github.com/user-attachments/assets/1f97878c-9dd5-48ab-9d9e-5f7f4cb8131a

Requires macOS 26 or newer. Free and open source under the MIT license. Website: [hideout-mac.vercel.app](https://hideout-mac.vercel.app)

## It notices the share

Hideout watches for Google Meet and other sites sharing from Chrome, Edge, Brave or Arc, for Zoom, and for screen recordings (QuickTime, the Screenshot app, `screencapture`). About a second after a share starts, Do Not Disturb goes on and your private apps hide (see below). Both come back when the share ends. If a Focus was already on, Hideout leaves it alone.

For any other app, press Start Hideout (⌃⌥⌘G) before you share.

<p align="center"><img src="docs/media/detect.gif" width="600" alt="The Hideout menu says Watching for sharing. A meeting starts presenting, Do Not Disturb turns on, and the menu now says You're sharing your screen."></p>

## Hide private apps

When a share starts, or when you press Start Hideout, Hideout hides the apps on your private list, minimizes browser and editor windows whose title says Private, Incognito or Bank, and covers the desktop icons and widgets with your wallpaper. You don't press anything. The app you're sharing from stays where it is. Show Hidden Apps, or the end of the share, brings everything back.

To hide only when you ask, turn off "Hide them as soon as you start sharing" in Settings → Curtain and use Hide Private Apps (⌃⌥⌘P, or the button in the menu).

The default list has Messages, WhatsApp, Messenger, Telegram, Signal, Mail, Passwords, 1Password, Bitwarden, Keychain Access and Photos. Change it in Settings → Curtain.

<p align="center"><img src="docs/media/hide.gif" width="960" alt="A share starts, and Hideout by itself hides Preview with a bank statement, minimizes a note titled Private, and covers the desktop icons."></p>

## Warnings while you share

If a private app or a sensitive window comes to the front while you share, Hideout plays a sound and its menu bar icon turns red. Sensitive means a title with `.env`, `id_rsa`, `.pem`, `credentials`, `secrets`, Passwords, Private Browsing, Incognito, InPrivate or Bank, and you can add your own words. It can also hide a private app again right away; bring it back a second time and Hideout lets you have it.

<p align="center"><img src="docs/media/watch.gif" width="800" alt="A .env file comes to the front during a share. The menu bar icon turns red and the menu says Something private is in front."></p>

## Menu bar, notch or nowhere

Hideout can live in the menu bar, around the notch, or nowhere at all, with only the shortcuts. In the notch, a dot shows the state: a ring while watching, filled while sharing, red when something private is in front. Hover to open the controls. Pick in Settings → General.

<p align="center"><img src="docs/media/notch.gif" width="640" alt="Hovering the notch opens Hideout's controls."></p>

## Setup

On first launch Hideout asks for three things, each with a button that opens the right place in System Settings:

- Screen Recording, to read window names and notice a share. Hideout restarts once after you allow it.
- Accessibility, to minimize single windows and to see when a browser tab is shared.
- Two Shortcuts, "Hideout Focus On" and "Hideout Focus Off". macOS has no other way for an app to switch Focus.

Without Screen Recording, Hideout still hides whole apps and Start Hideout still works.

<p align="center"><img src="docs/media/setup.gif" width="640" alt="The setup window with Screen Recording, Accessibility and the Focus shortcuts all allowed."></p>

## Settings

<p align="center"><img src="docs/media/settings.gif" width="800" alt="A walk through the Settings panes: General, Detection, Quiet, Curtain, Watch, Permissions and About."></p>

## Install

1. Download `Hideout-<version>.dmg` from the [latest release](https://github.com/MF-DEEV/hideout/releases/latest), open it and drag Hideout to Applications.
2. Hideout isn't notarized, so macOS blocks it the first time. Either go to System Settings → Privacy & Security and click Open Anyway, or run:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Hideout.app
   ```

3. Open Hideout and allow what the setup window asks for.

## Privacy

Hideout sends nothing anywhere. Window titles stay in memory and never reach a log or a file. What Hideout changed is written to `~/Library/Application Support/Hideout/journal.json` as app and window IDs only, so it can undo it after a crash.

Hideout's own windows are hidden from screen captures (`NSWindow.sharingType = .none`), so Chrome, Zoom and `screencapture` don't pick them up. While you share, they show counts, never app names. Here is one call seen from both sides:

<p align="center"><a href="docs/media/pov.mp4"><img src="docs/media/pov.gif" width="960" alt="Two views of one call. On your screen: a bank statement and a private note are open, Start Hideout hides them, covers the desktop icons and turns on Do Not Disturb, you present, and Hideout's controls open in the notch. Then what Alex, in the call, sees: only the meeting window, and nothing at the notch. Side by side, the same second on both screens. When you're done, everything comes back."></a></p>

## Limits

- Detection reads window names, so an app update can break it. Signatures live in `Hideout/Resources/signatures.json`.
- Teams, Slack, Discord, FaceTime, Webex and Safari aren't detected yet. Use Start Hideout.
- Accessibility only sees windows on the current Space. Windows on other Spaces are covered only by hiding the whole app.
- Tested on macOS 26.6.2 only.

## Build

You need Xcode 26 or newer and XcodeGen (`brew install xcodegen`).

```sh
scripts/signing.sh
scripts/build.sh --install
scripts/check.sh
scripts/dmg.sh
```

`signing.sh` creates a self-signed certificate once, so macOS keeps Hideout's permissions when you rebuild. `build.sh --install` builds, signs and installs to `/Applications`. `check.sh` lints, builds and runs the tests. `dmg.sh` packs the Release build.

[CONTRIBUTING.md](CONTRIBUTING.md) has the project layout, how to test a real share, and the macOS behavior the code works around. [CHANGELOG.md](CHANGELOG.md) lists what changed in each version, and [SECURITY.md](SECURITY.md) says how to report a vulnerability.

## License

[MIT](LICENSE).
