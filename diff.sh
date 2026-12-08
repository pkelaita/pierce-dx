#!/bin/bash
# pierce-dx diff — read-only drift report: home/ vs $HOME. No flags, always exits 0.
set -u

REPO_DIR=$(cd "$(dirname "$0")" && pwd)

IDENTICAL=0
while IFS= read -r -d '' src; do
    rel="${src#"$REPO_DIR"/home/}"
    case "$rel" in
        .codex/config.toml)
            echo "ignored (machine-local): $rel"
            continue ;;
    esac
    dest="$HOME/$rel"
    if [ ! -f "$dest" ]; then
        echo "missing: $rel"
    elif cmp -s "$src" "$dest" || cmp -s "$src" <(perl -pe 's/\Q$ENV{HOME}\E/\$HOME/g' "$dest"); then
        IDENTICAL=$((IDENTICAL + 1))
    else
        echo "modified: $rel"
    fi
done < <(find "$REPO_DIR/home" -type f ! -name '.DS_Store' -print0 | sort -z)

# setup.sh sets this single key rather than vendoring ~/.claude.json
claude_theme=$(jq -r '.theme // empty' "$HOME/.claude.json" 2>/dev/null)
if [ "$claude_theme" != "auto" ]; then
    echo "modified: .claude.json theme (${claude_theme:-unset}, want auto)"
fi

echo "identical: $IDENTICAL"
exit 0
