---
name: auth-agy
description: Refresh expired Google Cloud ADC credentials or recover wedged Antigravity ACP daemons for Antigravity / T3 Code on the primary Mac and/or the remote dev host reached over Rex. Use for "auth agy", "reauth agy", "reauth antigravity", "ADC authentication failed", "invalid_rapt", "Reauthentication required", Antigravity randomly returning empty turns after ~60 minutes ("Failed to get OAuth token: ... context canceled"), or refreshing gcloud ADC across the Mac and the remote host.
---

# Auth Agy (primary Mac + remote host)

## Settings (read first)

All machine- and org-specific values live in `~/.config/auth-agy/env` (not in git, `0600`, mirrored to the remote host by `--sync-skill`). Read it before acting:

```bash
cat ~/.config/auth-agy/env
```

- `AUTH_AGY_GCP_PROJECT`: GCP quota project for ADC.
- `AUTH_AGY_ACCOUNT`: the Google account the user signs in as.
- `AUTH_AGY_REX_HOST`: `rex hosts` label of the remote host.
- `AUTH_AGY_LOCAL_LABEL` / `AUTH_AGY_REMOTE_LABEL`: names the script prints in status lines (`<local>: OK | <remote>: OK`). Use these names when talking to the user.
- `AUTH_AGY_OAUTH_CLIENT_FILE`: our own Desktop OAuth client JSON (contains a secret; never print it).

If the file is missing, ask the user for these values and create it with `umask 077`.

## Context (do not re-investigate)

- Both hosts authenticate Antigravity / T3 Code (`agent-platform` / `AGY_ADC_AUTH=true`) via Google Cloud ADC (`~/.config/gcloud/application_default_credentials.json`) against `AUTH_AGY_GCP_PROJECT`.
- **Two distinct failure modes:**
  1. **16–24h Google Workspace Session Control (`invalid_rapt`):** expires the user ADC refresh token until a Workspace Super Admin exempts the **Google Auth Library** app from session control. Fix: run `~/.local/bin/auth-agy` to re-authenticate and sync.
  2. **60-minute `antigravity acp` OAuth refresh bug (`Post "https://oauth2.googleapis.com/token": context canceled`):** even when ADC is valid, an `antigravity acp` daemon running >60 minutes fails to refresh its 1-hour access token because its Go `oauth2` token source captured an already-canceled request context. Symptoms: turns complete in ~80ms with `executedModel: null` and no assistant reply. Fix: `~/.local/bin/auth-agy --restart-acp` (or `pkill -f 'antigravity acp'`) so T3 Code respawns a fresh daemon. Both hosts also run `agy-acp-watchdog` to recycle/heal automatically.
- The org blocks service account key creation; do **not** try to create a static service account key.
- **The remote host is reached only through Rex** (`rex -S "$AUTH_AGY_REX_HOST" ...`); it may have no SSH. The script talks to it through a hidden `auth-agy` Rex session (`rex run --wait` + `rex cp`). Never use another transport (for example `coder ssh`) to "reach" it; a similarly named Coder workspace is a different, unused machine.
- The Mac's `auth-agy` syncs fresh ADC (plus the OAuth client file, `0600`) to the remote host, then kills the remote's `antigravity acp` daemons so they respawn with the new token.
- **Self-heal:** launchd `com.kelaita.auth-agy-ensure` runs `auth-agy --ensure-remote` on the Mac every 10 minutes (log: `~/Library/Logs/auth-agy-ensure.log`). If the Mac's ADC is valid and the remote's is not, it syncs automatically. Only an expired Mac ADC (the `invalid_rapt` limit) needs a human browser sign-in.
- `agy` CLI sessions (not ACP daemons) read credentials only at startup. After any re-auth or sync, an already-open `agy` showing "ADC authentication failed" must be quit (ctrl+c twice) and relaunched.
- The ADC login also requests the `drive`, `documents` and `spreadsheets` scopes so agents can use the `google-workspace` skill; `--check` reports a token without them as expired.
- Google blocks `drive`/`spreadsheets` for gcloud's built-in OAuth client ("This app is blocked"), so the script passes `--client-id-file=$AUTH_AGY_OAUTH_CLIENT_FILE` whenever that file exists. If a sign-in says "This app is blocked", confirm the file exists on that host and that the OAuth URL's `client_id` matches the `client_id` inside that file, not gcloud's default (`764086051850-…`). Never print the client secret.
- The ADC file stores the client ID and secret, so a token minted on the Mac and synced to the remote refreshes fine there.

## Workflow

Follow these steps verbatim — no exploration needed:

1. **Check current status:**
   ```bash
   ~/.local/bin/auth-agy --check
   ```
   - Checks ADC validity on both hosts and whether a local `antigravity acp` daemon hit the 60-minute bug.
   - **If ADC is `OK` and `antigravity-acp: WEDGED`:** run `~/.local/bin/auth-agy --restart-acp`, tell the user to retry their message, and stop.
   - **If ADC is `OK` and `antigravity-acp: OK`**, and the user reported Antigravity returning empty turns anyway, run `~/.local/bin/auth-agy --restart-acp` and stop.
   - **On the Mac:**
     - If the local host is `OK` and the remote is expired, run `~/.local/bin/auth-agy --sync-only` (no browser sign-in needed), report the result, and stop.
     - If everything is `OK` and the user did not ask for `--force` or a restart, tell them it's already valid (and to relaunch any `agy` still showing the error), and stop.

2. **Refresh when ADC is expired or `--force`:**
   - **On the Mac:**
     - Run `~/.local/bin/auth-agy` (or `--force`).
     - The script unsets `BROWSER` so macOS opens the real default browser, restarts any local `antigravity acp` daemon, and syncs the fresh `0600` ADC file to the remote host.
     - Wait for the command to finish (background it if your harness backgrounds interactive commands — do **not** poll in a loop). Tell the user the Google sign-in tab opened for `AUTH_AGY_ACCOUNT`, and include the `https://accounts.google.com/o/oauth2/auth?...` URL from the output as a clickable fallback.
     - If the user doesn't see the tab, run `open "<oauth_url>"`.
   - **On the remote host (headless Linux):**
     - Start `~/.local/bin/auth-agy` (or `--force`) as an interactive/background command so it stays alive at `Enter authorization code:`.
     - Give the user the clickable OAuth URL from its output, ask them to sign in as `AUTH_AGY_ACCOUNT`, click Allow, and reply with the authorization code.
     - Send `<code + newline>` to the running command's stdin (never echo or log the code or tokens).
     - Running `auth-agy` on the Mac also refreshes the remote host in one browser click.

3. **Verify:**
   - The script enforces `0600` on the ADC file, sets the quota project, restarts local `antigravity acp` after login, verifies `gcloud auth application-default print-access-token`, and prints status for each host.
   - Never print the ADC file, the OAuth client file, or any access/refresh tokens.

## Updating this skill

- Source of truth: `~/pierce-dx/skills/auth-agy/SKILL.md` (linked from `~/.agents/skills/auth-agy`) and `~/pierce-dx/home/.local/bin/auth-agy` (copied to `~/.local/bin/auth-agy` by `setup.sh`). `pierce-dx` is public: keep every org-specific value in `~/.config/auth-agy/env`, never in these files.
- After updating either, run `~/.local/bin/auth-agy --sync-skill` to mirror the script, env file, skills and `agy-acp-watchdog` to the remote host.
