#!/usr/bin/env bash
# Headless startup check in an isolated sandbox. Extra arguments are Lua files run after startup,
# e.g. ./scripts/smoke.sh tests/runtime.lua. Fails on any startup error or non-zero exit.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NVIM_BIN="${NVIM_BIN:-$HOME/.local/bin/nvim-012}"
SANDBOX="${NVIM_SMOKE_DIR:-/tmp/nvim-java-smoke}"

export XDG_CONFIG_HOME="$ROOT/.config"
export XDG_DATA_HOME="$SANDBOX/data"
export XDG_STATE_HOME="$SANDBOX/state"
export XDG_CACHE_HOME="$SANDBOX/cache"

if ! "$NVIM_BIN" --version | head -1 | grep -q 'NVIM v0.12'; then
  echo "smoke: $NVIM_BIN is not Neovim 0.12" >&2
  exit 1
fi

# Plugin installs and parser downloads run asynchronously; give them time before running anything.
WAIT_MS="${NVIM_SMOKE_WAIT_MS:-30000}"
args=("+lua vim.wait($WAIT_MS, function() return false end)")
for file in "$@"; do
  args+=("+luafile $ROOT/$file")
done
args+=("+qa")

out="$(timeout 900 "$NVIM_BIN" --headless "${args[@]}" 2>&1)" || {
  echo "$out" >&2
  echo "smoke: FAILED (nvim exited non-zero)" >&2
  exit 1
}

if grep -Eq 'E[0-9]{3,4}:|Error' <<<"$out"; then
  echo "$out" >&2
  echo "smoke: FAILED (errors in startup output)" >&2
  exit 1
fi

echo "smoke: OK"
