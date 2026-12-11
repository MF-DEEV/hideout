#!/usr/bin/env -S python3 -I
"""Write Hideout's two Focus shortcuts and sign them for import.

Usage: scripts/make-focus-shortcuts.py <out-dir>
Writes "Hideout Focus On.shortcut" and "Hideout Focus Off.shortcut" to <out-dir>.
Each holds one "Set Focus" action for Do Not Disturb. `shortcuts sign --mode anyone`
makes them importable with one click. The signed files are build output, not committed.
"""

import pathlib
import plistlib
import subprocess
import sys
import tempfile
import time

DND = {"Identifier": "com.apple.donotdisturb.mode.default", "DisplayString": "Do Not Disturb"}


def workflow(turn_on: bool) -> dict:
    params = {"Enabled": 1 if turn_on else 0, "FocusModes": DND}
    if turn_on:
        params["AssertionType"] = "Turned Off"
    return {
        "WFWorkflowClientVersion": "2700",
        "WFWorkflowMinimumClientVersion": 900,
        "WFWorkflowIcon": {"WFWorkflowIconStartColor": 463140863, "WFWorkflowIconGlyphNumber": 59511},
        "WFWorkflowTypes": [],
        "WFWorkflowInputContentItemClasses": [],
        "WFWorkflowImportQuestions": [],
        "WFWorkflowActions": [
            {"WFWorkflowActionIdentifier": "is.workflow.actions.dnd.set", "WFWorkflowActionParameters": params}
        ],
    }


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = pathlib.Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, turn_on in (("Hideout Focus On", True), ("Hideout Focus Off", False)):
            unsigned = pathlib.Path(tmp) / f"{name}.shortcut"
            with open(unsigned, "wb") as f:
                plistlib.dump(workflow(turn_on), f, fmt=plistlib.FMT_BINARY)
            signed = out / f"{name}.shortcut"
            sign(unsigned, signed)
            print(signed)


def sign(unsigned: pathlib.Path, signed: pathlib.Path, attempts: int = 4) -> None:
    """`shortcuts sign` goes through Apple's servers and now and then fails for no reason
    (three times on 2026-12-11), so it gets a few tries before the build gives up."""
    for attempt in range(1, attempts + 1):
        result = subprocess.run(
            ["shortcuts", "sign", "--mode", "anyone", "-i", str(unsigned), "-o", str(signed)],
            capture_output=True,
            text=True,
        )
        if result.returncode == 0:
            return
        if attempt < attempts:
            time.sleep(2 * attempt)
    sys.exit(f"shortcuts sign failed {attempts} times for {unsigned.name}: {result.stderr.strip()}")


if __name__ == "__main__":
    main()
