# 0006. Snacks explorer replaces neo-tree

- Status: Superseded: neo-tree came back the same day (see Outcome); snacks.nvim stays for indent guides only
- Amends: 0002
- Date: 2026-12-13

## Context
The user asked for the snacks file explorer because it matches the look and feel of an explorer they use elsewhere, and for indent guides. ADR 0002 had chosen neo-tree and noted that snacks does not document chain collapsing.

## Decision
Use `folke/snacks.nvim` with only `explorer`, `picker` (the explorer is a picker) and `indent` enabled. neo-tree and nui.nvim are removed. Telescope stays the picker for everything else; snacks' own picker UI is not used for `vim.ui.select`.

## Consequences
- Two picker engines are installed, but only the explorer uses snacks'. This breaks the "one tool per need" principle in part; accepted for the explorer's feel.
- `src/main/java` chains are no longer collapsed into one line (snacks has no such option). Reopen this if it hurts in daily use.
- The tree's `N` key (new Java file), follow-file, hidden and ignored files shown, and netrw replacement are kept. Directory reveal goes through `util/explorer.lua`.
- Indent guides come from `snacks.indent`, scope highlighting on, animation off.

## Outcome
The snacks explorer cannot merge single-child folders (`com/acme/app` as one row); the user needed it for Java packages. neo-tree returned with `group_empty_dirs` and deep scanning, restyled (no guide lines, chevron expanders, mini.icons glyphs). snacks.nvim remains only for `snacks.indent`. `lua/util/explorer.lua` keeps the tree behind one small module.
