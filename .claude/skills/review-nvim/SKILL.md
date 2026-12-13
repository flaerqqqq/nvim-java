---
name: review-nvim
description: Review the current diff of this Neovim config against the repository's review checklist (CONVENTIONS section 14) and definition of done. Use before reporting a change as done or before the user commits.
---

# /review-nvim

1. `git status` and `git diff --stat main...HEAD` plus uncommitted changes. Flag unrelated files.
2. Walk CONVENTIONS section 14 and section 12 item by item against the diff. For each unchecked item give file:line.
3. Specific checks:
   - Keymaps: `desc`, `mode`, allowed prefix, no remapped built-ins.
   - Lua: no globals, no new `vim.g`, augroups use `clear = true`, no commented-out code, no hardcoded paths, `---@param` on public `custom` functions.
   - Plugins: lock file changed only by `vim.pack`; declaration, config, and ARCHITECTURE feature map agree.
   - Docs: CHANGELOG entry present; docs match the code.
   - Secrets or machine-specific paths in the diff.
4. Run `./scripts/check.sh` and include its result.
5. Output: findings ordered by severity (blocking / should fix / nit), then a one-line verdict. Do not fix anything unless asked.
