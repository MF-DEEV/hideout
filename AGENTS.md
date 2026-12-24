# AGENTS.md

Hideout (called Ghost until 2026-12-10) is a native macOS menu bar app that gets a Mac ready for screen sharing. It turns on Focus when sharing starts, offers to hide apps the user marked as private, and warns when something confidential comes on screen. When sharing ends, it puts everything back.

## Status

- 2026-12-10: planning finished.
- 2026-12-10: M0 spike done, results in [docs/M0-RESULTS.md](docs/M0-RESULTS.md), draft PR #2 (`spike/m0`). Teams and a few small checks moved to M6.
- 2026-12-10: M1 skeleton done on `feat/m1-skeleton`: menu bar app, Settings with empty panes, onboarding with live permission status, stable signing, `scripts/build.sh`, `scripts/check.sh`. Grants survived a rebuild (build 1 to build 2, same designated requirement).
- 2026-12-10: M2 detection and Quiet on `feat/m2-detection-quiet`: signatures in `Hideout/Resources/signatures.json`, a 1 s poll, a sharing session with hold and manual mode, Do Not Disturb through the shortcuts, a restore journal, the Start Hideout hotkey (⌃⌥⌘G). Checked end to end with a real Chrome share, a `kill -9` mid-share and a Focus that was already on.
- 2026-12-10: M3 Curtain on `feat/m3-curtain`: rules in `curtain.json`, Hide Private Apps (⌃⌥⌘P or the menu) hides whole apps and minimizes windows by title, a desktop cover, restore on share end, quit and after a crash. The sharing app is never hidden. Checked end to end with Calculator and TextEdit test rules.
- 2026-12-10: M4 Watch on `feat/m4-watch`: while sharing, a private app or a sensitive title (`.env`, `id_rsa`, Bank...) in front plays a sound and turns the menu bar icon red; optionally Hideout hides the app again once. Settings in `watch.json`. Checked end to end with TextEdit and Calculator.
- 2026-12-10: M5 notch on `feat/m5-notch`: Settings → General → Show Hideout: menu bar, around the notch (a glass pill on screens without one), or nowhere. Switches live. Settings and Setup are AppKit windows (`AppWindows`) so any surface can open them; reopening Hideout from Finder opens Settings.
- 2026-12-10: M6 release on `feat/m6-release`: app icon (`Hideout/Resources/Hideout.icon`, an own ghost glyph, no SF Symbol), `scripts/dmg.sh`, README with a GIF, release v0.1.0 on GitHub (private repo). The things only Dawid can do are listed under "Waiting for Dawid" below.
- 2026-12-10: renamed Ghost → Hideout (Dawid's pick). The bundle ID `io.github.mf-deev.ghost`, the signing identity "Ghost Local Signing" and its `ghost-signing` keychain keep the old name on purpose: changing them drops the users' grants. The Focus shortcuts are now "Hideout Focus On/Off".
- 2026-12-10: README rewritten per feature with GIFs recorded from the real app by `scripts/demos/record.sh` (see `docs/media/README.md`). Recording found that desktop widgets sat above the desktop cover; fixed (`desktopIconWindow + 3`).
- 2026-12-10: The README opens with a two-view film (your screen, then what the call gets), cut in Remotion from two real takes: `record.sh pov`, then `scripts/demos/film/render.sh`. Replaced the old hero GIF.
- 2026-12-10: logo on `feat/logo`: an outlined HIDEOUT wordmark with sagging letter bottoms and a leaning ghost in a fedora (Dawid's pick from a set of variants). `docs/media/logo-white.svg` and `logo-black.svg` (the README picks one by color scheme); the film's end card draws it from `scripts/demos/film/src/logo.ts`, which holds the same paths.
- 2026-12-10: Dawid is away and asked the agent to work through M2 to M6 on its own and merge each milestone's pull request itself after verifying it. Anything that needs Dawid (granting permissions, calls with other people, Teams, macOS 27) is written down for later.
- 2026-12-11: landing page in `site/` on `feat/site` (Vite, React, Tailwind, Motion, Lenis): the logo's ghost in nine poses, the README recordings playing in cartoon TVs, black and white only. Deployed to Vercel (mf-deev account, project `hideout`). How it is built and deployed is in [site/README.md](site/README.md).
- 2026-12-11: the app takes the website's look on `feat/brand-ui` (Dawid's call): ink and off-white lines, Bungee headings, outlined pill buttons, an outlined switch, the logo ghost in a pose per state (`Hideout/Brand/`), a ghost menu bar icon and a new app icon. Always dark; red only for the warning. Checked end to end with a real Chrome share and a `.env` in front.
- 2026-12-11: #15 (site) and #16 (new look) merged; release v0.1.2 (build 15) on GitHub as the latest release, with the DMG; the site deployed from `main`. The Download buttons point at `releases/latest`, so GitHub must keep a non-prerelease release as latest.
- 2026-12-11: 0.1.3: private apps hide by themselves when a share starts or Start Hideout is pressed (`hideWhenSharingStarts`, on by default, Settings → Curtain), before Do Not Disturb. The hide scene and the film were recorded again; the film's take now presses only ⌃⌥⌘G. The site is lighter on phones (no SVG line boil, grain or Lenis on touch screens, `svh` instead of `dvh`, ghosts move only while on screen). `make-focus-shortcuts.py` retries `shortcuts sign`, which fails now and then.
- 2026-12-12: 0.1.4: the ghost's edges are no longer cut off (the canvas draws 20% past its frame, so the outline, a swinging magnifier or a jumping hat show), and the notch panel no longer loses its bottom outline (its content height arrives while the panel is opening, so the panel now moves through the animator instead of `setFrame(_:display:animate:)`, whose animation finished on the old height).
- 2026-12-24: the README opens with a 45 second film led by the logo's ghost (attached to issue 21, see `docs/media/README.md`). The two-view film moved under Privacy.

Read these before starting:

1. [docs/PLAN.md](docs/PLAN.md): the full plan (in Polish): modules, surfaces, design, distribution, tests, milestones M0 to M6.
2. [docs/DECISIONS.md](docs/DECISIONS.md): what is decided and why.
3. [docs/RESEARCH.md](docs/RESEARCH.md): what the research and local tests found, with sources.
4. [docs/M0-SPIKE.md](docs/M0-SPIKE.md) and [docs/M0-RESULTS.md](docs/M0-RESULTS.md): the spike and what it found (signatures, Focus, hiding, cover, notch, polling cost).

## Working with Dawid

The owner is Dawid Buszta (GitHub `MF-DEEV`).

- Talk to Dawid in Polish. Keep chat replies short: 2 to 5 lines with the point and the next action. Give details only when asked, in plain language.
- In anything written for Dawid (docs, commit messages, PR text), never use the em dash. Use a plain hyphen, a comma or a period.
- Command blocks meant for pasting carry no inline `# comments`.
- Don't publish anything as a Claude Artifact. Mockups and reports go in local files (HTML opened in the browser) or in the reply.
- Don't use the Claude in Chrome extension, and don't use the `~/.argent/chrome-profile` browser profile (it belongs to Dawid's company).
- Test with Dawid's private accounts only, never with company (Lutra) accounts.
- Run longer prose for people (README, landing copy, long PR descriptions) and all UI strings through a humanizer pass (the `humanizer:humanizer` skill, if your harness has it).

## Git rules

- Never commit to or push to `main`. It changes only through pull requests that Dawid merges.
- `main` starts with an empty bootstrap commit, and the planning docs arrive with the `docs/project-plan` pull request. If that PR isn't merged yet, branch from `docs/project-plan` instead of `main`, and don't push to it.
- Work on `feat/`, `fix/`, `docs/` or `spike/` branches. Everything M0 produces (`docs/M0-RESULTS.md`, `docs/m0/` screenshots, scrubbed fixtures, `scripts/scrub`, the `spike/` code including `spike/share-test.html`) reaches `main` through a pull request, like everything else. The `spike/` code stays in the repo for reference but never becomes part of the app target.
- Commit and push often. At the end of every milestone (M0, M1, ...) open a draft pull request to `main` without being asked; Dawid merges it. Other pull requests only when Dawid asks, always as drafts.
- No AI attribution anywhere: no `Co-Authored-By` lines, no "Generated with" taglines, no `--author` overrides. Commits use Dawid's git identity (`Dawid Buszta <344369893+MF-DEEV@users.noreply.github.com>`, already the global git config).
- Commit messages follow Conventional Commits: `feat:`, `fix:`, `docs:`, `chore:`, `test:`, `refactor:`.

## Definition of done

- `scripts/check.sh` passes (`swift-format lint --strict`, build, tests).
- The change has been run end to end in the real app: build, install, trigger the real flow (start a real share, watch Hideout react) and confirm the result. Type checks and unit tests alone don't count.
- For UI changes: screenshots of every surface you touched. Hideout is always dark, so one appearance is enough; check one with Reduce Motion on.
- Prove a suspected bug with a repro before fixing it, and re-run the repro after the fix.

## Environment

- Apple Silicon MacBook with a notch (Mac16,8), no external display, macOS 26.6.2 (Tahoe), Xcode 27.2, Swift 6.4.2, `swift-format` 6.4.4 in the toolchain.
- Installed call apps: Google Chrome, Zoom 7.2.5 (signed in with Dawid's private account, has Screen Recording), Microsoft Teams, Discord. Not installed: Slack, Arc, OBS, Webex, Loom, CleanShot. `brew install --cask` for pkg-based casks needs `sudo`, which an agent can't type: fetch with `brew fetch --cask` and open the pkg so Dawid can install it.
- Terminal has Screen Recording and Accessibility. The Focus shortcuts "Hideout Focus On" and "Hideout Focus Off" are installed (made by `spike/focus/make-shortcuts.py`).
- Call tests: meetings only with Dawid himself, never invite or call anyone. Ask Dawid before installing anything. XcodeGen 2.49 is installed.
- Repo: `~/Desktop/Projekty/hideout`, GitHub `MF-DEEV/hideout` (private for now; it will go public as open source under MIT).
- `gh` is logged in as `MF-DEEV`.

## Decided, in short

Reasons are in [docs/DECISIONS.md](docs/DECISIONS.md).

- Swift 6 + SwiftUI, with AppKit where SwiftUI can't reach. The Xcode project is generated from `project.yml` by XcodeGen (`brew install xcodegen`); `Hideout.xcodeproj` is not committed.
- macOS 26 is the minimum. Test on 26, and on 27 before release.
- UI in English only, strings in a String Catalog.
- Hideout's own look, the same as the logo and the website (2026-12-11, replaces "native look only"): the logo's ink, an off-white line, Bungee headings, the system font for text, drawn outlines, always dark. Red only when something private is in front. The pieces live in `Hideout/Brand/`: `Brand` (colors, fonts, buttons, switch, keys, sections), `GhostView` (the logo ghost in poses, from `LogoPaths`), `GhostIcon` (menu bar icon), `LogoMark`.
- Surfaces: menu bar (default), notch, floating pill (later), or none. Notch and pill use Hideout's own `NSPanel` (black with a drawn outline), not DynamicNotchKit. Menu bar, notch and pill can be combined; "none" excludes the rest and leaves only hotkeys and sounds.
- Everything free: no Apple Developer account, no notarization. A stable self-signed signing identity, a DMG in GitHub Releases, Sparkle once the repo is public, no official Homebrew cask.
- Hideout turns on Focus by itself when sharing starts. Private apps hide by themselves when a share starts or Start Hideout is pressed (on by default since 0.1.3, Settings → Curtain); Hide Private Apps (⌃⌥⌘P) still hides by hand. Calls and screen recordings have separate toggles. OCR waits for v2, and there is one rule set (no profiles) to start.
- Detection state is a set of active sources plus a "hold" state, so overlapping sources work and a hidden sharing bar doesn't end the session.
- A restore journal on disk (IDs only) lets Hideout undo its changes after a crash or force quit.
- Hideout never hides the app or window doing the sharing.
- Zero telemetry. Window titles and OCR text never reach disk or logs.

## Platform facts that shape the design

Read these before designing anything. Sources and test details are in [docs/RESEARCH.md](docs/RESEARCH.md).

1. No public macOS API reports that another app is capturing the screen. Detection has to combine the window list, running processes and a manual mode.
2. `NSWindow.sharingType = .none` hid a window from ScreenCaptureKit (`SCStream`, `SCScreenshotManager`), from `screencapture`, from Chrome's captured stream (Meet's path) and from a Zoom viewer on this Mac (macOS 26.6.2, tested 2026-12-10). Forum posts claim it stopped working on 15.4+. Teams is untested (M6). Until then, Hideout windows use `.none` but show no app names, titles or matched text while sharing.
3. Without the Screen Recording permission, `CGWindowListCopyWindowInfo` returns empty `kCGWindowName` for other apps' windows and reports `kCGWindowSharingState` as 0 for almost every window. Owner names, PIDs, layers and bounds are still there.
4. Focus (Do Not Disturb) has no public API. Toggle it with a Shortcuts shortcut that uses the "Set Focus" action (it exists on 26.6.2), run through `shortcuts run "<name>"`. To distribute a shortcut file: `shortcuts sign --mode anyone -i <in> -o <out>`.
5. TCC grants (Accessibility, Screen Recording) are tied to the code signature. An ad-hoc rebuild orphans them, while System Settings may still show them as granted. Sign with a stable self-signed identity. To clear a stale grant: `tccutil reset Accessibility <bundle id>` (same for `ScreenCapture`).
6. Since 2026-09-01, Homebrew disables casks that fail Gatekeeper. Without notarization, the official cask is out.
7. On first launch, an unnotarized app is blocked. The user opens it from System Settings → Privacy & Security → Open Anyway, or runs `xattr -dr com.apple.quarantine /Applications/Hideout.app`.
8. macOS 26 already has a Liquid Glass look setting (Clear or Tinted), locked while Reduce Transparency is on. macOS 27 adds a translucency slider. Native glass APIs follow both; a hand-made blur would not.
9. Glass can't sample other glass. Group glass elements in a `GlassEffectContainer`, and use `glassEffectID` for morphing between states.
10. On macOS 26 the system screen picker, the recording indicator (`AudioVideoModule`), the Focus indicator (`FocusModes`) and every app's status item are windows owned by Control Centre, visible in the window list. M0-RESULTS.md has the names.
11. Zoom's windows are owned by `Zoom` (the process is `zoom.us`). `Annotation - Zoom` on screen means Zoom is sharing. Chrome's sharing bar lingers off screen for about 45 s after a share stops. Sharing one Chrome tab creates no window; only Accessibility shows it.
12. `NSRunningApplication.hide()`/`unhide()` return `false` even when they work; check `isHidden` afterwards. Accessibility sees only windows on the current Space and can't minimize full screen windows.
13. `NSWorkspace.desktopImageURL(for:)` can return the wrong image; capture the Dock's `Wallpaper-*` window instead.
14. Panels of an accessory app never become key, so their controls draw as inactive unless `controlActiveState` is forced to `.key`.

## Building

- `scripts/signing.sh` creates the "Ghost Local Signing" identity in `~/Library/Keychains/ghost-signing.keychain-db` (once per Mac; already done on Dawid's). Never delete or recreate it: a new certificate drops every grant.
- `scripts/build.sh [--debug] [--install] [--adhoc]` runs XcodeGen, builds into `build/`, adds the Focus shortcut files (generated by `scripts/make-focus-shortcuts.py`, not committed) and signs. `--install` replaces `/Applications/Hideout.app` and opens it.
- `scripts/check.sh` is the local CI.
- Bundle identifier: `io.github.mf-deev.ghost`. Designated requirement: `identifier "io.github.mf-deev.ghost" and certificate leaf = H"7ac035f3b3aad9d49b1565176ebc6494d376dd37"`.
- Hideout's windows use `sharingType = .none`, so screenshots of them come out empty. For screenshots, run a Debug build with `-HideoutAllowCapture YES`: `open -n build/DerivedData/Build/Products/Debug/Hideout.app --args -HideoutAllowCapture YES`.
- Hideout has no Dock icon, so its windows can open behind other apps; `AppWindows.show` orders them up. Synthetic AppleScript clicks don't activate Hideout, real clicks do (`spike/bin/click`).
- Debug builds also take `-HideoutNotchOpen YES`, which keeps the notch open for screenshots without moving the mouse. Window screenshots without the mouse: `screencapture -l <window id>`; Settings panes switch with `spike/bin/ax press <pid> "Hideout Settings" <pane>`.
- `scripts/e2e-share.sh launch|start|stop|quit` drives a real Chrome screen share (separate profile, no sign-in, `spike/share-test.html`), which is enough to test detection and Quiet end to end without a call.
- Hideout logs to the unified log under the subsystem `io.github.mf-deev.ghost`: `/usr/bin/log stream --level info --predicate 'subsystem == "io.github.mf-deev.ghost"'` (zsh has its own `log` builtin, so use the full path).
- The restore journal lives in `~/Library/Application Support/Hideout/journal.json` and is deleted when there's nothing to undo.
- The notch panel is a non-activating `NSPanel` at level `statusBar + 1`. `isFloatingPanel` resets the level, so it must be set first; below the status bar level macOS pushes the window out from under the menu bar. SwiftUI's switch knob doesn't draw in this clear panel, so the notch uses a power button.
- `scripts/demos/record.sh [scene...]` re-records the README GIFs. It takes over the Mac for a few minutes and restores everything afterwards; ask Dawid first. A privacy guard skips a take if anything but the demo apps is on screen. Always look at every take's frames before committing: the first takes leaked an IDE window and desktop widgets. The top film is `scripts/demos/film` (Remotion); its cut uses the times of the takes, so check them after re-recording.
- Screen Recording applies only after Hideout restarts. Onboarding shows "Restart Hideout" when System Settings says yes but window titles are still empty.

## Code conventions

- Swift 6 language mode with strict concurrency. UI and app state on `@MainActor`; scanners run off the main actor.
- Formatting with `swift-format` and a `.swift-format` file in the repo root.
- Tests use Swift Testing (`import Testing`). Detection tests run against recorded window-list fixtures in `HideoutTests/Fixtures/windowlists/`.
- Fixtures and screenshots come from Dawid's real desktop. Before committing, run them through the scrub script (planned in M0: it replaces every window title that isn't a share indicator, and names inside indicator titles, with placeholders, and drops unrelated processes) and look at every screenshot for private content.
- Logging goes through `os.Logger`, with `privacy: .private` on anything user-specific.
- Every user-facing string lives in the String Catalog.

## Design process

- Use the brand pieces in `Hideout/Brand/` (buttons, switch, sections, keys, the ghost) before anything new, and keep native behavior: keyboard focus, VoiceOver labels, Reduce Motion.
- For product UI, the `ui-ux-pro-max` skill leads (if available). taste-skill's anti-default rules still apply: no purple gradients, no emoji as icons, no generic three-card layouts.
- Motion has a reason (state change, feedback) and respects Reduce Motion.
- Look at the result running before calling it done (see Definition of done).

## Local reference code (read, never copy)

`~/Desktop/Projekty/vorsaint plugin` is Dawid's fork of Vorssaint, a notch and menu bar utility. It is licensed GPL-3.0-or-later and Hideout will be MIT, so read it for ideas only and write Hideout's code from scratch.

- Stable self-signed signing: `build.sh` (the `developer_id_identity` and `legacy_identity_installed` functions and the block after them) and `Tools/setup-signing.sh`.
- Notch: `Sources/Vorssaint/UI/Notch/` and `Sources/Vorssaint/Services/Notch/`.
- Liquid Glass in practice: `Sources/Vorssaint/UI/Theme.swift`, `Sources/Vorssaint/UI/SharedUI.swift`, `Sources/Vorssaint/UI/Notch/NotchComponents.swift`.
- DMG: `Tools/make-dmg.sh`.

Remove this section before the repo goes public. It stays in git history, which only reveals folder names on Dawid's Mac; if that matters, publish from a squashed history.

## Waiting for Dawid

These need Dawid at the Mac, another person in a call, or hardware the agent doesn't have:

1. Teams: share signatures and whether a viewer sees Hideout's `.none` windows. Until then Hideout's windows show no app names while sharing.
2. Meet signed in with a private Google account, Discord, Slack huddle, FaceTime and Safari signatures (`scripts/e2e-share.sh` covers Chrome only). Safari's prompt and the system picker refuse synthetic clicks.
3. Reduce Transparency screenshots of the menu, the notch, Settings and Setup. `defaults write com.apple.universalaccess` is refused for scripts.
4. Spaces: a private window on another Space, and the desktop cover while switching Spaces.
5. iPhone with Share Across Devices: does it follow Do Not Disturb?
6. macOS 27: test in a UTM virtual machine or after upgrading.
7. Install on a clean user account (creating one needs an admin password). The DMG install with quarantine was checked on Dawid's account: Gatekeeper rejects it as expected, `xattr -dr` lets it run, and the grants survive.
8. The notch pill on a Mac without a notch, and external displays.
9. Open at login (`SMAppService`): the toggle exists but wasn't run end to end.
10. When the repo goes public (see Open questions).
11. The website's Download buttons point at the latest GitHub release, which visitors can open only once the repo is public.

## Open questions

- Backing up the signing key: Dawid decided on 2026-12-10 to skip it for now. If the key is lost, every user has to grant the permissions again after the next update.
- Testing on macOS 27: a free UTM virtual machine, or Dawid upgrades. Needed in M6, before the release.
- When the repo goes public. At that point, translate `docs/PLAN.md` to English and drop the local-paths section above.
