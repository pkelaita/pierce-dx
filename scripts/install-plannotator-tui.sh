#!/bin/bash
# Install only the Markdown viewer. Rex owns the guide action.
set -euo pipefail

case "$(uname -m)" in
    arm64) arch=aarch64 ;;
    x86_64) arch=x86_64 ;;
    *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

asset="plannotator-tui-$arch-apple-darwin"
stage=$(mktemp -d)
trap 'rm -r "$stage"' EXIT
cd "$stage"
gh release download --repo plannotator/plannotator-tui -p "$asset" -p SHA256SUMS
awk -v asset="$asset" '$2 == asset { print }' SHA256SUMS | shasum -a 256 -c -
mkdir -p "$HOME/.local/bin"
install -m 755 "$asset" "$HOME/.local/bin/plannotator-tui"
