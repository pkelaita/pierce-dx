# Rex

- Prefer the Rex CLI over computer use.
- Sessions represent independent workstreams. Open new processes, including agents, within the current session. Only create a new session when explicitly instructed by the user.
- When launching a new agent in Rex, always do it with full permissions unless otherwise instructed by the user. For example, for Codex use `--dangerously-bypass-approvals-and-sandbox`, for claude use `--dangerously-skip-permissions`, and so on.
- Use `agent_inbox list=true` to check agent activity across sessions.
- When changing the Rex workflow, update `~/Desktop/Markdown/Guides/Rex Agent Guide.md` if needed. Keep it concise.
- Always use `--use-device-code` when signing in to AWS, e.g. `aws sso login --use-device-code`.
