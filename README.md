<p align="center"><img src="docs/media/icon.png" width="128" alt="Hideout icon"></p>

# Hideout

Hideout is a macOS menu bar app for people who share their screen. When a share starts, it turns on Do Not Disturb. One shortcut hides the apps you'd rather nobody saw, and Hideout beeps if something private comes to the front while you're sharing. When the share ends, it puts everything back.

<p align="center"><img src="docs/media/hideout-notch.gif" width="640" alt="Hideout in the notch: the dot turns blue when a screen recording starts, and the panel opens on hover"></p>

Requires macOS 26 or newer.

## What it does

- It notices Google Meet and other sites sharing from Chrome, Edge, Brave or Arc, Zoom shares, and screen recordings (QuickTime, the Screenshot app, `screencapture`). For anything else, press Start Hideout (⌃⌥⌘G) before you share.
- Do Not Disturb goes on when the share starts and off when it ends. If you already had a Focus on, Hideout leaves it alone.
- Hide Private Apps (⌃⌥⌘P) hides Messages, WhatsApp, Mail, your password manager and the rest of your list, minimizes private and bank browser windows, and covers the desktop icons with your wallpaper. The app you're sharing from stays put.
- If a `.env` file, a password manager or a bank tab comes to the front while you share, Hideout plays a sound and its icon turns red.
- Everything comes back when the share ends, when you quit, or on the next launch if Hideout crashed.

Hideout can sit in the menu bar, around the notch, or nowhere at all (shortcuts only). Pick in Settings → General.

## Install

1. Download `Hideout-<version>.dmg` from Releases, open it and drag Hideout to Applications.
2. Hideout isn't notarized, so macOS blocks it the first time. Either go to System Settings → Privacy & Security and click Open Anyway, or run:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Hideout.app
   ```

3. On first launch Hideout asks for three things:
   - Screen Recording, to read window names and notice a share. Hideout restarts once after you allow it.
   - Accessibility, to minimize single windows and to see when a browser tab is shared.
   - Two Shortcuts, "Hideout Focus On" and "Hideout Focus Off". macOS has no other way for an app to switch Focus.

Without Screen Recording, Hideout still hides whole apps and Start Hideout still works.

## Privacy

Hideout sends nothing anywhere. Window titles stay in memory and never reach a log or a file. What Hideout changed is written to `~/Library/Application Support/Hideout/journal.json` as app and window IDs only, so it can undo a crash.

Hideout's own windows are hidden from screen captures (`NSWindow.sharingType = .none`). On macOS 26.6.2 that kept them out of Chrome's capture, a Zoom viewer and `screencapture`. Teams isn't tested yet, so while you share, Hideout's windows show counts and never app names.

## Limits

- Detection reads window names, so an app update can break it. Signatures live in `Hideout/Resources/signatures.json`.
- Teams, Slack, Discord, FaceTime, Webex and Safari aren't detected yet. Use Start Hideout.
- Accessibility only sees windows on the current Space. Windows on other Spaces are covered only by hiding the whole app.
- Hideout is tested on macOS 26.6.2 only.

## Build

You need Xcode 26 or newer and XcodeGen (`brew install xcodegen`).

```sh
scripts/signing.sh
scripts/build.sh --install
scripts/check.sh
scripts/dmg.sh
```

`signing.sh` creates a self-signed certificate once, so macOS keeps Hideout's permissions when you rebuild. `build.sh --install` builds, signs and installs to `/Applications`. `check.sh` lints, builds and runs the tests. `dmg.sh` packs the Release build. The plan (in Polish) is in [docs/PLAN.md](docs/PLAN.md).

## License

[MIT](LICENSE).
