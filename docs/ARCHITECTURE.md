# Architecture

## Startup flow

1. `init.lua` enables `vim.loader`, sets the leaders, then `require 'core'` and `require 'plugins'`.
2. `lua/core/` (loaded by `core/init.lua` in fixed order): `options`, `keymaps`, `diagnostics`, `autocmds`, and `pack`. `core/health.lua` backs `:checkhealth core` and the startup warning (the `PackChanged` build hooks, which must exist before any plugin is installed).
3. `lua/plugins/init.lua` requires one module per feature in an explicit order (guess-indent, gitsigns, which-key, colorscheme, todo-comments, mini, snacks, finder, lsp, conform, completion, treesitter). Each module calls `vim.pack.add` and configures the plugin right after. Optional modules (debug, indent_line, lint, autopairs, neo-tree) are in the same directory with their `require` line commented out.
4. `lua/lang/` holds language modules: `java*.lua` (jdtls, JDK selection, templates flow) and `tools.lua` (on-demand tools for every other language). `lua/util/` holds shared helpers (`gh`).

## Plugin management

- Manager: built-in `vim.pack` (Neovim 0.12+).
- Lock file: `nvim-pack-lock.json` at the config root, tracked in git.
- Install and update hooks run from the `PackChanged` autocommand in `lua/core/pack.lua` (for example, `make install_jsregexp` for LuaSnip).
- Update: `:lua vim.pack.update()`. Review the lock file diff before committing.

## Feature map

| Area | Plugins | Where | Status |
| --- | --- | --- | --- |
| Options / keymaps / diagnostics | — | `lua/core/` | active |
| Fuzzy finder, indent guides | snacks.nvim (picker, indent) | `lua/plugins/snacks.lua`, `lua/plugins/finder.lua`, `lua/util/picker.lua`, `lua/util/finder_style.lua` | active |
| LSP | nvim-lspconfig, mason, mason-lspconfig, mason-tool-installer, fidget | `lua/plugins/lsp.lua` | active |
| Formatting | conform.nvim | `lua/plugins/conform.lua` | active |
| Completion | blink.cmp, LuaSnip | `lua/plugins/completion.lua` | active |
| Syntax | nvim-treesitter (main branch) | `lua/plugins/treesitter.lua` | active |
| Git | gitsigns | `lua/plugins/gitsigns.lua` | active |
| UI | gruvbox, which-key, todo-comments, mini.nvim, guess-indent | `lua/plugins/{colorscheme,which-key,todo-comments,mini,guess-indent}.lua` | active |
| File tree | neo-tree | `lua/plugins/neo-tree.lua`, `lua/util/explorer.lua` | active |
| Indent guides | snacks.nvim (indent module only) | `lua/plugins/indent.lua` | active |
| Debugging | nvim-dap, nvim-dap-ui | `lua/plugins/debug.lua` | off (commented out) |
| Lint | nvim-lint | `lua/plugins/lint.lua` | off (commented out) |
| Indent guides, autopairs | indent-blankline, nvim-autopairs | `lua/plugins/{indent_line,autopairs}.lua` | off (commented out) |

## Planned

- Java: `nvim-jdtls` with Mason-managed `jdtls`, plus Java debug and test adapters. Planned location: `lua/lang/java.lua`.

## Development tooling

`.claude/` holds the agent workflow: `skills/` (feature lifecycle, add-plugin, review, plugin updates, ADRs), `agents/plugin-researcher.md`, `hooks/` (Lua formatting after edits, commit-on-main guard), and `settings.json` (permissions). Not loaded by Neovim. Process is described in `docs/CONVENTIONS.md` section 17.

## Verification

- `scripts/check.sh` is the single entry point. It runs `stylua --check`, `tests/static.lua` (`nvim -l`, no config loaded), and `scripts/smoke.sh tests/runtime.lua` (real startup in a sandbox, then runtime checks).
- Tests never read or write the user's real `~/.config`, `~/.local/share`, or `~/.cache`.

## Design decisions

- **Modular layout.** Thin `init.lua`, one module per concern, explicit plugin load order (ADR 0001). Upstream kickstart merges are no longer a goal.
- **No plugin manager beyond `vim.pack`.** The config targets the built-in manager on purpose, to keep dependencies low.
- **Lock file tracked.** Plugin revisions must be reproducible across machines and agents.
- **Smoke test runs in a sandbox.** `scripts/smoke.sh` sets `XDG_*` to temporary directories, so it never touches the user's real config, data, or state.
