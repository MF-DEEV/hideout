# Contributing

Found a bug or missing something? Open an issue first, unless the fix is small. For a vulnerability, see [SECURITY.md](SECURITY.md) instead.

## Set up

You need macOS 26, Xcode 26 or newer and XcodeGen (`brew install xcodegen`). The Xcode project is generated from `project.yml` and isn't in git.

```sh
scripts/signing.sh
scripts/build.sh --debug --install
```

`signing.sh` makes a self-signed certificate in a keychain of its own, once per Mac. macOS ties Screen Recording and Accessibility to the signature, so with a stable one the permissions survive a rebuild. `build.sh --adhoc` skips the certificate, and then you grant them again after every build.

The app was called Ghost at first. The bundle ID (`io.github.mf-deev.ghost`) and the certificate keep that name, because changing them would drop everyone's permissions.

## What's where

| Folder                                     | What it holds                                                                  |
| ------------------------------------------ | ------------------------------------------------------------------------------ |
| `Hideout/Detection/`                       | the window list poll, the signatures of each app, and the sharing session      |
| `Hideout/Quiet/`                           | Do Not Disturb, switched through two Shortcuts                                 |
| `Hideout/Curtain/`                         | hiding apps, minimizing windows, covering the desktop, and putting it all back |
| `Hideout/Watch/`                           | the warning when something private comes to the front                          |
| `Hideout/Surfaces/`                        | the menu bar and the notch                                                     |
| `Hideout/Settings/`, `Hideout/Onboarding/` | the Settings and Setup windows                                                 |
| `Hideout/Brand/`                           | the ghost, colors, fonts and buttons                                           |
| `HideoutTests/`                            | tests, with recorded window lists in `Fixtures/`                               |
| `scripts/tools/`                           | small helpers for end-to-end tests and fixtures                                |
| `site/`                                    | the landing page ([README](site/README.md))                                    |

## Teach it a new app

Each app Hideout notices is an entry in `Hideout/Resources/signatures.json`: a window or a process that exists only while the app shares. To find one, record the window list while you start and stop a share:

```sh
mkdir -p scripts/tools/bin
swiftc -O scripts/tools/windowdump.swift -o scripts/tools/bin/windowdump
scripts/tools/bin/windowdump raw.jsonl 60 --diff
```

`--diff` prints the windows and processes that come and go. To turn a recording into a test fixture, run it through `scripts/scrub raw.jsonl HideoutTests/Fixtures/windowlists/<name>.jsonl`, which replaces private window titles and unrelated app names. Read the result before you commit it.

## Test a change

`scripts/check.sh` runs the format lint, the build and the tests. CI runs the same script.

Then try it in the running app. `scripts/e2e-share.sh launch`, `start`, `stop` and `quit` drive a real Chrome screen share in a profile of its own, without a call.

Hideout's windows are hidden from screenshots. A Debug build started with `-HideoutAllowCapture YES` shows them, and `-HideoutNotchOpen YES` keeps the notch open:

```sh
open -n build/DerivedData/Build/Products/Debug/Hideout.app --args -HideoutAllowCapture YES
```

To watch the log:

```sh
/usr/bin/log stream --level info --predicate 'subsystem == "io.github.mf-deev.ghost"'
```

## Things macOS does that shape the code

- No public API says that another app is capturing the screen. Hideout looks at the window list and the running processes, and has a manual mode for everything else.
- Without Screen Recording, the window list has no titles for other apps' windows.
- Focus has no public API either, so Hideout runs two Shortcuts.
- Chrome's sharing bar stays in the window list, off screen, for about 45 seconds after a share stops. Sharing a single tab creates no window at all; only Accessibility shows it.
- `NSRunningApplication.hide()` returns `false` even when it works. Check `isHidden` afterwards.
- Accessibility sees only the windows on the current Space.

## Privacy and safety rules

- Window titles never reach a log or a file. Anything about the user goes to `os.Logger` as `privacy: .private`.
- Hideout never hides the app that is sharing.
- Whatever Hideout changes goes into the restore journal first, so it can be undone after a crash.
- No telemetry and no network requests.

## Send a change

1. Branch from `main`: `feat/...`, `fix/...` or `docs/...`.
2. Add a test that fails without your change, where a test is possible.
3. Run `scripts/check.sh`, and the checks in `site/README.md` if you touched the site.
4. Open a pull request against `main`, with a [Conventional Commit](https://www.conventionalcommits.org) title such as `fix: keep the notch open while the pointer is on it`.

Contributions are licensed under [MIT](LICENSE), like the rest of the project.
