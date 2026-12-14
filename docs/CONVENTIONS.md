# Project conventions

This repository is an engineering project: the Neovim configuration I use every day as my development environment. Changes follow these rules whether they are written by me or by an AI agent. `CLAUDE.md` is the short entry point for agents; this file is the full rulebook. If a rule here is wrong, change the rule in a separate commit with the reason, rather than ignoring it.

Keywords: **must** is required, **should** is the default unless there is a stated reason not to, **may** is optional.

---

## 1. Scope

In scope: general development in Neovim with a strong Java focus (LSP, completion, formatting, debugging, testing, Spring Boot), plus good support for other languages (TypeScript, Go, Rust, Lua, Python, YAML, Markdown, Bash, HTTP files).

Out of scope, must not be added:
- Cloud and company integrations: AWS, Microsoft Teams, Jira, Kubernetes, mail (notmuch, mbsync), company-specific GitHub repositories.
- A second plugin manager (lazy.nvim, packer, paq, etc.).
- Anything that stores secrets in the repository.

Scope changes are decided by the owner and recorded in this section.

## 2. Repository layout

| Path | Purpose | Owner rule |
| --- | --- | --- |
| `.config/nvim/` | The shipped configuration. Becomes `~/.config/nvim`. | Everything Neovim loads lives here. Nothing else is loaded. |
| `.config/nvim/init.lua` | Thin entry: leader, `vim.loader`, `require 'core'`, `require 'plugins'`. | No options, keymaps, or plugins here. |
| `.config/nvim/lua/core/` | Options, keymaps, diagnostics, autocommands, `vim.pack` build hooks. | Editor behavior that needs no plugin. |
| `.config/nvim/lua/plugins/` | One file per feature (`vim.pack.add` plus config). `init.lua` lists them in load order. | New plugin = new file plus a `require` line. Optional modules stay commented out in `init.lua`. |
| `.config/nvim/lua/lang/` | Language-specific LSP, formatter, debug setup (Java first). | One file per language. |
| `.config/nvim/lua/util/` | Small shared helpers (`gh`). | Keep it tiny. |
| `.config/nvim/nvim-pack-lock.json` | Pinned plugin revisions. | Tracked. Changed only by `vim.pack` during an intentional update. |
| `tests/` | `static.lua` (no config loaded) and `runtime.lua` (run inside a started Neovim). | Tests are part of the product. |
| `scripts/` | `check.sh` (all checks), `smoke.sh` (startup in a sandbox). | Scripts must not touch the real `~/.config`, `~/.local/share`, or `~/.cache`. |
| `docs/` | This file, `ARCHITECTURE.md`, and any future design notes. | Must match the code. |
| `CLAUDE.md`, `README.md`, `CHANGELOG.md` | Agent entry point, human overview, release history. | See section 11. |

Do not create new top-level directories without updating `ARCHITECTURE.md` and this table.

Layout decision and rationale: ADR 0001 (`docs/decisions/`).

## 3. Toolchain

| Tool | Version | How it is provided |
| --- | --- | --- |
| Neovim | 0.12.x (minimum 0.12.6 tested) | `~/.local/bin/nvim-012`, override with `NVIM_BIN` |
| stylua | 2.x | `cargo install stylua --locked` |
| git | any recent | system |
| ripgrep, fd | any recent | system (used by the snacks finder) |
| JDK | 21+ (for jdtls when Java support lands) | system or SDKMAN |

Platform: Linux is the primary target. Code must not break on macOS, so use `vim.fn.stdpath(...)` and `vim.fs.joinpath`, not hardcoded home paths. Windows is not a target.

A change that needs a new external tool must update section 3 and the README in the same commit, and must fail with a clear message when the tool is missing (see `scripts/check.sh`).

## 4. Git workflow

- Work on a branch. Branch names: `nvim/<short-topic>` for features, `nvim/fix-<topic>` for fixes, `nvim/docs-<topic>` for docs-only changes.
- Never commit directly to `main` for changes to this project. The dotfiles repository is shared with other tools; keep changes here.
- One logical change per commit. A commit must pass `scripts/check.sh` on its own.
- Commit subject: imperative, lowercase after the prefix, at most 72 characters, prefixed with `nvim:`.
  - Good: `nvim: add jdtls for java buffers`
  - Bad: `Updated stuff`, `WIP`, `fixes`
- Commit body (when the change is not obvious from the diff): why, not what. Mention any plugin added, removed, or updated, with its version or revision.
- Do not commit `nvim-pack-lock.json` changes that are unrelated to the commit's purpose. Plugin updates get their own commit (`nvim: update plugins`).
- Do not amend or force-push a commit that has been pushed. Do not push without an explicit request.
- Commits made with an AI agent keep the agent's co-author trailer as configured for the session.

## 5. Lua code style

- Formatting is enforced by stylua with `.config/nvim/.stylua.toml` (2 spaces, 160 columns, single quotes preferred, no parentheses for single string or table arguments). Format with `stylua --config-path .config/nvim/.stylua.toml .config/nvim tests`; `check.sh` verifies it.
- Use `local` everywhere. Do not create globals. Do not write to `vim.g` except for plugin settings that the plugin documents.
- Module files return a table or a `vim.pack`/setup block; they do not run work at require time beyond configuration.
- Naming: functions and variables `snake_case`; modules and files `kebab-case` (`java-debug.lua`), except where a plugin's own module name requires otherwise.
- Public functions in modules under `lua/` get a LuaLS annotation (`---@param`, `---@return`). Private helpers do not need one.
- Autocommands: always create an augroup with `clear = true`.
- No commented-out code in new or changed files, except the documented off-by-default `require` lines in `lua/plugins/init.lua`. Delete it; git keeps the history. Existing kickstart teaching comments stay until a deliberate cleanup.
- Comments: only where the reason is not obvious (a workaround, a hidden constraint, a plugin quirk). Name the plugin and version when working around a bug.

## 6. Options, LSP, and autocommands

- Global options go in `init.lua` in the options section, not in plugin files.
- LSP servers are configured with `vim.lsp.config(name, { ... })` and enabled with `vim.lsp.enable(name)`, as kickstart does. Do not use `require('lspconfig').<server>.setup` (deprecated style).
- Server-specific settings live in the module that owns the language (for Java, `lua/lang/java.lua`).
- Filetype-specific behavior: use `ftplugin/<ft>.lua` only for buffer-local settings. Anything else goes in a plugin module.

## 7. Keymaps

- Leader is `<Space>`. Local leader is also `<Space>`.
- Every keymap must have `desc`. Every keymap must set `mode` explicitly. Use `{ noremap = true, silent = true }`-equivalent options (`vim.keymap.set` defaults to noremap; pass `silent = true` for commands).
- `runtime.lua` fails if any leader mapping has no description.
- Namespace ownership (new mappings must use the owner's prefix, or the prefix must be added here first):

| Prefix | Owner | Used for |
| --- | --- | --- |
| `<leader><Space>`, `<leader>/`, `<leader>,` | picker (direct keys) | find files, project grep, switch buffer |
| `<leader>f` | picker (find) | recent files, symbols, directories, Java classes, help, keymaps, other pickers |
| `<leader>n` | new | `nj` Java file, `nd` directory, `nf` file |
| `<leader>j` | Java | `jr` resolve import, `jo` organize imports, `jb` build workspace, `jh` server health, Spring Boot and Maven actions |
| `<leader>c` | code | actions, rename, format, refactors not owned by LSP defaults; `co` outline, `cb` pick a breadcrumb part; `]f` and `[f` jump between symbols |
| `<leader>b` | buffers | previous, delete, delete others |
| `<leader>w` | windows | `ws` split below, `wv` split right, `wq` close |
| `<leader>x` | problems | diagnostics list, quickfix and location lists |
| `<leader>g` | git (gitsigns, codediff) | stage, reset, preview, blame line, diff; `]g` and `[g` jump between hunks; `gv` live review of all changes, `gh` file history, `gH` project history |
| `<leader>y` | yank reference | `yr` copies `@path#L1-9` for an agent, `yp` copies `path:1-9` |
| `<leader>s` | search and replace | `sr` project-wide replace, `sw` replace current word |
| `<leader>e` | file tree | toggle |
| `<leader>q` | quit and sessions | `qq` quit all (asks), `qw` save all and quit, `qQ` quit without saving; `qs` restore session for this directory, `ql` restore last |
| `<leader>u` | undo history | `u` finder with diff preview, `U` built-in undo tree in a side window |
| `<leader>r` | HTTP client | send request, environments |
| `<leader>t` | toggles | `th` inlay hints, `tb` blame line, `tw` wrap, `tW` word diff, `tm` markdown rendering |
| `<leader>d` | debug (reserved, deferred) | breakpoints, run, continue, step, stop |
| `<leader>a` | AI (reserved, deferred) | not used until an assistant integration is added |

- Non-leader keys: do not remap Neovim built-ins (`K`, `gr`, `[d`, `]d`, `<C-*>` window keys) unless the change is recorded in `CHANGELOG.md` and the reason is in the commit. Decided exceptions (owner, 2026-12-13): `gd` goes to the LSP definition (back with built-in `<C-o>`), `<S-h>`/`<S-l>` cycle buffers, `<C-s>` saves in normal and insert mode, `<M-j>`/`<M-k>` move lines, `<M-p>` toggles the picker preview, `gs`/`gS` jump with flash (`s` stays free for mini.surround). Neovim's built-in `grr`, `gra`, `grn`, `gri`, `grt` keep their meaning.
- Alt (`<M-*>`) combinations are free for Neovim. This assumes the owner's tmux has no `Alt` bindings; document that assumption in `docs/SETUP.md`.
- There is no `jk` or similar insert-mode escape. Use `<Esc>` or `<C-[>`.
- The table is the scheme in force. `]g`/`[g` jump between hunks; `]c`/`[c` keep their built-in diff-mode meaning.
- Terminal-mode mappings must not swallow `<Esc>` for normal use.

## 8. Plugins

### Adding a plugin
1. Check it is maintained (recent commits, open issues triaged) and does not overlap an existing plugin. If it does, replace one, do not run both unless there is a stated reason.
2. Put it in its own file under `lua/plugins/<name>.lua` (and add its `require` to `lua/plugins/init.lua`), unless it is a dependency of a feature that already has a file, in which case it goes in that file.
3. Declare it with `vim.pack.add { ... }` using the `gh 'owner/repo'` helper from `init.lua`, or a full URL for non-GitHub sources. Declare dependencies explicitly, not implicitly.
4. Configure it immediately after `vim.pack.add` in the same file.
5. Run `scripts/check.sh`. The static test fails if the declaration and `nvim-pack-lock.json` disagree.
6. Measure startup impact: `nvim --headless "+qa" --startuptime /tmp/st.txt` before and after. An increase over 10 ms must be stated in the commit body.
7. Add a CHANGELOG line under `Unreleased` and, if the plugin introduces keymaps, a row in section 7 or its own prefix.

### Updating plugins
- Only when asked, or as a scheduled maintenance commit. Command: `:lua vim.pack.update()`, then review the changes shown.
- The lock file diff goes in its own commit with the list of plugins and new revisions in the body.
- Read the changelogs of updated plugins for breaking changes before committing. Breaking changes need config updates in the same commit.

### Removing a plugin
- Remove the declaration, its configuration, its keymaps, and its CHANGELOG entry mentions in one commit. Remove its lock entry too (run `vim.pack` cleanup, or delete the entry and let the static test confirm).

### Version pinning
- Plugins are pinned by the lock file. Add `version = ...` (a semver range) only when the plugin publishes tags and the range is needed for compatibility. The reason goes in a comment.

### Startup budget
- Baseline (2026-10-19, Neovim 0.12.6, headless, no Java yet): about 122 ms cold start. Target: stay under 150 ms until Java lands. Re-measure after any change that adds eager loading. jdtls must start only for Java buffers, not at launch.

## 9. Java-specific rules (applies once Java support lands)

- Java configuration lives in `lua/lang/java.lua`, with buffer-level startup in `ftplugin/java.lua` if needed.
- No hardcoded JDK or Mason paths. Resolve them from Mason's install path (`vim.fn.stdpath('data') .. '/mason/...'`), `JAVA_HOME`, or the machine-local file (below).
- Machine-local values (JDK path, workspace root, debugger location) go in `lua/local.lua`, which is git-ignored, with a committed example `lua/local.lua.example`. Loading is optional (`pcall(require, 'custom.local')`).
- Workspace directories for jdtls are per project and must not be shared across projects.

## 10. Testing

Four levels. A change is not done until the appropriate levels pass.

| Level | Tool | When it runs | What it proves |
| --- | --- | --- | --- |
| Static | `tests/static.lua` (`nvim -l`, no config loaded) | every `check.sh` | Lua parses; no hardcoded `/home/` or `/Users/` paths; no out-of-scope integrations; no lazy.nvim; plugin declarations match the lock file; required files exist. |
| Startup | `scripts/smoke.sh` | every `check.sh` | Config starts headless in an isolated sandbox with no errors. |
| Runtime | `tests/runtime.lua` (inside a started Neovim) | every `check.sh` | Leader keys are set; `core` and `plugins` are loaded; every leader mapping has a description. |
| Manual | checklist below | when the change touches UI, LSP, debugging, or formatting | The feature works in a real buffer. |

Rules:
- A new feature adds at least one runtime check when it can be checked headless, or a manual checklist entry when it cannot.
- A bug fix adds a regression check when it can be automated. If it cannot, record the manual steps in the commit body.
- Tests must not depend on the network, on the owner's real config, or on timing beyond `vim.wait` with a bounded timeout.
- Tests must be deterministic. Do not assert on plugin-installation log output.

Manual checklist (run before merging UI, LSP, debug, or formatting changes; record the Neovim version and file used):
- [ ] Open a Lua file: diagnostics appear, `K` shows hover, `grn` renames, formatting on save works.
- [ ] Open a Markdown file: no errors in `:messages`.
- [ ] `<leader>sf` opens file search, `<leader>sg` grep works in a git repository.
- [ ] `<leader>hs` and `<leader>hp` work inside a modified git file.
- [ ] `:checkhealth` shows no new errors for the touched area.
- [ ] Java checklist (once Java lands): jdtls attaches to a Maven project, completion works, a unit test runs, a breakpoint hits.

## 11. Documentation

- `CLAUDE.md`: entry point for agents. Keep it short. It points here and to `ARCHITECTURE.md` and lists the commands.
- `docs/CONVENTIONS.md` (this file): the rules. Changed only with a commit that explains the rule change.
- `docs/ARCHITECTURE.md`: how the config is structured and loaded. Updated whenever a file or module is added, moved, or removed.
- `README.md`: install, usage, and how to run the checks. For humans.
- `CHANGELOG.md`: every user-visible change goes under `Unreleased` in the same commit. Format: `### Added`, `### Changed`, `### Fixed`, `### Removed`.
- Documentation must match the code in the same commit. Stale docs are bugs.

## 12. Definition of done

A change is done when all of the following are true:
1. `./scripts/check.sh` passes on the branch.
2. Manual checks from section 10 are done for the affected areas, or the commit says which were not done and why.
3. `CHANGELOG.md` has an entry under `Unreleased` for any user-visible change.
4. `ARCHITECTURE.md`, `README.md`, `CLAUDE.md`, and this file are updated if the change affects them.
5. No unrelated files are in the diff. `git status` and `git diff --stat` were reviewed.
6. No secrets, tokens, or machine-specific paths are in the diff.
7. The commit message follows section 4.

## 13. Security and secrets

- No API keys, tokens, passwords, or private hostnames in any tracked file, including the lock file and tests.
- Credentials for plugins (for example, a GitHub token for a plugin API) come from environment variables read at runtime, never written into the config.
- Before every commit: check the staged diff for secrets (`git diff --cached`), and treat any `.env`, `*.pem`, or `*credentials*` file as a stop sign.
- Do not download and execute scripts from the network inside the config. Mason-managed binaries are the exception, and they are installed through Mason's registry.

## 14. Review checklist

Use this for every change, human or agent-written, before asking for it to be merged:
- [ ] The change does what the commit message says, and nothing else.
- [ ] No new globals, no `vim.g` settings without a reason, no hardcoded paths.
- [ ] Every new keymap has a `desc` and uses an allowed prefix (section 7).
- [ ] Every new plugin has a reason, a config, and a lock entry (section 8).
- [ ] The change is covered by a test or a manual checklist item (section 10).
- [ ] Docs and CHANGELOG are updated (section 11).

## 15. Agent rules

These apply to any AI agent working in this repository, in addition to `CLAUDE.md`:
- Read this file and `ARCHITECTURE.md` before writing code in a new session.
- For a change touching more than one file, state the plan first and wait for approval if the request is ambiguous.
- Run `./scripts/check.sh` before reporting work as done. If it cannot run, say so and say why.
- Report what was verified and what was not. Do not claim a manual check was done unless it was.
- Do not commit or push unless asked. Do not change the plugin lock file except during an update the user asked for.
- Do not copy code from `~/nvim-backups/`. It is reference material only, and it contains out-of-scope integrations.
- Features follow the lifecycle in section 17. The approval gate is mandatory: no implementation before the user approves a design note.

## 16. Versioning

- The configuration is versioned by git tags of the form `v0.<milestone>.0`. Tag when a milestone is complete (for example, `v0.1.0` for a working Java setup). Patch tags are used for fixes.
- Each tag has a CHANGELOG section with the date and the tag name, moved out of `Unreleased`.

## 17. Feature lifecycle, design notes, and decisions

Every feature or refactor goes through the `/feature` skill (`.claude/skills/feature/`):

1. **Discover**: read conventions, architecture, and `docs/decisions/`; check native Neovim 0.12 support before adding a plugin.
2. **Propose**: a design note in chat with goal, 2-3 options (maintenance, overlap, startup cost, keymaps), a recommendation, the change plan, and risks. Implementation does not start until the user approves it.
3. **Implement** on `nvim/<topic>`, smallest change, one module per feature.
4. **Verify**: `./scripts/check.sh`, plus feature checks. State what was and was not verified.
5. **Review**: `/review-nvim` against section 14.
6. **Close**: CHANGELOG, ARCHITECTURE, README updated; `/adr` for any non-obvious choice.

Decision records live in `docs/decisions/` (template there). A plugin chosen or rejected for a stated reason, or a structural choice, gets a record. Records are immutable; a new record supersedes an old one.

Tooling for this lives in `.claude/`: skills (`feature`, `add-plugin`, `review-nvim`, `update-plugins`, `adr`), the `plugin-researcher` agent, and `settings.json` (permission allowlist and denylist, formatting hook, and a hook that blocks commits on `main`). The deny rules in `settings.json` enforce the lock file and backup rules mechanically; do not weaken them without a recorded reason. The `~/.config/nvim` deny rules were removed on 2026-12-14: `~/.config/nvim` is now a symlink to `.config/nvim` in this repo, so they blocked every edit of the config itself.

## Colours

Nothing in this config hard-codes a colour. A colorscheme change must restyle everything. Read colours from the active theme's highlight groups (`Comment`, `Directory`, `DiagnosticWarn`, `GitSignsAdd`, ...) through `lua/util/theme.lua`, derive shades with `theme.shade` and `theme.mix`, and re-apply them from a `ColorScheme` autocmd. Prefer linking to an existing group over setting a colour. `tests/static.lua` fails on six-digit hex colours in Lua code.
