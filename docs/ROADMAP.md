# Roadmap

Product plan for this config: which workflows and features to build, in what order. Maintained through `/design`; implemented through `/feature`. Decided structure and plugin choices live in `docs/decisions/`. Source material: `docs/legacy-workflow-record.md` (design only, no code is taken from the old setup).

Status values: `idea`, `planned`, `in progress`, `done`.

Design confirmed with the owner on 2026-12-13. Each feature still goes through `/feature` with its own design note and approval; plugin choices are researched there, not decided here.

## Principles
- **Functionality first, styling later.** No themes, statusline look, indent guides, or breadcrumb styling until the workflow is right.
- **Small base.** Nothing is added "just in case". The base must make later additions easy.
- **Portable.** A fresh machine must get running quickly. Nothing outside this repo is required (no external theme script, no tmux or terminal configuration). `docs/SETUP.md` lists dependencies and install steps and is kept current. A startup health check warns about missing tools. The editor never installs system packages or toolchains; it only warns.
- **Java focus, general engineering support.** Java tooling installs at first launch. Every other language's tools (server, formatter, linter) install on first opening a file of that type, after one prompt, via Mason. Formats without a server (CSV, `.env`, and similar) get syntax highlighting only.
- **No terminal inside the editor.** The owner uses tmux. No build runner either; the Java server compiles in the background and reports problems.
- **One primary tool per need.** One file tree, one picker. No separate file manager.
- **Keyboard design.** Hybrid style: a few direct keys for the most frequent actions, grouped prefixes for the rest. English layout only. `<Esc>` or `<C-[>` leaves insert mode (no `jk`). `Alt` combinations are free for Neovim (assumes the owner removes `Alt` bindings from tmux; noted in `docs/SETUP.md`). Neovim splits and tmux panes stay separate. The prefix table is in `docs/CONVENTIONS.md` section 7.
- **Java version is not fixed.** The editor chooses a JDK per project (from the project's Maven Java version or `.sdkmanrc`, with a per-machine override), runs the language server on JDK 21 or newer, and never hardcodes a version.

## Feature plan

Ordered by dependency. Each row becomes one `/feature`.

| # | Feature | Workflow it serves | Priority | Keys | Depends on | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Foundation | Base options (4-space indent, persisted undo, no swap, whitespace-insensitive diffs, mouse on); the key scheme from conventions section 7; `docs/SETUP.md`; startup health check for missing tools and toolchains (Java, Maven, Go, Rust, Node, Python, Kotlin, Docker) | must | scheme only | — | planned |
| 2 | File tree | See and move around the project; follows the current file; collapses chains like `src/main/java`; shows hidden and gitignored files; opens when started on a directory; quits with the last window; reveals a directory found by search | must | `<leader>e`; tree keys: up, set root, close, open, new Java file | 1 | planned |
| 3 | Search and pickers | Files, grep, buffers, recent, symbols, problems, directories. One reusable "pick a directory" step shared with feature 7. No preview by default; `<Esc>` always closes; `<C-j>/<C-k>` move, `<C-u>/<C-d>` scroll preview. Hides `.class` files and build or dependency directories (`target`, `build`, `out`, `.gradle`, `node_modules`, `.git`) but shows other hidden files; a toggle shows ignored files | must | `<leader><Space>`, `<leader>/`, `<leader>,`, `<leader>f…`, `<M-p>` preview toggle | 1, 2 | planned |
| 4 | Java language support | Navigate, complete, and refactor Java. IntelliJ-style imports: resolve one-candidate imports instantly, organize imports, hide noisy packages, fixed import order. Per-project JDK choice. Parameter-name inlay hints off. Build workspace | must | `gd`, `grr`, `<leader>jr`, `<leader>jo`, `<leader>jb` | 1, 3 | planned |
| 5 | Completion behavior | Popup while typing, nothing preselected, `<Tab>`/`<S-Tab>` cycle, `<CR>` accepts, signature help, documentation after about 150 ms, snippet jumps, auto-brackets, command-line completion | must | `<Tab>`, `<S-Tab>`, `<CR>`, `<C-n>`/`<C-p>` for snippet jumps | 4 | planned |
| 6 | Editing helpers | Auto-closing brackets, quotes, and tags; surround; move lines; character jump (flash-style); project-wide search and replace; line comments (`gc`, `gcc`; block comments dropped); extra text objects (function, class, block, subword, value) | must | `<M-j>`/`<M-k>`, `<leader>s…` | 1 | planned |
| 7 | New file, directory, Java type | Pick a directory (current context first), name with dot notation, package line derived from the path, cursor placed in the body. Types: class, interface, enum, record, abstract class, annotation, controller, service, component, repository, configuration, JUnit test class. Templates are plain files in the repo | must | `<leader>nj`, `<leader>nd`, `<leader>nf`; `N` in the tree | 2, 3, 4 | planned |
| 8 | Java class and dependency search | Find a class from the project, dependencies, or the JDK and jump to its source; ranked exact then prefix. Implemented through jdtls workspace symbols (it already indexes dependencies and the JDK), so there is no separate index to refresh | must | `<leader>fj` | 3, 4 | planned |
| 9 | Other languages and formats | Server, syntax, and formatter per language, installed on demand. Base set: Java, XML, Lua, shell, Docker, YAML, JSON, TOML, Markdown, SQL, Go, Rust, Python, JavaScript, TypeScript, Kotlin, HTML, CSS, CSV. Format on save on for everything except Java; Java formats by key (google-java-format); a visible toggle. Includes the "add a language" recipe in the docs | must | `<leader>cf` format | 1 | planned |
| 10 | Problems and TODO | Problems list for the project, quickfix and location lists, jump between diagnostics; TODO and FIXME search as a picker query | must | `<leader>x…`, `]d`, `[d` | 3 | planned |
| 11 | Git hunks | Signs, next and previous hunk, stage, reset, preview, blame line, diff view. Commits, branches, and history stay in the terminal | should | `<leader>g…`, `]g`, `[g` | 1 | planned |
| 12 | Folding | Imports and comments folded on open in Java; other folds open; fold gutter | should | `za`, `zR`, `zM` | 4 | planned |
| 13 | Sessions | Save automatically per directory on exit; restore only on a key | should | `<leader>qs`, `<leader>ql` | 1 | planned |
| 14 | Undo history | Browse undo states with a diff preview; check Neovim's native option first | should | `<leader>u` | 1 | planned |
| 15 | Spring Boot | Endpoint list, profiles, properties completion | should | `<leader>j…` | 4, 7 | planned |
| 16 | HTTP client | Send requests from `.http` files in the IntelliJ format, show the response in a split, named environments. Environment files with tokens are git-ignored; a committed example file is provided | should | `<leader>r…` | 1 | planned |
| 17 | Maven | Refresh project, run goals, add dependency; Gradle is supported only through what the Java server does by itself | should | `<leader>j…` | 4 | planned |
| 18 | Refactoring and code generation | Rename with package updates, move class, extract method and variable, generate constructor, getters, and overrides | should | `<leader>c…`, `grn`, `gra` | 4 | planned |
| 19 | Navigation extras | Implementation, type and call hierarchy, usages list, go to test | should | `gr…`, `<leader>j…` | 4 | planned |
| 20 | Java server health | Which JDK, which project, loading or ready, indexing; also shown as statusline content when styling is done | should | `<leader>jh` | 4 | planned |
| 21 | Markdown browser preview | Preview Markdown in a browser; in-buffer rendering waits for the styling phase | later | `<leader>cp` | 9 | planned |

## Deferred on purpose
- **Debugging and testing** (run, debug, test results). Complex; planned as a separate effort later. The Java plugin choice in feature 4 must not make them harder to add.
- **AI assistant integration.** Removed entirely for now; the base should make it easy to add later (`<leader>a` is reserved).
- **Styling:** themes (all of them), statusline look, indent guides, breadcrumb, window-bar styling, transparency, separator characters, in-buffer Markdown rendering, tree columns, theme sync with the terminal (optional hook later).

## Dropped
File manager (Yazi), a second picker, the disabled Telescope copies of the New flow, the duplicate "find class/file" key, the separate comment plugin (line comments are built in; block comments are dropped), the `Template` command plugin and the broken template links, the buffer tab bar, the ten themes, the tree columns, Claude Code integration, an in-editor terminal and build runner, `langmap` (English only), a `jk` escape.

## Still to check during implementation
- Java target versions for the owner's projects (not a rule; the per-project JDK design must handle any version).
- Native Neovim 0.12 options before adding a plugin: undo tree, commenting, completion, LSP defaults.
- The Java plugin choice (`nvim-java` as in the old setup versus `nvim-jdtls`, as the `CLAUDE.md` open item says) is a feature 4 decision, researched by `plugin-researcher`.
- Plugin updates and plugin choices for every feature go through `/feature` and, for non-obvious ones, `/adr`.


## Implementation notes (autonomous run)

- Feature 16: kulala.nvim requires a license token for its closed-source core, so the HTTP client is native (`lua/http`, curl only).
- Feature 17: no Maven wrapper in the editor; goals run in tmux. The editor only refreshes the jdtls project (`<leader>jp`).
- Not verified live: jdtls extract variable/method in a headless run (no code action was offered for a literal in the test project); generate, restart, refresh and health were exercised.
