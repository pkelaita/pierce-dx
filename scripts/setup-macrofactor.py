#!/usr/bin/env python3
"""Finish MacroFactor setup after DX bootstrap, with user-approved imports."""

import plistlib
import subprocess
import sys
import tempfile
import time
import uuid
from pathlib import Path


def workflow(intent: str, **parameters) -> dict:
    descriptor = {
        "TeamIdentifier": "QWPVJ94SN8",
        "BundleIdentifier": "com.sbs.diet",
        "Name": "MacroFactor",
        "AppIntentIdentifier": intent,
    }
    return {
        "WFWorkflowMinimumClientVersion": 900,
        "WFWorkflowInputContentItemClasses": [
            "WFGenericFileContentItem",
            "WFStringContentItem",
        ],
        "WFWorkflowHasShortcutInputVariables": "json" in parameters,
        "WFWorkflowTypes": [],
        "WFWorkflowActions": [
            {
                "WFWorkflowActionIdentifier": f"com.sbs.diet.{intent}",
                "WFWorkflowActionParameters": {
                    "UUID": str(uuid.uuid4()).upper(),
                    "AppIntentDescriptor": descriptor,
                    **parameters,
                },
            }
        ],
    }


def ensure_shortcut(name: str, data: dict) -> None:
    def count():
        names = subprocess.check_output(["shortcuts", "list"], text=True, timeout=15)
        matches = names.splitlines().count(name)
        if matches > 1:
            sys.exit(
                f"Multiple shortcuts named {name}. Resolve the duplicates and rerun setup."
            )
        return matches

    if count():
        print(f"Found {name}")
        return
    with tempfile.TemporaryDirectory() as folder:
        source = Path(folder) / "unsigned.shortcut"
        target = Path(folder) / f"{name}.shortcut"
        source.write_bytes(plistlib.dumps(data, fmt=plistlib.FMT_BINARY))
        subprocess.run(["shortcuts", "sign", "-i", source, "-o", target], check=True)
        if count():  # iCloud may have finished syncing during signing.
            return
        print(f"Review {name} and click Add Shortcut in Shortcuts.", flush=True)
        subprocess.run(["open", target], check=True)
        for _ in range(90):
            time.sleep(1)
            if count():
                return
        sys.exit(f"Still waiting for {name}. Finish the import and rerun setup.")


def main() -> None:
    if sys.platform != "darwin":
        sys.exit("Run MacroFactor setup on the Mac that runs your agents.")
    home = Path.home()
    if not any(
        (root / "MacroFactor.app").is_dir()
        for root in (Path("/Applications"), home / "Applications")
    ):
        sys.exit(
            "Install https://apps.apple.com/us/app/id1553503471 on this Mac, sign in and rerun setup."
        )
    tool = home / ".local/bin/macrofactor"
    if not tool.is_file():
        sys.exit(
            "Run ~/pierce-dx/setup.sh first to install the MacroFactor CLI and skill."
        )
    subprocess.run(
        [Path(__file__).resolve().with_name("register-macrofactor.sh")], check=True
    )
    ensure_shortcut(
        "DX MacroFactor Today",
        workflow("SummaryRemainingTodayAppIntent", ShowWhenRun=False),
    )
    shortcut_input = {
        "WFSerializationType": "WFTextTokenString",
        "Value": {
            "string": "\ufffc",
            "attachmentsByRange": {"{0, 1}": {"Type": "ExtensionInput"}},
        },
    }
    ensure_shortcut(
        "DX MacroFactor Log",
        workflow("QuickAddFoodJSONIntent", json=shortcut_input, confirmParsing=False),
    )

    print(
        "Checking read access. Respond to any first-run prompts on this Mac.",
        flush=True,
    )
    subprocess.run([tool, "today"], stdout=subprocess.DEVNULL, check=True)
    print(
        "Daily summary verified. No food logged. Start a new agent session to load MCP changes."
    )


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.SubprocessError) as exc:
        sys.exit(f"MacroFactor setup incomplete: {exc}. See skills/mf/README.md.")
