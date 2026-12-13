#!/usr/bin/env bash
# PreToolUse hook for Bash: keep commits off main (CONVENTIONS section 4).
set -uo pipefail
cmd="$(jq -r '.tool_input.command // empty')"
[[ "$cmd" =~ (^|[[:space:];&|])git[[:space:]]+commit ]] || exit 0
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
branch="$(git -C "$root" rev-parse --abbrev-ref HEAD 2>/dev/null)"
if [[ "$branch" == "main" ]]; then
  echo "Blocked: committing to main is not allowed. Create a branch named nvim/<topic> first (docs/CONVENTIONS.md section 4)." >&2
  exit 2
fi
exit 0
