---
name: add-plugin
description: Add a plugin to this config via vim.pack following CONVENTIONS section 8, including the lock file entry and startup measurement. Use only after the user approved the plugin choice.
---

# /add-plugin <owner/repo>

Precondition: the plugin was approved in a design note. If not, go back to `/feature`.

1. Record baseline startup: `~/.local/bin/nvim-012 --headless "+qa" --startuptime <scratchpad>/before.txt` (use the scratchpad dir, not /tmp). Run it 3 times and use the median of the last line.
2. Confirm no overlap with existing plugins (`docs/ARCHITECTURE.md` feature map). If overlap exists, replace rather than add, unless the design note states a reason.
3. Create `.config/nvim/lua/plugins/<name>.lua` and add its `require` line to `lua/plugins/init.lua`. Declare with `vim.pack.add` and the `gh` helper, declare dependencies explicitly, configure right after.
4. Every keymap: `desc`, explicit `mode`, prefix owned per CONVENTIONS section 7. Lazy-load behaviour (filetype, event, keys) so startup stays within budget.
5. Let `vim.pack` write `nvim-pack-lock.json` by starting the config once through `scripts/run.sh --headless "+qa"`-style sandbox. Never edit the lock file by hand (it is denied by permissions).
6. Measure startup again. Over +10 ms must be stated in the commit body and design note.
7. `./scripts/check.sh`. Add CHANGELOG line, update the feature map in `docs/ARCHITECTURE.md`, and the keymap table if a prefix was added.
