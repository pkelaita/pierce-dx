# Rex agent guide

**⌘ G** opens this guide on the right of the current tab. Press **⌘ G** again to close it.

Focus a terminal in your project. Press **⌘ ⇧ P**, type **agent**, then choose an action. **Esc** cancels.

| Action | What happens |
| --- | --- |
| New Agent… | Start a conversation in a new tab. |
| Split with Agent… | Open an agent on the right, sharing your files. |
| Delegate Agent Task… | Enter a task and keep working. A background tab takes its name from the task. Codex delegates use GPT‑6.3 Astra. |
| New Agent in Worktree… | Name an isolated Git checkout and open an agent there. |
| Resume Agent… | Choose an agent, then a worktree if prompted. Pick a saved chat in the agent’s own history. |
| Agent Inbox… | See this session’s reported activity, blocked first. Press Return to jump to a pane. |

The picker offers Codex and Claude Code. Pi appears when its CLI is on your PATH. Ordinary tabs use the agent’s own title when available. Worktree tabs use the name you enter. Keep secrets out of task titles and prompts passed through the launcher.

## Full access

The launcher gives Codex full access and trusts the selected directory and Git project for that launch. Claude Code starts in `bypassPermissions` mode and may still ask about first-time setup or folder trust. Manually typed shell commands keep their usual defaults.

Use the launcher only in projects you trust. Project settings can run code. Agents can access files outside a worktree and use the network. A worktree separates edits, not permissions.

## Choose where to work

- **Current directory** shares local edits. Use it to review a change in progress.
- **New worktree** starts from the current commit without uncommitted edits. Use it when two agents might edit the same files. Enter a short name like `login tests`.
- Closing a tab keeps the worktree. From the original repo, use **Resume Agent…** to return. Run `git worktree list` to see paths and branches. After saving and integrating your work, remove a clean checkout with `git worktree remove "<path>"`. The branch stays.

## Move around

| Keys | Action |
| --- | --- |
| ⌘ ⇧ P | Command palette |
| ⌘ E | Rename current session |
| ⌘ . | Activity / all tabs |
| ⌥ ⌘ ↑ / ↓ | Previous / next tab |

**Show Activity by Priority** restores sidebar grouping. Blocked and error states notify you with sound and a Dock badge. Working is silent. Done adds a silent badge. **Unreported** means Rex has no current signal. Check the pane directly.

Adjust alerts in **Rex → Settings → Notifications → Program Activity**.

## Customize

[agents.lua](../../../.config/rex/agents.lua) handles actions and the inbox. [worktrees.lua](../../../.config/rex/worktrees.lua) creates branches under `rex/` and checkouts in `~/.local/share/rex-worktrees/`. [init.lua](../../../.config/rex/init.lua) loads the launcher and sets tab shortcuts.

After editing, run `rex config check && rex config reload`.
