#!/usr/bin/env bash
# The single entry point for "is this change ready?". Run before every commit and in CI.
#   1. stylua --check   formatting
#   2. static tests     syntax, forbidden paths/integrations, lock file sync
#   3. smoke + runtime  real startup in an isolated sandbox, keymap and module checks
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NVIM_BIN="${NVIM_BIN:-$HOME/.local/bin/nvim-012}"
cd "$ROOT"

step() { printf '\n==> %s\n' "$1"; }

step "stylua --check"
if ! command -v stylua >/dev/null 2>&1; then
  echo "check: stylua not found. Install with: cargo install stylua --locked" >&2
  exit 1
fi
stylua --config-path .config/nvim/.stylua.toml --check .config/nvim tests

step "static tests"
"$NVIM_BIN" -l tests/static.lua

step "startup + runtime tests"
./scripts/smoke.sh tests/runtime.lua

printf '\ncheck: all green\n'
