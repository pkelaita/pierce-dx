"""Build importable Mac shortcuts locally. No credentials or food data in either file."""

import plistlib
import subprocess
import tempfile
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


def build(name: str, data: dict) -> None:
    target = Path.cwd() / f"DX MacroFactor {name}.shortcut"
    with tempfile.TemporaryDirectory() as folder:
        source = Path(folder) / target.name
        source.write_bytes(plistlib.dumps(data, fmt=plistlib.FMT_BINARY))
        subprocess.run(["shortcuts", "sign", "-i", source, "-o", target], check=True)
    print(target)


if __name__ == "__main__":
    build("Today", workflow("SummaryRemainingTodayAppIntent", ShowWhenRun=False))
    shortcut_input = {
        "WFSerializationType": "WFTextTokenString",
        "Value": {
            "string": "\ufffc",
            "attachmentsByRange": {"{0, 1}": {"Type": "ExtensionInput"}},
        },
    }
    build(
        "Log",
        workflow("QuickAddFoodJSONIntent", json=shortcut_input, confirmParsing=False),
    )
