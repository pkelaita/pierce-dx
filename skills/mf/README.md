# MacroFactor on a Mac

The local CLI and MCP server share the Mac app's session. Sign into [MacroFactor Nutrition](https://apps.apple.com/us/app/id1553503471) once and again if it expires. No password, token, iPhone or hosted service is needed by the bridge. The active account in the app receives each entry.

## Agent setup on a new Mac

Run DX bootstrap first. It links the skill, installs the CLI and registers MCP for installed Codex and Claude Code clients if the app is already present. The app can also be installed afterward.

For `$mf setup`, tell the user Shortcuts may open and run the following on the Mac. Allow a few minutes for first-run prompts.

```sh
~/pierce-dx/scripts/setup-macrofactor.py
```

The user handles App Store installation and sign-in. If either is pending, resume with the same command afterward. The helper registers missing MCP entries, reuses synced shortcuts, then signs and opens only missing ones for approval, one at a time. It checks the daily summary without printing nutrition data or writing a test meal. Start a fresh agent session to pick up new MCP entries. No need to rerun all of DX.

## Troubleshooting

`~/.local/bin/macrofactor doctor` checks names only. If a read fails, verify these settings in Shortcuts. Existing shortcuts are left untouched on reruns.

- **DX MacroFactor Today** runs MacroFactor → Macros Remaining with Show When Run off.
- **DX MacroFactor Log** runs MacroFactor → Log by JSON with Shortcut Input (Files and Text) as the JSON, confirmation off and the date left at its default.

Leave each action last so its JSON result reaches the CLI. Run `~/.local/bin/macrofactor today` while at the Mac to handle any first-run prompts. If it stalls, check for dialogs, open the signed-in app and verify Show When Run is off. A successful read returns consumed and remaining totals.

## Logging and recovery

`macrofactor preview '{"name":"Crackers","calories":500}'` prints the [MacroFactor payload](https://github.com/MacroFactor/apple-shortcuts) offline after dependency installation. Use `log` instead of `preview` for a real entry. Both accept JSON on stdin. A write returns the app's daily summary, which doesn't independently verify cloud sync.

Only retry an uncertain write after checking the food log. Matching names and calories are blocked for ten minutes across clients. For a verified repeat use `log --repeat` or MCP `repeat=true`. The guard stores hashes and timestamps under `~/Library/Application Support/pierce-dx/macrofactor` and prunes expired rows on subsequent writes.

Run `uv run scripts/test-macrofactor.py` from the repository for isolated tests without account access.
