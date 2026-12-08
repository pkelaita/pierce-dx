---
name: sync-mcps
description: Sync MCP server configurations and 0600 Bearer header / OAuth credentials across Antigravity (agy / T3 Code), Claude Code, Codex, and Cursor on both the primary Mac and the remote Linux dev host reached over Rex. Use when asked to sync MCPs, add an MCP server across agents, set a Bearer API key for an MCP server, check MCP wiring, or push OAuth tokens to the remote host.
---

# Sync MCPs (primary Mac + remote host)

Keeps every agent harness (`agy` + T3 Code, `claude`, `codex`, `cursor`) on both machines wired to the same MCP catalog without ever committing org URLs or secrets to git.

## Files (all machine-local, `0600`, never in git)

- `~/.config/sync-mcps/servers.json`: catalog of MCP servers plus optional `rexHost`, `localLabel`, `remoteLabel` (falls back to `~/.config/auth-agy/env` if omitted).
- `~/.config/sync-mcps/headers/<name>.headers`: `Authorization: Bearer <key>` file read at runtime by `~/.local/bin/mcp-authed` via `mcp-remote --header-file`.
- `~/.mcp-auth/`: OAuth token cache maintained by `mcp-remote`.

## Commands

```bash
sync-mcps --check                       # audit local (+ remote on Mac) harnesses & keys
sync-mcps                               # apply locally (+ mirror scripts, catalog & keys to remote on Mac)
sync-mcps --local-only                  # apply on this machine only
sync-mcps --set-bearer <server-name>    # prompt for key, verify HTTP 200, save 0600, apply & sync
sync-mcps --sync-auth                   # [Mac] push ~/.mcp-auth OAuth cache to remote over Rex
sync-mcps --pull-from-remote            # [Mac] bootstrap servers.json from remote host over Rex
```

## Notes

- Adding a new MCP server: edit `~/.config/sync-mcps/servers.json` on the primary Mac, then run `sync-mcps`.
- Adding a Bearer-authenticated server: give it a `"headerFile": "~/.config/sync-mcps/headers/<name>.headers"` entry in `servers.json`, then run `sync-mcps --set-bearer <name>`.
- After updating MCP configs, restart running `agy` / `claude` / `codex` sessions (or `auth-agy --restart-acp` for T3 Code) so the new MCP servers are loaded.
- Never print contents of `*.headers` or `~/.mcp-auth/*`.
