# The README's recordings

Every GIF in the [README](../../README.md) is a take of the real app, recorded by a scene in [`scripts/demos/record.sh`](../../scripts/demos/record.sh). Each scene writes three files here: `<scene>.gif` for the README, `<scene>.mp4` (H.264) for a landing page, and `<scene>.jpg`, a poster frame.

When a feature changes, update its README section and record its scene again.

## Recording

You need a Debug build of Hideout (the script builds it), Google Chrome, Node, ffmpeg and [gifski](https://gif.ski) (`brew install ffmpeg gifski`). Terminal needs Screen Recording and Accessibility.

```
scripts/demos/record.sh --list       # every scene, and what it shows
scripts/demos/record.sh              # all of them
scripts/demos/record.sh hero watch   # some of them
```

The script takes over the Mac for a few minutes. It hides every app, turns on Dock auto-hide, hides the desktop icons and widgets, quits Openbar (it draws over the notch), lays a neutral stage over the desktop and turns Do Not Disturb on and off. It puts all of that back on exit, also after Ctrl-C. Don't touch the mouse or keyboard while it runs.

Before every take a privacy guard checks that only Finder, Hideout and the demo apps own a window on screen. It hides anything else, and if something still shows, it skips the take.

What the scenes show is made up: a meeting page (`scripts/demos/meeting.html`) in a separate Chrome profile with no sign-in, a bank statement and a `.env` with fake values (`scripts/demos/make-assets.swift`), and demo desktop icons drawn by `scripts/demos/stage.swift`. The demo rules make Preview a private app and minimize TextEdit windows titled Private or Bank. Screen recordings don't count as sharing during the takes, since the take itself is one. Debug builds take `-HideoutAllowCapture YES` so Hideout's windows show up, and `-HideoutDemoWallpaper <png>` so the desktop cover shows the stage instead of the real wallpaper.

Takes and frames go to `scripts/demos/out`, which git ignores.

## Scenes

| README section                                                          | Scene      | Files                      | What it shows                                                             | Code                                                                                  |
| ----------------------------------------------------------------------- | ---------- | -------------------------- | ------------------------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| Intro                                                                   | `hero`     | `hero.gif`, `.mp4`, `.jpg` | a meeting presents, Do Not Disturb, Hide Private Apps, the notch, restore | `Hideout/Detection/`, `Hideout/Quiet/`, `Hideout/Curtain/`, `Hideout/Surfaces/Notch/` |
| [It notices the share](../../README.md#it-notices-the-share)            | `detect`   | `detect.*`                 | the menu before and during a share                                        | `Hideout/Detection/SharingMonitor.swift`, `Hideout/Surfaces/MenuBar/`                 |
| [Hide private apps](../../README.md#hide-private-apps)                  | `hide`     | `hide.*`                   | Hide Private Apps from the menu: an app, a window, the desktop            | `Hideout/Curtain/`                                                                    |
| [Warnings while you share](../../README.md#warnings-while-you-share)    | `watch`    | `watch.*`                  | a `.env` comes to the front, the red icon, the menu's warning             | `Hideout/Watch/`                                                                      |
| [Menu bar, notch or nowhere](../../README.md#menu-bar-notch-or-nowhere) | `notch`    | `notch.*`                  | the notch opening on hover                                                | `Hideout/Surfaces/Notch/`                                                             |
| [Setup](../../README.md#setup)                                          | `setup`    | `setup.*`                  | first launch and its three permissions                                    | `Hideout/Onboarding/`                                                                 |
| [Settings](../../README.md#settings)                                    | `settings` | `settings.*`               | every Settings pane                                                       | `Hideout/Settings/`                                                                   |
