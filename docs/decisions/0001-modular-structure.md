# 0001. Modular config structure

- Status: Accepted (migrated 2026-12-11)
- Date: 2026-12-11

## Context
The config started from kickstart.nvim, which keeps options, keymaps, LSP, completion, Treesitter, and plugin declarations in one `init.lua`. The goal is a robust, readable, maintainable IDE-like setup with Java as the focus. A single file that grows with every feature does not meet that goal.

## Options considered
1. **Keep the kickstart layout**: easy to merge upstream kickstart changes; `init.lua` keeps growing; features are hard to find and test in isolation.
2. **Migrate gradually**: low risk per step, but the mixed state lasts indefinitely and the rules stay ambiguous.
3. **Modular rewrite**: thin `init.lua`, one module per concern. Larger one-time change, clear rules afterwards. Upstream kickstart merges stop being useful, which is acceptable because this is a personal config.

## Decision
Modular rewrite. `init.lua` only sets the leader, enables `vim.loader`, and requires modules. Each concern lives in its own module under `lua/` (target shape below). The migration is done as its own `/feature` change before new features land, so new work never targets the old layout.

Target shape (to be confirmed in the migration design note):

```
init.lua                 -- leader, loader, require 'core', require 'plugins'
lua/core/                -- options, keymaps, autocmds, diagnostics
lua/plugins/<feature>.lua-- one file per feature: vim.pack.add + config
lua/lang/<language>.lua  -- language-specific LSP, formatter, debug (java first)
lua/util/                -- small shared helpers
```

## Consequences
- `docs/CONVENTIONS.md` section 2 and `docs/ARCHITECTURE.md` describe the old layout until the migration lands, then must be rewritten in that same change.
- `lua/kickstart/` and `lua/custom/` are gone. Optional kickstart modules moved to `lua/plugins/` and stay commented out in `lua/plugins/init.lua`; `kickstart/health.lua` was deleted.
- Plugin load order is an explicit list in `lua/plugins/init.lua`, not a directory scan.
- Static and runtime tests need updating for the new paths.
