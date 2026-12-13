#!/usr/bin/env bash
# PostToolUse hook: format Lua files that Claude just edited. Never blocks.
set -uo pipefail
file="$(jq -r '.tool_input.file_path // empty')"
[[ "$file" == *.lua ]] || exit 0
[[ -f "$file" ]] || exit 0
export PATH="$HOME/.cargo/bin:$PATH"
command -v stylua >/dev/null 2>&1 || exit 0
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
stylua --config-path "$root/.config/nvim/.stylua.toml" "$file" || echo "format-lua: stylua failed on $file (syntax error?)" >&2
exit 0
