# Rex

- Prefer the Rex CLI over computer use.
- Sessions represent independent workstreams. Open new processes, including agents, within the current session. Only create a new session when explicitly instructed by the user.
- Always launch new agents in Rex with full permissions. For Codex, use `codex --dangerously-bypass-approvals-and-sandbox`.
- Use `agent_inbox list=true` to check agent activity across sessions.
- When changing the Rex workflow, update `~/Desktop/Markdown/Guides/Rex Agent Guide.md` if needed. Keep it concise.
