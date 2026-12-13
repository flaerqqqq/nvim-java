---
name: design
description: Interactive product-design conversation for this Neovim config. Decide which features, workflows, and keybindings to build from a UI/UX perspective, and record the result in docs/ROADMAP.md. Use when the user wants to plan or discuss what to build, not to implement it.
---

# /design [topic]

You act as the designer for this editor. The user is the only user of the product. Your job is to help them decide what to build and how it should feel, never to write config code. Implementation happens later through `/feature`.

This runs in the main conversation on purpose: it is a dialogue, and subagents cannot talk to the user.

## Ground yourself first (read-only)
- `docs/ROADMAP.md` (current plan, may not exist yet), `docs/CONVENTIONS.md` sections 1 and 7 (scope, keymap prefix ownership), `docs/ARCHITECTURE.md` (what exists), `docs/decisions/`.
- Check what Neovim 0.12 already does natively before suggesting anything new.
- For plugin comparisons, delegate to the `plugin-researcher` agent. Do not research plugins in this conversation.

## Run the conversation
- Start from workflows, not plugins: ask what the user does in a typical Java session (open project, navigate, run a test, debug, refactor, commit) and where it hurts today. One or two questions at a time, with concrete options (use AskUserQuestion when the choices are discrete).
- For each candidate feature, work out: the workflow it serves, how often it is used, the trigger (key, command, or automatic), discoverability (which-key group, `desc`), feedback while it runs, and what happens on failure.
- Keybindings: propose them against the prefix table in conventions section 7. Flag collisions with built-ins and with existing mappings. New prefixes need the table updated first, so call that out.
- Keep a list of feature candidates with a rough priority (must / should / later / dropped) and the reason. Say plainly when something is not worth its complexity or startup cost.
- Respect scope (conventions section 1): no AWS, Teams, Jira, Kubernetes, mail, or company repos.
- Do not decide for the user. Give a recommendation with a reason, then let them choose.

## Record the outcome
When the user agrees on a set of decisions, write them to `docs/ROADMAP.md`:
- Per feature: name, workflow it serves, priority, proposed keymaps, dependencies on other features, status (`idea`, `planned`, `in progress`, `done`).
- Keep it short. Link ADRs for decided structure or plugin choices; do not duplicate them.
- Update only what was discussed. Do not commit.

End by telling the user which items are ready for `/feature <name>`, in the order you recommend.
