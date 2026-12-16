#!/bin/bash
# The Mac app owns authentication. Keep this stdio server off remote machines.
set -eu
[ "$(uname -s)" = Darwin ] || exit 0
tool="$HOME/.local/bin/macrofactor"
uv_bin=$(command -v uv)
"$uv_bin" run --script "$tool" --help >/dev/null
if command -v codex >/dev/null && ! codex mcp get macrofactor >/dev/null 2>&1; then
    codex mcp add macrofactor -- "$uv_bin" run --script "$tool" mcp
fi
if command -v claude >/dev/null && ! claude mcp get macrofactor >/dev/null 2>&1; then
    claude mcp add --scope user macrofactor -- "$uv_bin" run --script "$tool" mcp
fi
