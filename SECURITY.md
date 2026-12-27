# Security

## Report a vulnerability

Please don't describe it in a public issue. Use "Report a vulnerability" in the repository's Security tab.

Say which version you run (Settings → About), how to reproduce the problem and what someone could do with it. Fixes go into the latest release.

## What to expect from Hideout

Hideout asks for Screen Recording and Accessibility, two of the strongest permissions macOS has. What it does with them:

- Screen Recording lets it read window titles, which is how it notices a share, and take one picture of your wallpaper to cover the desktop icons. It doesn't record your screen.
- Accessibility lets it minimize single windows and see when a browser tab is shared.
- Window titles stay in memory. They never reach a log, a file or the network, and Hideout makes no network requests.

Hideout lowers the chance that something private shows up in a call. It isn't a guarantee: detection takes about a second, some apps aren't detected (see [Limits](README.md#limits)), and macOS has no way for an app to block another app from capturing the screen.

The app is signed with a self-signed certificate and isn't notarized, so Gatekeeper can't vouch for it. Download it only from this repository's [releases](https://github.com/MF-DEEV/hideout/releases) and compare the SHA-256 in the release notes, or build it yourself.
