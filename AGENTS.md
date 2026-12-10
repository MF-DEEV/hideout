# AGENTS.md

Ghost (working name) is a native macOS menu bar app that gets a Mac ready for screen sharing. It turns on Focus when sharing starts, hides apps the user marked as private, and warns when something confidential comes on screen. When sharing ends, it puts everything back.

## Status

- 2026-12-10: planning finished, no app code yet.
- Next step: the M0 spike in [docs/M0-SPIKE.md](docs/M0-SPIKE.md).

Read these before starting:

1. [docs/PLAN.md](docs/PLAN.md): the full plan (in Polish): modules, surfaces, design, distribution, tests, milestones M0 to M6.
2. [docs/DECISIONS.md](docs/DECISIONS.md): what is decided and why.
3. [docs/RESEARCH.md](docs/RESEARCH.md): what the web research found, with sources.
4. [docs/M0-SPIKE.md](docs/M0-SPIKE.md): the experiments to run first.

## Working with Dawid

The owner is Dawid Buszta (GitHub `MF-DEEV`).

- Talk to Dawid in Polish. Keep chat replies short: 2 to 5 lines with the point and the next action. Give details only when asked, in plain language.
- In anything written for Dawid (docs, commit messages, PR text), never use the em dash. Use a plain hyphen, a comma or a period.
- Command blocks meant for pasting carry no inline `# comments`.
- Don't publish anything as a Claude Artifact. Mockups and reports go in local files (HTML opened in the browser) or in the reply.
- Don't use the Claude in Chrome extension.
- Run longer prose for people (README, landing copy, long PR descriptions) and all UI strings through a humanizer pass (the `humanizer:humanizer` skill, if your harness has it).

## Git rules

- Never commit to or push to `main`. Work on `feat/`, `fix/`, `docs/` or `spike/` branches. If `main` does not exist yet, ask Dawid; don't create it.
- Don't open a pull request unless Dawid asks. When asked, open it as a draft.
- No AI attribution anywhere: no `Co-Authored-By` lines, no "Generated with" taglines, no `--author` overrides. Commits use Dawid's git identity (`Dawid Buszta <344369893+MF-DEEV@users.noreply.github.com>`, already the global git config).
- Commit messages follow Conventional Commits: `feat:`, `fix:`, `docs:`, `chore:`, `test:`, `refactor:`.

## Definition of done

- `scripts/check.sh` passes (planned in M1: `swift-format lint`, build, tests). Until it exists, build with `xcodebuild` and run the tests by hand.
- The change has been run end to end in the real app: build, install, trigger the real flow (start a real share, watch Ghost react) and confirm the result. Type checks and unit tests alone don't count.
- For UI changes: screenshots of every surface you touched in light and dark mode, plus one with Reduce Transparency on.
- Prove a suspected bug with a repro before fixing it, and re-run the repro after the fix.

## Environment

- Apple Silicon Mac, macOS 26.6.2 (Tahoe), Xcode 27.2, Swift 6.4.2.
- Repo: `~/Desktop/Projekty/ghost`, GitHub `MF-DEEV/ghost` (private for now; it will go public as open source under MIT).
- `gh` is logged in as `MF-DEEV`.

## Decided, in short

Reasons are in [docs/DECISIONS.md](docs/DECISIONS.md).

- Swift 6 + SwiftUI, with AppKit where SwiftUI can't reach. An Xcode project with folder-synchronized groups, built from scripts with `xcodebuild`.
- macOS 26 is the minimum. Test on 26 and 27.
- UI in English only, strings in a String Catalog.
- Native look only: Liquid Glass APIs, SF Symbols, system font and colors. No custom palette, no custom blur.
- Surfaces: menu bar (default), notch, floating pill (later), or none. The user can pick several at once.
- Everything free: no Apple Developer account, no notarization. A stable self-signed signing identity, a DMG in GitHub Releases, Sparkle once the repo is public, no official Homebrew cask.
- Ghost turns on Focus by itself when sharing starts. Hiding windows takes one click. Calls and screen recordings have separate toggles. OCR waits for v2, and there is one rule set (no profiles) to start.
- Zero telemetry. Window titles and OCR text never reach disk or logs.

## Platform facts that shape the design

Read these before designing anything. Sources are in [docs/RESEARCH.md](docs/RESEARCH.md).

1. No public macOS API reports that another app is capturing the screen. Detection has to combine the window list, running processes and a manual mode.
2. Since macOS 15.4, `NSWindow.sharingType = .none` no longer hides a window from ScreenCaptureKit, and Zoom captures through ScreenCaptureKit. Assume viewers see every Ghost window. While sharing, Ghost UI must never show app names, window titles or matched text. M0 verifies this on Dawid's Mac.
3. `kCGWindowName` from `CGWindowListCopyWindowInfo` is empty without the Screen Recording permission. Owner names, PIDs, layers and bounds are available without it.
4. Focus (Do Not Disturb) has no public API. Toggle it with a Shortcuts shortcut that uses the "Set Focus" action, run through `shortcuts run "<name>"`.
5. TCC grants (Accessibility, Screen Recording) are tied to the code signature. An ad-hoc rebuild orphans them, while System Settings still shows them as granted. Sign with a stable self-signed identity. To clear a stale grant: `tccutil reset Accessibility <bundle id>` (same for `ScreenCapture`).
6. Since 2026-09-01, Homebrew disables casks that fail Gatekeeper. Without notarization, the official cask is out.
7. On first launch, an unnotarized app is blocked. The user opens it from System Settings → Privacy & Security → Open Anyway, or runs `xattr -dr com.apple.quarantine /Applications/Ghost.app`.
8. macOS 27 added a user setting for Liquid Glass translucency (clear or tinted). Native glass APIs follow it; a hand-made blur would not.
9. Glass can't sample other glass. Group glass elements in a `GlassEffectContainer`, and use `glassEffectID` for morphing between states.

## Code conventions (set up in M1)

- Swift 6 language mode with strict concurrency. UI and app state on `@MainActor`; scanners run off the main actor.
- Formatting with `swift-format` (ships with the toolchain) and a `.swift-format` file in the repo root.
- Tests use Swift Testing (`import Testing`). Detection tests run against recorded window-list fixtures in `GhostTests/Fixtures/windowlists/`.
- Before committing a fixture, scrub every window title except the share indicator, since fixtures come from Dawid's real desktop.
- Logging goes through `os.Logger`, with `privacy: .private` on anything user-specific.
- Every user-facing string lives in the String Catalog.

## Design process

- Native first: if SwiftUI or AppKit has a control for it, use that control.
- For product UI, the `ui-ux-pro-max` skill leads (if available). taste-skill's anti-default rules still apply: no purple gradients, no emoji as icons, no generic three-card layouts.
- Motion has a reason (state change, feedback) and respects Reduce Motion.
- Look at the result running before calling it done (see Definition of done).

## Local reference code (read, never copy)

`~/Desktop/Projekty/vorsaint plugin` is Dawid's fork of Vorssaint, a notch and menu bar utility. It is licensed GPL-3.0 and Ghost will be MIT, so read it for ideas only and write Ghost's code from scratch.

- Stable self-signed signing: `build.sh` (the `developer_id_identity` and `legacy_identity_installed` functions and the block after them) and `Tools/setup-signing.sh`.
- Notch: `Sources/Vorssaint/UI/Notch/` and `Sources/Vorssaint/Services/Notch/`.
- Liquid Glass in practice: `Sources/Vorssaint/UI/Theme.swift`, `UI/SharedUI.swift`, `UI/Notch/NotchComponents.swift`.
- DMG: `Tools/make-dmg.sh`.

Remove this section before the repo goes public, since it points at local paths.

## Open questions

- Bundle identifier (not chosen yet; ask before M1).
- Final name: "Ghost" collides with the Ghost blogging CMS, which hurts search and domains. Decide before the landing page.
- When the repo goes public. At that point, translate `docs/PLAN.md` to English and drop the local-paths section above.
