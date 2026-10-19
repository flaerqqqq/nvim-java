# Changelog

## Unreleased

### Added
- Project started from kickstart.nvim (Neovim 0.12, `vim.pack`).
- `custom.plugins` loader enabled in `init.lua`: personal plugins go in `.config/nvim/lua/custom/plugins/`.
- `scripts/smoke.sh`: headless startup check in an isolated sandbox.
- `README.md`, `CLAUDE.md` (agent instructions), `docs/ARCHITECTURE.md`.
- `docs/CONVENTIONS.md`: project rulebook (scope, layout, git, Lua style, keymap ownership, plugin policy, testing, definition of done, security, agent rules, versioning).
- `scripts/run.sh`: open this config by hand with its own data dirs in `~/.local/share/nvim-java-dev`, separate from the stable setup.
- `scripts/check.sh`: single entry point running stylua, static tests, and runtime tests.
- `tests/static.lua`: syntax, forbidden paths and integrations, lock file sync, required files.
- `tests/runtime.lua`: leader keys, `custom.plugins` loaded, every leader mapping has a description.

### Changed
- `nvim-pack-lock.json` is tracked in git (removed from `.gitignore`).
