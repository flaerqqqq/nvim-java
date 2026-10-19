# Architecture

## Startup flow

1. `init.lua` sets `mapleader`, enables `vim.loader`, and sets options, keymaps and autocommands inline (kickstart keeps the core in this single file).
2. Plugins are declared with `vim.pack.add` in `init.lua`, grouped by feature under `-- [[ ... ]]` headers: Telescope, LSP, formatting, snippets, completion, Treesitter, and so on. Some `add` calls are followed by `require(...).setup` in the same block.
3. At the end of `init.lua`, `require 'custom.plugins'` loads every `*.lua` file in `lua/custom/plugins/` (except `init.lua`). This is the extension point for personal plugins. Files there load in unspecified order, so keep dependent plugins in one file.
4. `lua/kickstart/plugins/*.lua` are optional kickstart modules (debug, indent guides, lint, autopairs, neo-tree). They are **off by default**: their `require` lines are commented out in `init.lua`. Enable one by uncommenting its line.

## Plugin management

- Manager: built-in `vim.pack` (Neovim 0.12+).
- Lock file: `nvim-pack-lock.json` at the config root, tracked in git.
- Install and update hooks run from the `PackChanged` autocommand in `init.lua` (for example, `make` for `telescope-fzf-native.nvim`, `make install_jsregexp` for LuaSnip).
- Update: `:lua vim.pack.update()`. Review the lock file diff before committing.

## Feature map

| Area | Plugins | Where | Status |
| --- | --- | --- | --- |
| Options / keymaps | — | `init.lua` (top sections) | active |
| Fuzzy finder | telescope, telescope-fzf-native, telescope-ui-select | `init.lua` | active |
| LSP | nvim-lspconfig, mason, mason-lspconfig, mason-tool-installer, fidget | `init.lua` | active |
| Formatting | conform.nvim | `init.lua` | active |
| Completion | blink.cmp, LuaSnip | `init.lua` | active |
| Syntax | nvim-treesitter (main branch) | `init.lua` | active |
| Git | gitsigns | `init.lua` | active |
| UI | tokyonight, which-key, todo-comments, mini.nvim | `init.lua` | active |
| File tree | neo-tree | `lua/kickstart/plugins/neo-tree.lua` | off (commented out) |
| Debugging | nvim-dap, nvim-dap-ui | `lua/kickstart/plugins/debug.lua` | off (commented out) |
| Lint | nvim-lint | `lua/kickstart/plugins/lint.lua` | off (commented out) |

## Planned

- Java: `nvim-jdtls` with Mason-managed `jdtls`, plus Java debug and test adapters. Planned location: `lua/custom/plugins/java.lua`.

## Verification

- `scripts/check.sh` is the single entry point. It runs `stylua --check`, `tests/static.lua` (`nvim -l`, no config loaded), and `scripts/smoke.sh tests/runtime.lua` (real startup in a sandbox, then runtime checks).
- Tests never read or write the user's real `~/.config`, `~/.local/share`, or `~/.cache`.

## Design decisions

- **Single `init.lua` plus modules.** Kickstart's style. Keep the core readable in one place; personal additions go in `custom/` so kickstart upgrades stay easy to merge.
- **No plugin manager beyond `vim.pack`.** The config targets the built-in manager on purpose, to keep dependencies low.
- **Lock file tracked.** Plugin revisions must be reproducible across machines and agents.
- **Smoke test runs in a sandbox.** `scripts/smoke.sh` sets `XDG_*` to temporary directories, so it never touches the user's real config, data, or state.
