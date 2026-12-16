# /// script
# requires-python = ">=3.12"
# dependencies = ["mcp==1.30.0"]
# ///
"""Exercise the stdio tools with an isolated fake Shortcuts executable."""

import asyncio
import json
import sys
import tempfile
from pathlib import Path

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

TOOL = Path(__file__).resolve().parents[1] / "home/.local/bin/macrofactor"
FAKE = """#!/usr/bin/env python3
import json, os, stat, sys
from pathlib import Path
# A real shortcuts run waits indefinitely for EOF on the MCP transport.
assert not stat.S_ISFIFO(os.fstat(0).st_mode)
if sys.argv[1] == 'list':
    print('DX MacroFactor Log\\nDX MacroFactor Today')
    sys.exit()
if sys.argv[2] == 'DX MacroFactor Log':
    food = json.loads(Path(sys.argv[sys.argv.index('-i')+1]).read_text())
    with open('calls','a') as f:
        print(json.dumps(food), file=f)
    if food['name'] == 'Lost reply':
        print("OSStatus error -1712. Private details", file=sys.stderr)
        sys.exit(1)
else:
    assert sys.argv[2] == 'DX MacroFactor Today'
    if Path('unresponsive').exists():
        print("OSStatus error -1712. Private details", file=sys.stderr)
        sys.exit(1)
Path(sys.argv[sys.argv.index('-o')+1]).write_text('{"consumed":{"energy":500},"remaining":{}}')
"""


async def test(folder: Path):
    fake = folder / "shortcuts"
    fake.write_text(FAKE)
    fake.chmod(0o700)
    # Inject only into this process. Never invoke real Shortcuts, even on a Mac.
    loader = """
import runpy, sys
from pathlib import Path
module = runpy.run_path(sys.argv[1])
module['main'].__globals__.update(STATE=Path.cwd(), SHORTCUTS=str(Path.cwd()/'shortcuts'))
module['server'].run()
"""
    params = StdioServerParameters(
        command=sys.executable, args=["-c", loader, str(TOOL)], cwd=folder
    )
    async with stdio_client(params) as streams, ClientSession(*streams) as session:
        await session.initialize()
        assert {tool.name for tool in (await session.list_tools()).tools} == {
            "get_today",
            "log_food",
        }
        today = await session.call_tool("get_today", {})
        assert json.loads(today.content[0].text)["consumed"]["energy"] == 500

        async def log(**meal):
            return await session.call_tool("log_food", {"meal": meal})

        assert (await log(name="Invalid", calories=-1)).isError
        offline = folder / "unresponsive"
        offline.touch()
        blocked = await log(name="Crackers", calories=500)
        assert blocked.isError
        reason = blocked.content[0].text
        assert "No write attempted" in reason and "-1712" in reason
        assert "Private details" not in reason and not (folder / "calls").exists()
        offline.unlink()
        assert not (await log(name="Crackers", calories=500)).isError
        assert (await log(name="crackers", calories=500)).isError
        assert not (
            await log(
                name="Bowl", calories=420, grams=300, protein=24, fat=12, carbs=54
            )
        ).isError
        failed = await log(name="Lost reply", calories=80)
        assert failed.isError and "Write uncertain" in failed.content[0].text
        assert (
            "-1712" in failed.content[0].text
            and "Private details" not in failed.content[0].text
        )
        retry = await log(name="Lost reply", calories=80)
        assert retry.isError and "Recent matching attempt" in retry.content[0].text
        crackers, bowl, lost = map(
            json.loads, (folder / "calls").read_text().splitlines()
        )
        assert crackers["nutrients"] == {"energy": 500} and crackers["serving"] == "one"
        assert bowl["serving"] == {"amount": 300, "unit": "grams"}
        assert bowl["nutrients"] == {
            "energy": 420,
            "protein": 24,
            "fat": 12,
            "carbs": 54,
        }
        assert lost["name"] == "Lost reply"


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as temp:
        asyncio.run(test(Path(temp)))
    print("MacroFactor MCP tests passed")
