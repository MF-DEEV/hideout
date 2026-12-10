<p align="center"><img src="docs/media/icon.png" width="128" alt="Ghost icon"></p>

# Ghost

Ghost is a macOS menu bar app for people who share their screen. When a share starts, it turns on Do Not Disturb. One shortcut hides the apps you'd rather nobody saw, and Ghost beeps if something private comes to the front while you're sharing. When the share ends, it puts everything back.

<p align="center"><img src="docs/media/ghost-notch.gif" width="640" alt="Ghost in the notch: the dot turns blue when a screen recording starts, and the panel opens on hover"></p>

Working name. Requires macOS 26 or newer.

## What it does

- It notices Google Meet and other sites sharing from Chrome, Edge, Brave or Arc, Zoom shares, and screen recordings (QuickTime, the Screenshot app, `screencapture`). For anything else, press Go Ghost (⌃⌥⌘G) before you share.
- Do Not Disturb goes on when the share starts and off when it ends. If you already had a Focus on, Ghost leaves it alone.
- Hide Private Apps (⌃⌥⌘P) hides Messages, WhatsApp, Mail, your password manager and the rest of your list, minimizes private and bank browser windows, and covers the desktop icons with your wallpaper. The app you're sharing from stays put.
- If a `.env` file, a password manager or a bank tab comes to the front while you share, Ghost plays a sound and its icon turns red.
- Everything comes back when the share ends, when you quit, or on the next launch if Ghost crashed.

Ghost can sit in the menu bar, around the notch, or nowhere at all (shortcuts only). Pick in Settings → General.

## Install

1. Download `Ghost-<version>.dmg` from Releases, open it and drag Ghost to Applications.
2. Ghost isn't notarized, so macOS blocks it the first time. Either go to System Settings → Privacy & Security and click Open Anyway, or run:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Ghost.app
   ```

3. On first launch Ghost asks for three things:
   - Screen Recording, to read window names and notice a share. Ghost restarts once after you allow it.
   - Accessibility, to minimize single windows and to see when a browser tab is shared.
   - Two Shortcuts, "Ghost Focus On" and "Ghost Focus Off". macOS has no other way for an app to switch Focus.

Without Screen Recording, Ghost still hides whole apps and Go Ghost still works.

## Privacy

Ghost sends nothing anywhere. Window titles stay in memory and never reach a log or a file. What Ghost changed is written to `~/Library/Application Support/Ghost/journal.json` as app and window IDs only, so it can undo a crash.

Ghost's own windows are hidden from screen captures (`NSWindow.sharingType = .none`). On macOS 26.6.2 that kept them out of Chrome's capture, a Zoom viewer and `screencapture`. Teams isn't tested yet, so while you share, Ghost's windows show counts and never app names.

## Limits

- Detection reads window names, so an app update can break it. Signatures live in `Ghost/Resources/signatures.json`.
- Teams, Slack, Discord, FaceTime, Webex and Safari aren't detected yet. Use Go Ghost.
- Accessibility only sees windows on the current Space. Windows on other Spaces are covered only by hiding the whole app.
- Ghost is tested on macOS 26.6.2 only.

## Build

You need Xcode 26 or newer and XcodeGen (`brew install xcodegen`).

```sh
scripts/signing.sh
scripts/build.sh --install
scripts/check.sh
scripts/dmg.sh
```

`signing.sh` creates a self-signed certificate once, so macOS keeps Ghost's permissions when you rebuild. `build.sh --install` builds, signs and installs to `/Applications`. `check.sh` lints, builds and runs the tests. `dmg.sh` packs the Release build. The plan (in Polish) is in [docs/PLAN.md](docs/PLAN.md).

## License

[MIT](LICENSE).
