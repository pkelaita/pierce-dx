# pierce-dx

Pierce's dev experience — shell, scripts, terminal, editors, keyboard, AI tooling — in one repo, checked out at `~/pierce-dx` on every machine. `setup.sh` applies it, `diff.sh` shows drift, and any agent can keep it current (see `AGENTS.md`).

```
├── AGENTS.md               # how agents operate this repo (four workflows)
├── SPEC.md                 # the spec this was built from
├── setup.sh                # apply everything to this machine (sole flag: --yes)
├── diff.sh                 # read-only drift report, home/ vs $HOME
├── cursor-extensions.txt   # Cursor extension ids, one per line
├── rectangle-pro-shortcuts.conf
│                           # readable Rectangle Pro action → shortcut mappings
├── scripts/
│   ├── setup-macrofactor.py  # finish MacroFactor setup after sign-in
│   └── apply-rectangle-pro-shortcuts.sh
│                           # applies Rectangle Pro shortcuts without full setup
├── skills/                 # first-party agent skills, installed by setup.sh
└── home/                   # mirrors $HOME path-for-path — the tree IS the mapping
```

First-party config lives as complete readable files under `home/`. Third-party tools are never vendored — `setup.sh` installs the latest of each, so a new machine may legitimately be ahead of the old one.

## Bootstrap (fresh machine)

1. Install Homebrew: `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
2. `brew install gh && gh auth login --hostname github.com --git-protocol https --web --skip-ssh-key`
3. Check `gh auth status --active --hostname github.com` for `keyring` and `https`. Stop if storage fell back to a file. Restore Keychain access and sign in again. Complete organization SSO for GitHub CLI where required.
4. `gh auth setup-git --hostname github.com && gh repo clone pkelaita/pierce-dx ~/pierce-dx`
5. `cd ~/pierce-dx && ./setup.sh`

`setup.sh` prompts before overwriting any existing file that differs, and every overwrite is first backed up to `~/Desktop/pierce-dx-backup-<timestamp>/`. Identical files are skipped; re-running is idempotent. `--yes` answers every prompt (backups still happen).

## GitHub access

Use `gh repo clone OWNER/REPO` or an HTTPS URL. Setup selects HTTPS for github.com and checks that the active account uses the keyring. Git asks `gh` for credentials. Keep tokens out of URLs, dotfiles and this repo.

## Commit signing

Signing stays enabled. Configure an approved signer in `~/.config/git/signing.inc` on each machine before committing. Setup leaves an existing `~/.gitconfig` with inline signing settings in place. To adopt the managed file, move those settings into the local include and reference it from your current config first. Check the effective signer before committing. Setup never creates or uploads keys.

## Manual installs (GUI apps)

`setup.sh` installs no GUI apps. Install these yourself:

- **Rex** — [install Rex](https://www.superlogical.com/rex) before running setup. Setup copies the [Lua config](home/.config/rex/) and [Rex agent guide](home/Desktop/Markdown/Guides/Rex%20Agent%20Guide.md), applies appearance and activity preferences, and installs Rex’s skill and hooks. Setup also installs Plannotator TUI. Press **⌘ G** to toggle the guide on the right of the current tab. Use **⌘ I** for the cross-session inbox, **⇧ ⌘ N** for a new session in a Git worktree, and **⌃ ⌘ N** for a new window.
- **T3 Code** — install the stable or nightly DMG; daily-up updates whichever channel is installed. Settings and keybindings sync from `home/.t3/userdata/` via `client-settings.json`, `desktop-settings.json`, `settings.json`, and `keybindings.json`. Credentials and session data stay machine-local.
- **Ghostty**, **Cursor**, **Sublime Text** — configs for all three are applied by setup
- **Rectangle Pro** — shortcuts live in `rectangle-pro-shortcuts.conf`; run `./scripts/apply-rectangle-pro-shortcuts.sh` after editing (it restarts Rectangle Pro if needed)
- **Ardia** — `brew install ardia-browser/tap/ardia` (or the DMG from [ardia-browser/ardia](https://github.com/ardia-browser/ardia)); settings, including omnibox providers like `pr <number>` and `g <search>`, are applied via `home/.config/ardia/config.json`
- **[MacroFactor Nutrition](https://apps.apple.com/us/app/id1553503471)** — install on the Mac and sign in. After DX bootstrap, ask an agent **“$mf setup”** or run `~/pierce-dx/scripts/setup-macrofactor.py`. Approve any missing Shortcuts and first-run prompts. [Setup and troubleshooting](skills/mf/README.md)
- **1Password**
- **Raycast** — settings don't sync (encrypted); export/import manually

Sign-ins, all manual: `gh auth login` (done at bootstrap), `claude`, `codex`, cursor-agent (`agent`), `aws sso login`, 1Password, MacroFactor.

## Sync usage

Tell any agent (the global `dx` skill routes these here):

- **capture** — "capture my dx drift": machine-side edits flow back into the repo
- **apply** — "apply my dx": repo-side changes flow onto the machine
- **extend** — "add X to my dx": a new alias/config/tool gets wired in
- **discover** — "check this machine for new dx": audits and proposes candidates y/n

Or run `./setup.sh` / `./diff.sh` yourself.

---

This repo supersedes `github.com/pkelaita/configs` (archive it manually if desired).
