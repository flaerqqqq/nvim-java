# 0007. Snacks picker replaces Telescope

- Status: Accepted
- Date: 2026-12-14
- Supersedes: the picker choice in [0002](0002-file-tree-and-picker.md)

## Context
Telescope was the only finder. On Neovim 0.13 it, plenary.nvim and telescope-ui-select.nvim use `vim.F.if_nil`, which is removed in 0.15; telescope-ui-select has had no commit since December 2023. `snacks.nvim` was already installed for indent guides, and its picker covers every finder the config uses.

## Options considered
- Keep Telescope and shim `vim.F.if_nil` (done as a stopgap in `core/compat.lua`).
- mini.pick: small, but weaker previews and LSP lists.
- snacks.picker: file, text, buffer, recent, LSP, diagnostics and help finders; `vim.ui.select`; built-in ignored and hidden toggles; preview toggle; middle truncation of long paths with the project name for paths outside the working directory.

## Decision
Use snacks.picker as the only finder. Remove telescope.nvim, telescope-ui-select.nvim, telescope-fzf-native.nvim. plenary.nvim stays because neo-tree needs it, so the `vim.F.if_nil` shim stays too. Never run two finders.

## Consequences
- `util/picker.lua` keeps the ignore rules (`excludes`, `show_all`) and the directory finder; `util/finder_style.lua` holds layouts and highlights derived from the theme.
- Keys are unchanged. `<a-i>` shows ignored files and build output, `<a-p>` toggles the preview, `<a-h>` hidden files. `<M-i>` and `<M-p>` keep working because they are the same keys.
- Long paths shorten in the middle with `…` (snacks' own rule) instead of the earlier `/../` form.
- The selected row has a background and bold text, not the `▏` bar Telescope used.
