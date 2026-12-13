---
name: update-plugins
description: Update vim.pack plugins, read upstream changelogs for breaking changes, and prepare a dedicated lock-file commit. Use only when the user asks to update plugins.
---

# /update-plugins

1. Branch `nvim/update-plugins` (never main).
2. Run the update inside the sandbox: `scripts/run.sh` style headless `:lua vim.pack.update(nil, { force = true })`, never against the user's real data dir.
3. `git diff .config/nvim/nvim-pack-lock.json`: list each plugin with old and new revision.
4. For each updated plugin, read its release notes or commit log between the revisions. Report breaking changes and fix config in the same change.
5. `./scripts/check.sh`, then the manual checklist (CONVENTIONS section 10).
6. Propose the commit message `nvim: update plugins` with the plugin list in the body. The lock file diff must be the only unrelated-to-feature change. Do not commit unless asked.
