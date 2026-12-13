# CLAUDE.md — nvim-java

Agent instructions for this repo. Read this first, then `docs/CONVENTIONS.md` (the rulebook) and `docs/ARCHITECTURE.md` (the structure). The conventions are binding; if they conflict with a request, say so before deviating.

## What this is

A personal Neovim config based on kickstart.nvim (`vim.pack`-based, Neovim 0.12). The goal is an IDE-like Java setup (LSP, completion, debugging, tests, Spring Boot) with good support for other languages. Integrations for AWS, Teams, Jira, Kubernetes, mail, and company-specific GitHub repos are out of scope and must not be added.

## Environment

- Neovim binary for this config: `~/.local/bin/nvim-012` (v0.12.6). The system `nvim` is 0.11.6 and cannot load this config.
- Config root: `.config/nvim/`. Nothing outside `.config/nvim/` is loaded by Neovim.
- Never run the config against the user's real data dir while testing. Use `scripts/smoke.sh` (temporary sandbox) for automated checks, and `scripts/run.sh` (persistent dev dirs in `~/.local/share/nvim-java-dev`) for hands-on testing. Neither touches `~/.config/nvim`.

## Commands

| Task | Command |
| --- | --- |
| Full check (required before reporting done or committing) | `./scripts/check.sh` |
| Startup only | `./scripts/smoke.sh` |
| Open this config by hand | `./scripts/run.sh [files]` |
| Format Lua | `stylua --config-path .config/nvim/.stylua.toml .config/nvim tests` |
| Update plugins (only when asked) | `:lua vim.pack.update()` inside Neovim, then review the diff of `nvim-pack-lock.json` |

`stylua` is at `~/.cargo/bin/stylua` (add `~/.cargo/bin` to `PATH`). `check.sh` fails if it is missing; do not report work as formatted without it.

## Conventions

- Style, keymaps, plugin rules, testing, and docs rules are all in `docs/CONVENTIONS.md`. The short version: Lua via stylua, one file per feature in `.config/nvim/lua/plugins/` (listed in `lua/plugins/init.lua`), every keymap has `desc`, and plugins go through `vim.pack.add` with a lock-file entry.
- Comments: only where the reason is not obvious. Do not add comments that restate the code.

## Workflow for changes

Use `/feature <request>` for any feature or refactor. It runs discovery, then presents a design note with options and **stops for approval** before any code is written (conventions section 17). Related skills: `/design` (decide what to build, records `docs/ROADMAP.md`), `/add-plugin`, `/review-nvim`, `/update-plugins`, `/adr`. Past decisions are in `docs/decisions/`; read them before proposing something that may have been decided.

Manual steps behind those skills:

1. Read `docs/CONVENTIONS.md` sections relevant to the change, and `docs/ARCHITECTURE.md`.
2. Work on a branch named `nvim/<topic>` (see conventions, section 4). Do not commit to `main`.
3. Make the smallest change that does the job. Follow the Lua style, keymap prefixes, and plugin rules in the conventions.
4. Run `./scripts/check.sh`. For changes touching UI, LSP, debugging, or formatting, also run the manual checklist in the conventions (section 10) in a real buffer, and say what was and was not verified.
5. Update `CHANGELOG.md` (`Unreleased`) and any affected docs in the same change.
6. Do not commit unless asked. Do not push.

## Things to avoid

- Do not switch to lazy.nvim or another plugin manager. This config is `vim.pack`-based.
- Do not change `nvim-pack-lock.json` by hand. Let `vim.pack` write it. Plugin updates only happen when the user asks for them.
- Do not add `nvim-pack-lock.json` to `.gitignore`. It is tracked on purpose.
- Do not install system packages or change `~/.local/bin` without asking.
- Do not copy the old config back from `~/nvim-backups/`. It is a reference only.
- Do not add integrations the user has excluded (see "What this is").

## Open items

- Java support: `nvim-jdtls` + Mason `jdtls` + `nvim-dap` Java adapter are not added yet. Plan them as a `/feature`.
