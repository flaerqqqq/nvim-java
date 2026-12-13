# 0002. File tree and picker

- Status: Accepted
- Date: 2026-12-13

## Context
Roadmap features 2 and 3 need one file tree and one picker. The tree must follow the current file, collapse `src/main/java` chains, show hidden and ignored files, open on a directory, and support custom node actions. The picker must support custom pickers (directory, Java class), ignore rules with a toggle, and a preview toggle.

## Options considered
- Tree: neo-tree, nvim-tree, oil.nvim (buffer editor, no sidebar), snacks.explorer (chain collapsing not documented).
- Picker: keep telescope (installed), snacks.picker, fzf-lua.

## Decision
neo-tree (3.x) for the tree: every requirement is a config option. Keep telescope as the only picker: it covers every need, adds no startup cost, and the two gaps (ignore toggle, preview toggle) take about 50 lines in one helper module. snacks.picker is the fallback if the preview toggle proves awkward; never run both.

## Consequences
- No second picker or file manager (Yazi dropped).
- Telescope helper code for ignore rules and preview toggle must be maintained in this repo.
