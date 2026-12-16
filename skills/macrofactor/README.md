# MacroFactor on a Mac

The local CLI and MCP server share the Mac app's session. Sign into [MacroFactor Nutrition](https://apps.apple.com/us/app/id1553503471) once and again if it expires. No password, token, iPhone or hosted service is needed by the bridge. The active account in the app receives each entry.

DX setup links the skill and installs the CLI. When the app is present it also registers the local server for Codex and Claude Code. If installed later, run `~/pierce-dx/scripts/register-macrofactor.sh` and start a fresh agent session.

## One-time Shortcut setup

Check `~/.local/bin/macrofactor doctor` first. If the shortcuts haven't synced from another Mac, build locally signed files in a temporary directory.

```sh
cd "$(mktemp -d)"
python3 ~/.agents/skills/macrofactor/shortcuts.py
open 'DX MacroFactor Today.shortcut'
open 'DX MacroFactor Log.shortcut'
```

Review and add each missing shortcut. Check these settings in Shortcuts, or create the actions by hand if the app's identifiers change.

- **DX MacroFactor Today** runs MacroFactor → Macros Remaining with Show When Run off.
- **DX MacroFactor Log** runs MacroFactor → Log by JSON with Shortcut Input (Files and Text) as the JSON, confirmation off and the date left at its default.

Leave each action last so its JSON result reaches the CLI. Run `~/.local/bin/macrofactor today` while at the Mac to handle any first-run prompts. If it stalls, check for dialogs, open the signed-in app and verify Show When Run is off. A successful read returns consumed and remaining totals.

## Logging and recovery

`macrofactor preview '{"name":"Crackers","calories":500}'` prints the [MacroFactor payload](https://github.com/MacroFactor/apple-shortcuts) offline after dependency installation. Use `log` instead of `preview` for a real entry. Both accept JSON on stdin. A write returns the app's daily summary, which doesn't independently verify cloud sync.

Only retry an uncertain write after checking the food log. Matching names and calories are blocked for ten minutes across clients. For a verified repeat use `log --repeat` or MCP `repeat=true`. The guard stores hashes and timestamps under `~/Library/Application Support/pierce-dx/macrofactor` and prunes expired rows on subsequent writes.

Run `uv run scripts/test-macrofactor.py` from the repository for isolated tests without account access.
