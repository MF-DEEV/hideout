# Ghost

Working name. Ghost is a macOS menu bar app that gets your Mac ready for screen sharing. When you start sharing, it turns on Focus, offers to hide the apps you marked as private, and warns you if something sensitive comes up on screen. When you stop, it puts everything back.

Status: early. Ghost notices when you share your screen in Chrome (Meet and other sites) or Zoom, or record it, and turns on Do Not Disturb until you stop. Press ⌃⌥⌘G (Go Ghost) to turn it on by hand for any other app. While you share, ⌃⌥⌘P (Hide Private Apps) hides the apps on your private list, minimizes private and bank browser windows and covers the desktop icons. Everything comes back when you stop. If something private comes to the front while you share (a `.env` file, a password manager, a bank tab), Ghost plays a sound and turns its icon red. The plan is in [docs/PLAN.md](docs/PLAN.md) (in Polish).

Ghost can live in the menu bar, around the notch, or nowhere at all (shortcuts only). Pick in Settings → General.

Requires macOS 26 or newer.

## Build

You need Xcode 26 or newer and XcodeGen (`brew install xcodegen`).

```sh
scripts/signing.sh
scripts/build.sh --install
scripts/check.sh
```

`signing.sh` creates a self-signed certificate once, so macOS keeps Ghost's permissions when you rebuild. `build.sh --install` builds Ghost, signs it and puts it in `/Applications`. `check.sh` lints, builds and runs the tests.

License: [MIT](LICENSE).
