# Rex agent guide

A session represents one workstream. Keep related shells, servers and agents in tabs or panes there. Start your preferred agent from the shell as usual.

| Shortcut | Action |
| --- | --- |
| ⌘ I | Agent Inbox across sessions |
| ⇧ ⌘ N | New Session in Worktree |
| ⌃ ⌘ N | New Window |
| ⌘ G | Toggle this guide on the right |
| ⌘ E | Rename session |
| ⌥ ⌘ ↑ / ↓ | Previous / next tab |
| ⌘ + / − | Adjust font size across tabs |
| ⇧ ⌘ P | Command palette |

## Agent Inbox

Press **⌘ I** to see activity across sessions on this host. Blocked and error states come first. Select a row and press Return to jump to its pane. Esc cancels.

The inbox reads Rex activity when opened. It recognizes agents by program name in [inbox.lua](../../../.config/rex/inbox.lua). Other tools can still appear in Rex’s native Activity view. **Unreported** means a recognized agent has no status signal. For a machine-readable snapshot, run `rex do agent_inbox list=true --json` in a Rex terminal.

## New workstream

For a separate checkout, focus a terminal in a Git repository, press **⇧ ⌘ N**, then type a name or press **Return** for an automatic one. **Esc** cancels. With an automatic name like `tidal-creek`, the session and checkout share that name and the branch is `rex/tidal-creek`. Rex opens a shell on a new `rex/` branch from the current commit. Uncommitted edits stay in the original checkout.

Closing the session keeps the checkout under `~/.local/share/rex-worktrees/`. Run `git worktree list` to find it. After saving your work, remove a clean checkout from another worktree with `git worktree remove "<path>"`.

For a new workstream without a separate checkout, use **New Session** in the command palette.
