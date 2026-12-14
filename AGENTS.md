# pierce-dx

Single source of truth for Pierce's dev experience, checked out at `~/pierce-dx` on every machine. Machines stay in sync by applying the repo onto them and capturing drift back into it.

**Convention:** `home/` mirrors `$HOME` path-for-path — the tree IS the mapping. No manifest. To sync a file, drop it in `home/` at its real relative path.

**Scripts:**
- `./setup.sh [--yes]` — applies everything: third-party tools installed at latest, `home/` copied into `$HOME` (prompts per differing file; `--yes` skips prompts; every overwrite is backed up to `~/Desktop/pierce-dx-backup-<ts>/`).
- `./diff.sh` — read-only drift report: `modified` / `missing` / identical count / ignored.

## Workflows

**capture** — `./diff.sh`; copy each drifted live file into `home/`, then replace machine-specific home paths with literal `$HOME`; review `git diff`; commit + push.

**apply** — `git pull && ./setup.sh --yes`.

**extend** — new config file → drop into `home/` at its real relative path. New tool → add its install-latest command to the matching `setup.sh` section (third-party is never vendored). Then apply, verify with `./diff.sh`, commit + push.

**discover** — audit for unsynced DX: `brew leaves` vs setup.sh's formula list; `pnpm ls -g`; `uv tool list`; `gh extension list`; installed skills vs setup.sh; `~/scripts/` contents; new aliases/exports in live `~/.bashrc`/`~/.bash_profile` vs vendored copies; config files in known dot-locations not yet in `home/`. Propose candidates ONE BY ONE for y/n; wire accepted ones via extend. Never re-propose anything on the rejected list.

## Hard rules

- Two-tier model: first-party files are vendored in `home/`; third-party tools are installed-latest-by-command, never vendored (pkelaita's own GitHub repos count as third-party).
- Keep home paths portable in the repo using literal `$HOME`. Live configs may require the expanded absolute home path; preserve that form where the application does not expand `$HOME`, and expand repo placeholders when applying those configs. This representation difference is expected, not drift. Normalize home paths before comparing or reporting drift; never capture an expanded machine path over a repo placeholder.
- Track and sync T3 Code's `.t3/userdata/{client-settings,desktop-settings,settings,keybindings}.json` through `home/`. Check these files during capture, apply, and drift review. Keep credentials, tokens, secrets, databases, sessions, logs, attachments, caches, and runtime metadata machine-local; inspect settings for credentials and machine paths before capture.
- `~/.claude.json` is machine state and never vendored; `setup.sh` sets only its `theme` key (`auto`), and `diff.sh` reports when it differs.
- `~/.config/sync-mcps/` (`servers.json` and `headers/*.headers`) and `~/.mcp-auth/` are machine-local (`0600`) and never vendored; `~/.local/bin/sync-mcps` applies the local catalog across `agy`/T3 Code, `claude`, `codex`, and `cursor`, and mirrors it from the primary Mac to the remote host over Rex.
- `~/.aws/config` is machine-local and never vendored — the repo contains no AWS config. Never capture `.codex/config.toml` into the repo — machine-local; `diff.sh` ignores it.
- Nothing from `~/projects` or work artifacts. Zero openlattice traces.
- No GUI app installs.
- Rejected — do not re-propose: gcloud, postgres, worktrunk, zed, Raycast settings, general macOS defaults, GUI casks. Dropped — do not re-propose: Zen, Maccy, Supacode, cmux, Macterm.

## Guidelines & Conventions

These guidelines mostly contain my personal preferences. Outside of what's outlined in this document, defer to generally accepted best practices.

### General Guidelines

- The code should be extremely modular, well-organized, and easy to reason about.
- Your choices of libraries, design patterns, etc. should bias towards being as modern and canonical as possible given the context of the project - e.g., the use of the void0 ecosystem for Typescript tooling, Astral ecosystem for Python tooling, etc. Prioritize modern over canonical when they conflict, but optimize for both. Don't spend too much time thinking about this; trust your best judgement.
- Do NOT add any backwards-compatibility or legacy-handling code, unless specifically requested by the user. Your priority should be to write simple and clear code, rather than preserve a history of the iterations leading up to the current state.
- Make changes via PR.

### Commit & PR Guidance

**Naming**

- Commit messages and PR titles must use concise conventional commits with a capitalized subject, for example `feat: Add ladder report refresh`.
- Branch names should be formatted as `<user-name>/<short-description-of-goal>`. Use the user's preferred name if they have given one. Otherwise, get `<user-name>` from `git config user.name` by taking the first name, lowercasing it, and converting spaces or punctuation to hyphens if needed. If that fails, use your agent name (`codex`, `claude`, etc.). The description should be kebab-case and at most 4 words. Do not include conventional commit prefixes in branch names.
- Keep subjects short — name the problem or change, not the implementation. Prefer `fix: PostCSS parse errors` over `fix: Move ::highlight() CSS to runtime injection to fix PostCSS parse errors`. If someone needs details, that's what the PR body is for. Avoid commit bodies unless absolutely necessary (e.g., for required footers).
- OpenAI/Codex models often overprescribe the `fix:` prefix – make sure to only use this if it is truly a fix (i.e. something was broken). Often what you are tempted to call a fix is actually a feat.
- Outside of the rules I've outlined above, please follow the official [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) specification.

**Descriptions**

- If you are asked to update a PR description, update it to be as if it were written in the PR's current state, rather than documenting the chain of changes leading to it.
- If asked to include screenshots in a PR, put them in `docs/screenshots/<PR number>/` (open the PR first to get its number, then commit the screenshots to it). You should make sure the PR description is formatted such that the screenshots will render directly in it (do not check in the browser). Screenshots should be high-res enough such that it's readable but not so high-res such that the filesizes are overly big. Something on the order of 1200x800px is a good neighborhood.
  - The repo is private, so embed screenshots with `/raw/` URLs pinned to a commit: `![Setup](https://github.com/truthsystems/atlas/raw/<commit SHA>/docs/screenshots/<PR number>/setup.png)`. Relative paths don't resolve in PR descriptions, and `/blob/...?raw=true` links render broken because GitHub strips the query string.

**Reviews**

- If the user doesn't ask you to do a review on the PR, don't do a review; open the PR and mark it as "ready for review" rather than as a draft.
- If the user does ask you to do a review, do the following:
  - Open the PR as a draft.
  - Launch a PR review agent that will do a code reivew on the PR.
  - Once that agent completes, go through its comments and address the ones you think are worth addressing.
  - Once ready, mark the PR as "ready for review."

- Important guidance on this: all of this review process (from the review agent and from you) should happen on Github in Github comments such that others can see all of it.
