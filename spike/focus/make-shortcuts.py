"""M0 spike, experiment 3: write the two Focus shortcuts and sign them.

Usage: python3 -I spike/focus/make-shortcuts.py
Writes "Ghost Focus On/Off.unsigned.shortcut" and signs them to "Ghost Focus On/Off.shortcut"
with `shortcuts sign --mode anyone`. Opening a signed file imports it with one click.
The signed files are not committed.
"""

import pathlib
import plistlib
import subprocess

HERE = pathlib.Path(__file__).resolve().parent


def workflow(enabled: bool) -> dict:
    params = {
        "Enabled": 1 if enabled else 0,
        "FocusModes": {"Identifier": "com.apple.donotdisturb.mode.default", "DisplayString": "Do Not Disturb"},
    }
    if enabled:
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


for name, enabled in (("Ghost Focus On", True), ("Ghost Focus Off", False)):
    unsigned = HERE / f"{name}.unsigned.shortcut"
    with open(unsigned, "wb") as f:
        plistlib.dump(workflow(enabled), f, fmt=plistlib.FMT_BINARY)
    subprocess.run(["shortcuts", "sign", "--mode", "anyone", "-i", str(unsigned), "-o", str(HERE / f"{name}.shortcut")], check=True)
    print("signed", name)
