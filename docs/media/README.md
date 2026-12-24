# The README's recordings

Every GIF in the [README](../../README.md) is a take of the real app, recorded by a scene in [`scripts/demos/record.sh`](../../scripts/demos/record.sh). Each scene writes three files here: `<scene>.gif` for the README, `<scene>.mp4` (H.264) for a landing page, and `<scene>.jpg`, a poster frame.

When a feature changes, update its README section and record its scene again. The landing page in `site/` plays the same MP4s and posters (`site/src/media.ts`), so rebuild and deploy it too (see `site/README.md`).

## Recording

You need a Debug build of Hideout (the script builds it), Google Chrome, Node, ffmpeg and [gifski](https://gif.ski) (`brew install ffmpeg gifski`). Terminal needs Screen Recording and Accessibility.

```
scripts/demos/record.sh --list       # every scene, and what it shows
scripts/demos/record.sh              # all of them
scripts/demos/record.sh pov watch    # some of them
```

The script takes over the Mac for a few minutes. It hides every app, turns on Dock auto-hide, hides the desktop icons and widgets, quits Openbar (it draws over the notch), lays a neutral stage over the desktop and turns Do Not Disturb on and off. It puts all of that back on exit, also after Ctrl-C. Don't touch the mouse or keyboard while it runs.

Before every take a privacy guard checks that only Finder, Hideout and the demo apps own a window on screen. It hides anything else, and if something still shows, it skips the take.

What the scenes show is made up: a meeting page (`scripts/demos/meeting.html`) in a separate Chrome profile with no sign-in, a bank statement and a `.env` with fake values (`scripts/demos/make-assets.swift`), and demo desktop icons drawn by `scripts/demos/stage.swift`. The demo rules make Preview a private app and minimize TextEdit windows titled Private or Bank. Screen recordings don't count as sharing during the takes, since the take itself is one. Debug builds take `-HideoutAllowCapture YES` so Hideout's windows show up, and `-HideoutDemoWallpaper <png>` so the desktop cover shows the stage instead of the real wallpaper.

Takes and frames go to `scripts/demos/out`, which git ignores.

## The film at the top

The README opens with a 45 second film without sound. The ghost and the desk are drawn in code; the call in the middle uses the recordings from this folder. GitHub plays a video in a README only when it was uploaded as an attachment, so the file is attached to issue 21 and the README holds its link. It was uploaded while the repository was private. After making the repository public, open the README signed out, and if the film doesn't play, attach it again and change the link.

## The call from both sides

The film under Privacy is cut in [Remotion](https://www.remotion.dev) from two takes of one script (`record.sh pov`). The first take records the screen with Hideout's windows capturable, so it shows what the presenter sees. The second leaves Hideout as it ships and saves what Chrome shares, the frames the meeting sends to everyone else (`meeting.html?record`). The viewer's call window around it is drawn in Remotion; what plays inside it is that saved share.

```
scripts/demos/record.sh pov
scripts/demos/film/render.sh   # writes pov.gif, pov.mp4 and pov.jpg here
```

The cut in `scripts/demos/film/src/Film.tsx` uses the times of the takes it was made from, and the share started 11.0 s into the first take. After a new recording, check them in Remotion Studio (`cd scripts/demos/film && npx remotion studio`). Remotion is free for individuals and teams of up to three.

## Scenes

| README section                                                          | Scene      | Files                      | What it shows                                                             | Code                                                                                  |
| ----------------------------------------------------------------------- | ---------- | -------------------------- | ------------------------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| [Privacy](../../README.md#privacy)                                      | `pov`      | `pov.gif`, `.mp4`, `.jpg`  | your screen, then what the call gets, side by side, restore               | `Hideout/Curtain/`, `Hideout/Quiet/`, `Hideout/Surfaces/Notch/`, `Hideout/Support/PrivateWindow.swift` |
| [It notices the share](../../README.md#it-notices-the-share)            | `detect`   | `detect.*`                 | the menu before and during a share                                        | `Hideout/Detection/SharingMonitor.swift`, `Hideout/Surfaces/MenuBar/`                 |
| [Hide private apps](../../README.md#hide-private-apps)                  | `hide`     | `hide.*`                   | a share starts and Hideout hides an app, a window and the desktop by itself | `Hideout/Curtain/`                                                                    |
| [Warnings while you share](../../README.md#warnings-while-you-share)    | `watch`    | `watch.*`                  | a `.env` comes to the front, the red icon, the menu's warning             | `Hideout/Watch/`                                                                      |
| [Menu bar, notch or nowhere](../../README.md#menu-bar-notch-or-nowhere) | `notch`    | `notch.*`                  | the notch opening on hover                                                | `Hideout/Surfaces/Notch/`                                                             |
| [Setup](../../README.md#setup)                                          | `setup`    | `setup.*`                  | first launch and its three permissions                                    | `Hideout/Onboarding/`                                                                 |
| [Settings](../../README.md#settings)                                    | `settings` | `settings.*`               | every Settings pane                                                       | `Hideout/Settings/`                                                                   |
