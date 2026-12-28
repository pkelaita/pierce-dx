#!/bin/bash
# pierce-dx setup — applies Pierce's DX to this machine.
# Idempotent: identical files are skipped, differing files prompt (--yes overwrites),
# every overwrite is backed up to ~/Desktop. Third-party tools install latest, no backups.
# Sole flag: --yes (non-interactive). Runs on stock macOS bash 3.2.
set -u

REPO_DIR=$(cd "$(dirname "$0")" && pwd)

YES=0
if [ $# -eq 1 ] && [ "$1" = "--yes" ]; then
    YES=1
elif [ $# -gt 0 ]; then
    echo "usage: ./setup.sh [--yes]" >&2
    exit 1
fi

BACKUP_DIR="$HOME/Desktop/pierce-dx-backup-$(date +%Y%m%d-%H%M%S)"
IDENTICAL=0
INSTALLED=""
OVERWRITTEN=""
DECLINED=""
FAILURES=""

note_fail() {
    FAILURES="$FAILURES
  $1"
}

echo "== [1/14] preflight"
xcode-select -p >/dev/null 2>&1 || { echo "Xcode Command Line Tools missing — run: xcode-select --install" >&2; exit 1; }
command -v brew >/dev/null 2>&1 || { echo "Homebrew missing — see README.md (Bootstrap)" >&2; exit 1; }

echo "== [2/14] brew formulae"
brew install bash fd gh git-lfs go-task pnpm uv awscli ripgrep htop tree docker || note_fail "brew formulae"

echo "== [3/14] GitHub HTTPS"
gh config set git_protocol https --host github.com || exit 1
if [ "$(gh auth status --active --hostname github.com --json hosts --jq '.hosts["github.com"][] | select(.state == "success") | .tokenSource')" != keyring ]; then
    echo "Sign in to GitHub CLI with the system keyring first. See README.md (Bootstrap)." >&2
    exit 1
fi
# Limit Git subprocesses during setup, including extension and skill installs.
export GIT_ALLOW_PROTOCOL=https

echo "== [4/14] login shell (latest bash, not the system 3.2)"
BREW_BASH="$(brew --prefix)/bin/bash"
if [ -x "$BREW_BASH" ]; then
    grep -qxF "$BREW_BASH" /etc/shells || echo "$BREW_BASH" | sudo tee -a /etc/shells >/dev/null || note_fail "/etc/shells: $BREW_BASH"
    if [ "$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{print $2}')" != "$BREW_BASH" ]; then
        chsh -s "$BREW_BASH" || note_fail "chsh to $BREW_BASH"
    fi
else
    note_fail "homebrew bash missing at $BREW_BASH"
fi

echo "== [5/14] brew casks (CLI tools)"
brew install --cask claude-code@latest codex 1password-cli || note_fail "brew casks"
# Gatekeeper can't verify codex's notarization and offers to trash it on every run
xattr -dr com.apple.quarantine "$(brew --prefix)/Caskroom/codex" 2>/dev/null

echo "== [6/14] runtimes"
curl -fsSL https://viteplus.dev/install.sh | sh || note_fail "vite-plus"
curl -fsSL https://bun.sh/install | bash || note_fail "bun"
curl -fsSL https://cursor.com/install | bash || note_fail "cursor-agent"

echo "== [7/14] globals + cursor extensions"
# matches .bash_profile, which isn't applied until step 9
export PNPM_HOME="$HOME/Library/pnpm"
export PATH="$PNPM_HOME/bin:$PATH"
pnpm add -g sst tsx typescript mcp-remote || note_fail "pnpm globals"
uv tool install tox || note_fail "uv: tox"
# Cursor's python.defaultInterpreterPath points at ~/.local/bin/python3.14
uv python install 3.14 --default || note_fail "uv: python 3.14"
gh extension list 2>/dev/null | grep -q "github/gh-stack" || gh extension install github/gh-stack || note_fail "gh-stack extension"
if command -v cursor >/dev/null 2>&1; then
    while IFS= read -r ext; do
        [ -z "$ext" ] && continue
        cursor --install-extension "$ext" < /dev/null || true
    done < "$REPO_DIR/cursor-extensions.txt"
else
    note_fail "cursor CLI not found — install extensions from cursor-extensions.txt manually"
fi

echo "== [8/14] agent skills"
# ensure ~/.gemini/antigravity-cli exists so `skills add -a '*'` auto-detects Antigravity CLI
mkdir -p "$HOME/.gemini/antigravity-cli" "$HOME/.gemini/config/skills"
# repo → skill names, from this machine's ~/.agents/.skill-lock.json
# the skills CLI matches --skill values literally, so comma lists must be split
# into one --skill flag per name
while read -r repo names; do
    set --
    for name in ${names//,/ }; do
        set -- "$@" --skill "$name"
    done
    pnpm dlx skills add "$repo" -g -y -a '*' "$@" < /dev/null || note_fail "skills: $repo"
done <<'EOF'
astrolicious/agent-skills astro
get-convex/agent-skills convex-migrate
github/awesome-copilot create-agentsmd
mattpocock/skills domain-modeling,grill-with-docs,grilling,to-spec
vercel-labs/skills find-skills
anthropics/skills frontend-design
github/gh-stack gh-stack
pbakaus/impeccable impeccable
shadcn/ui shadcn
nomideusz/simple-web-design simple-web-design
hardikpandya/stop-slop stop-slop
t3dotgg/tstack babysit-pr,council,file-pr,full-send,full-stop,leaving-pr-comments,modernize,sol-loop,takeover
vercel/turborepo turborepo
vercel-labs/agent-skills vercel-react-best-practices
EOF
# repo-owned skills: symlink into the global skills dir + each agent's dir
mkdir -p "$HOME/.agents/skills" "$HOME/.claude/skills" "$HOME/.codex/skills" "$HOME/.cursor/skills" "$HOME/.gemini/config/skills"
for skill_dir in "$REPO_DIR"/skills/*; do
    [ -d "$skill_dir" ] || continue
    skill_name=$(basename "$skill_dir")
    ln -sfn "$skill_dir" "$HOME/.agents/skills/$skill_name"
    ln -sfn "$HOME/.agents/skills/$skill_name" "$HOME/.claude/skills/$skill_name"
    ln -sfn "$HOME/.agents/skills/$skill_name" "$HOME/.codex/skills/$skill_name"
    ln -sfn "$HOME/.agents/skills/$skill_name" "$HOME/.cursor/skills/$skill_name"
    ln -sfn "$HOME/.agents/skills/$skill_name" "$HOME/.gemini/config/skills/$skill_name"
done
# bridge T3 Code's isolated Antigravity profile(s) to ~/.gemini/config/skills so
# Vercel `skills` installs and repo-owned skills show up automatically in T3 Code
for cfg_dir in "$HOME"/.t3/userdata/providers/antigravity/*/config; do
    [ -d "$cfg_dir" ] || continue
    if [ -L "$cfg_dir/skills" ]; then
        ln -sfn "$HOME/.gemini/config/skills" "$cfg_dir/skills"
    elif [ -d "$cfg_dir/skills" ]; then
        for existing in "$cfg_dir/skills"/*; do
            [ -e "$existing" ] || continue
            existing_name=$(basename "$existing")
            [ -e "$HOME/.gemini/config/skills/$existing_name" ] || mv "$existing" "$HOME/.gemini/config/skills/$existing_name"
        done
        rm -rf "$cfg_dir/skills"
        ln -s "$HOME/.gemini/config/skills" "$cfg_dir/skills"
    else
        ln -s "$HOME/.gemini/config/skills" "$cfg_dir/skills"
    fi
done

echo "== [9/14] config files (home/ → \$HOME)"
# plist/json readers don't expand $HOME, so those files get the placeholder
# rendered to this machine's home path; shell files keep it literal
RENDER_DIR=$(mktemp -d)
while IFS= read -r -d '' src; do
    rel="${src#"$REPO_DIR"/home/}"
    dest="$HOME/$rel"
    case "$rel" in
        .gitconfig)
            # Keep existing signing settings intact, even during an unattended apply.
            if [ -f "$dest" ] && git config --file "$dest" --no-includes --get-regexp '^(user\.signingkey|gpg\.|tag\.gpgsign)' >/dev/null; then
                echo "Keeping existing signing settings. See README.md (Commit signing)."
                DECLINED="$DECLINED
  $rel"
                continue
            fi ;;
        *.plist|*.json)
            if grep -qF '$HOME' "$src"; then
                rendered="$RENDER_DIR/$rel"
                mkdir -p "$(dirname "$rendered")"
                perl -pe 's/\$HOME/$ENV{HOME}/g' "$src" > "$rendered"
                touch -r "$src" "$rendered"
                src="$rendered"
            fi ;;
    esac
    if [ -f "$dest" ] && cmp -s "$src" "$dest"; then
        IDENTICAL=$((IDENTICAL + 1))
    elif [ ! -e "$dest" ]; then
        mkdir -p "$(dirname "$dest")"
        cp -p "$src" "$dest"
        INSTALLED="$INSTALLED
  $rel"
    else
        if [ "$YES" -eq 1 ]; then
            ans=y
        else
            printf 'overwrite %s? [y/n] ' "$rel"
            IFS= read -r ans < /dev/tty || ans=n
        fi
        if [ "$ans" = "y" ]; then
            mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
            cp -p "$dest" "$BACKUP_DIR/$rel"
            cp -p "$src" "$dest"
            OVERWRITTEN="$OVERWRITTEN
  $rel"
        else
            DECLINED="$DECLINED
  $rel"
        fi
    fi
done < <(find "$REPO_DIR/home" -type f ! -name '.DS_Store' -print0 | sort -z)
rm -rf "$RENDER_DIR"
# Claude Code keeps its theme in ~/.claude.json, which is mostly machine state
# (auth, projects), so set just that one key instead of vendoring the file
CLAUDE_JSON="$HOME/.claude.json"
if ! command -v jq >/dev/null 2>&1; then
    note_fail "Claude Code theme: jq not found"
elif [ ! -f "$CLAUDE_JSON" ]; then
    printf '{\n  "theme": "auto"\n}\n' > "$CLAUDE_JSON" || note_fail "Claude Code theme"
elif [ "$(jq -r '.theme // empty' "$CLAUDE_JSON")" != "auto" ]; then
    jq '.theme = "auto"' "$CLAUDE_JSON" > "$CLAUDE_JSON.tmp" && mv "$CLAUDE_JSON.tmp" "$CLAUDE_JSON" \
        || { rm -f "$CLAUDE_JSON.tmp"; note_fail "Claude Code theme"; }
fi
MF_NEXT='Install MacroFactor on this Mac and sign in, then ask an agent for $mf setup.'
if [ -d /Applications/MacroFactor.app ] || [ -d "$HOME/Applications/MacroFactor.app" ]; then
    MF_NEXT='On a new Mac, ask an agent for $mf setup to finish Shortcuts and check access.'
    "$REPO_DIR/scripts/register-macrofactor.sh" || note_fail "MacroFactor MCP"
fi
# Apply machine-local MCP catalog across agy, claude, codex, cursor when present
if [ -x "$HOME/.local/bin/sync-mcps" ] && [ -f "$HOME/.config/sync-mcps/servers.json" ]; then
    "$HOME/.local/bin/sync-mcps" --local-only || note_fail "sync-mcps"
fi

if [ "$(git config --global --get-urlmatch credential.helper https://github.com)" != '!gh auth git-credential' ]; then
    gh auth setup-git --hostname github.com || exit 1
fi

echo "== [10/14] script clones (~/scripts)"
clone_or_pull() {
    local url=$1 dest=$2
    if [ -e "$dest/.git" ]; then
        # Upgrade the transport for this pull without editing the checkout.
        git -C "$dest" \
            -c url.https://github.com/.insteadOf=git@github.com: \
            -c url.https://github.com/.insteadOf=ssh://git@github.com/ \
            pull --ff-only || note_fail "pull: $dest"
    else
        git clone "$url" "$dest" || note_fail "clone: $url"
    fi
}
mkdir -p "$HOME/scripts"
clone_or_pull https://github.com/pkelaita/awsp.git "$HOME/scripts/awsp"
clone_or_pull https://github.com/pkelaita/fav.git "$HOME/scripts/fav"
clone_or_pull https://github.com/ming86/cc-account-switcher.git "$HOME/scripts/cc-account-switcher"

echo "== [11/14] Rectangle Pro shortcuts"
"$REPO_DIR/scripts/apply-rectangle-pro-shortcuts.sh" || note_fail "Rectangle Pro shortcuts"

echo "== [12/14] Rex preferences + agent skill"
# Rex is a manual install (README.md); skip until it's there
REX_CLI="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
if [ -x "$REX_CLI" ]; then
    "$REPO_DIR/scripts/install-plannotator-tui.sh" || note_fail "Plannotator TUI for the Rex guide"
    # Only sync appearance and activity preferences. Windows, sessions and hosts stay local.
    while read -r key type value; do
        defaults write com.superlogical.rex "$key" "$type" "$value" || note_fail "Rex pref: $key"
    done <<'EOF'
Workspace.appearance -string system
Workspace.interfaceStyle -string blendTheme
Workspace.darkThemeID -string petrol-lagoon
Workspace.lightThemeID -string porcelain-morning
Workspace.appIcon -string vibe
Workspace.terminalFontPointSize -float 13.5
Workspace.tabStyle -string vertical
Workspace.tabIconTintMode -string off
Workspace.sidebarPosition -string left
Workspace.sidebarShowsActivity -bool false
Workspace.activityGrouping -string priority
EOF
    # Rex stores the per-state overrides as JSON data. Done gets a silent Dock badge.
    activity='{"done":{"playsSound":false,"showsNotification":false,"badgesDockIcon":true,"isEnabled":true,"showsInTabs":true,"sound":"success"}}'
    defaults write com.superlogical.rex Workspace.programActivityStatusPreferences -data "$(printf '%s' "$activity" | xxd -p | tr -d '\n')" || note_fail "Rex activity notifications"
    # Rex's own agent skill + SessionStart hooks (Claude Code, Codex, ...)
    "$REX_CLI" skill setup --session-naming=false < /dev/null || note_fail "rex skill setup"
else
    echo "Rex not installed — skipping (see README.md, Manual installs)"
fi

echo "== [13/14] LaunchAgents"
for agent_plist in com.kelaita.daily-up.plist com.kelaita.agy-acp-watchdog.plist; do
    launchctl bootout "gui/$(id -u)" "$HOME/Library/LaunchAgents/$agent_plist" 2>/dev/null
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/$agent_plist" || note_fail "$agent_plist LaunchAgent"
done

echo "== [14/14] summary"
echo "config files identical (untouched): $IDENTICAL"
[ -n "$INSTALLED" ] && echo "installed:$INSTALLED"
[ -n "$OVERWRITTEN" ] && echo "overwritten (backups in $BACKUP_DIR):$OVERWRITTEN"
[ -n "$DECLINED" ] && echo "declined (left as-is):$DECLINED"
[ -n "$FAILURES" ] && echo "FAILED:$FAILURES"
echo "manual steps (GUI apps, sign-ins): README.md (Manual installs)"
echo "$MF_NEXT"
exit 0
