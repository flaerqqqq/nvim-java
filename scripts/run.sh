#!/usr/bin/env bash
# Open this config in Neovim 0.12 for hands-on testing, without touching your stable setup.
# Config comes from this repo; data, state, and cache live in their own directories, so Mason,
# plugins, and parsers never mix with ~/.config/nvim or ~/.local/share/nvim.
#   ./scripts/run.sh [file or dir ...]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NVIM_BIN="${NVIM_BIN:-$HOME/.local/bin/nvim-012}"
DEV_HOME="${NVIM_JAVA_HOME:-$HOME/.local/share/nvim-java-dev}"

if [[ ! -x "$NVIM_BIN" ]]; then
  echo "run: $NVIM_BIN not found. Set NVIM_BIN to a Neovim 0.12 binary." >&2
  exit 1
fi

export XDG_CONFIG_HOME="$ROOT/.config"
export XDG_DATA_HOME="$DEV_HOME/data"
export XDG_STATE_HOME="$DEV_HOME/state"
export XDG_CACHE_HOME="$DEV_HOME/cache"

exec "$NVIM_BIN" "$@"
