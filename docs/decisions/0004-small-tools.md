# 0004. Editing helpers and small tools

- Status: Accepted
- Date: 2026-12-13

## Decision
| Need | Choice | Why |
| --- | --- | --- |
| Auto-pairs | mini.pairs (already installed with mini.nvim) | No new plugin |
| Tag closing | nvim-ts-autotag | Only maintained option |
| Jump motion | flash.nvim | Also gives treesitter selection |
| Search and replace | grug-far.nvim | Maintained; spectre is stale |
| Text objects | nvim-treesitter-textobjects (main), mini.ai custom objects | Subword from mini.ai |
| Problems list | native quickfix and the picker first | No plugin until it hurts |
| Sessions | persistence.nvim | Per-directory, automatic save, restore on a key |
| Undo browser | `snacks.picker.undo` (was native `nvim.undotree`, replaced 2026-12-14: no diff preview) | No extra plugin |
| HTTP client | kulala.nvim | IntelliJ `.http` format; rest.nvim needs luarocks |
| Markdown preview | markdown-preview.nvim | Needs a `PackChanged` hook and node |
| On-demand language tools | custom FileType autocmd with mason-registry | mason-tool-installer cannot prompt on first open |

## Consequences
- Each plugin is added by its own feature, with a lock entry and a changelog line.
- kulala.nvim needs curl, git, and tree-sitter-cli; list them in `docs/SETUP.md`.
