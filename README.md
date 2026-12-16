# pierce-dx

Pierce's dev experience — shell, scripts, terminal, editors, keyboard, AI tooling — as one private repo, checked out at `~/pierce-dx` on every machine. `setup.sh` applies it, `diff.sh` shows drift, and any agent can keep it current (see `AGENTS.md`).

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
2. `brew install gh && gh auth login`
3. `gh repo clone pkelaita/pierce-dx ~/pierce-dx` (HTTPS — works before SSH is set up)
4. `cd ~/pierce-dx && ./setup.sh`

`setup.sh` prompts before overwriting any existing file that differs, and every overwrite is first backed up to `~/Desktop/pierce-dx-backup-<timestamp>/`. Identical files are skipped; re-running is idempotent. `--yes` answers every prompt (backups still happen).

## SSH key

`setup.sh` checks for a usable key and points here if missing. Keys are per-machine — generate, never copy:

```sh
ssh-keygen -t ed25519 -C "pierce@kelaita.com"
gh ssh-key add ~/.ssh/id_ed25519.pub --title "$(hostname)"
gh ssh-key add ~/.ssh/id_ed25519.pub --title "$(hostname) signing" --type signing
```

One key does both auth and commit signing. The applied `~/.ssh/config` routes github.com through ssh.github.com:443, and `setup.sh` regenerates `~/.config/git/allowed_signers` from whatever pubkey the machine has.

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
