---
name: feature
description: Full lifecycle for a new editor feature in this Neovim config: discover, propose options, wait for approval, implement on a branch, verify, review, document. Use when the user asks for a feature, plugin, language support, or a refactor of the config.
---

# /feature <what the user wants>

Follow the phases in order. Do not skip the approval gate.

## 1. Discover (read-only)
- Read `docs/CONVENTIONS.md` (sections relevant to the request), `docs/ARCHITECTURE.md`, and `docs/decisions/` for earlier decisions on the same topic.
- Read the code that will be touched. Check whether Neovim 0.12 already does it natively before reaching for a plugin.
- If plugins are involved, delegate comparison to the `plugin-researcher` agent (one call per distinct need).

## 2. Propose (write nothing to the repo yet)
Present a design note in chat using `docs/decisions/TEMPLATE.md` headings, short:
- **Goal** and non-goals.
- **Options**: 2-3 approaches (native, plugin A, plugin B), each with maintenance state, overlap with existing plugins, startup impact, and keymaps it needs.
- **Recommendation** and why.
- **Change plan**: files to add or change, keymaps (with prefix owner), tests, docs to update.
- **Risks** and what cannot be verified headless.

Then STOP and wait for the user. Always. Even for small features.

## 3. Implement (after approval)
- Create branch `nvim/<topic>` (CONVENTIONS section 4). Never work on `main`.
- Smallest change that does the job. One file per feature module. Plugins go through `/add-plugin`.
- Add a runtime check or a manual checklist entry (section 10).

## 4. Verify
- `./scripts/check.sh` must pass. Run it yourself; do not ask the user to.
- For UI, LSP, debug, or formatting work, exercise the feature headless where possible and run the manual checklist items you can. State clearly what was and was not verified.

## 5. Review
- Run `/review-nvim` on the diff and fix its findings.

## 6. Close
- Update `CHANGELOG.md` (`Unreleased`), `docs/ARCHITECTURE.md`, README, and conventions if affected.
- If a non-obvious choice was made (plugin picked or rejected, approach chosen), record it with `/adr`.
- Report: what changed, what was verified, what was not. Do not commit unless asked. Never push.
