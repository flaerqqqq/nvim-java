# Changelog

## Unreleased

### Added
- Project started from kickstart.nvim (Neovim 0.12, `vim.pack`).
- `/design` skill and `docs/ROADMAP.md`: interactive UI/UX and workflow planning that records which features and keybindings to build before `/feature`.
- `docs/ROADMAP.md`: confirmed principles, 21-feature ordered plan, deferred and dropped items.
- `docs/CONVENTIONS.md` section 7: target keymap prefix table and decided built-in exceptions (`gd`, `<S-h>`/`<S-l>`, `<C-s>`, `<M-*>`). Existing mappings change when the matching roadmap features land.
- `docs/legacy-workflow-record.md`: design and workflow record of the previous configuration, with a draft keep/drop/redesign/missing proposal for discussion.
- `scripts/smoke.sh`: headless startup check in an isolated sandbox.
- `README.md`, `CLAUDE.md` (agent instructions), `docs/ARCHITECTURE.md`.
- `docs/CONVENTIONS.md`: project rulebook (scope, layout, git, Lua style, keymap ownership, plugin policy, testing, definition of done, security, agent rules, versioning).
- `scripts/run.sh`: open this config by hand with its own data dirs in `~/.local/share/nvim-java-dev`, separate from the stable setup.
- `scripts/check.sh`: single entry point running stylua, static tests, and runtime tests.
- `tests/static.lua`: syntax, forbidden paths and integrations, lock file sync, required files.
- `tests/runtime.lua`: leader keys, core modules loaded, every leader mapping has a description.

- `.claude/` agent tooling: skills (`feature`, `add-plugin`, `review-nvim`, `update-plugins`, `adr`), `plugin-researcher` agent, format and commit-guard hooks, permission allowlist and denylist.
- `docs/decisions/` with a template and ADR 0001 (modular structure, migration pending).
- `docs/CONVENTIONS.md` section 17: feature lifecycle with a mandatory design-approval gate.

### Changed (completion behaviour)
- Keys: `Tab`/`S-Tab` move through the menu, then through snippet fields, then are a plain Tab; `C-n`/`C-p` are next and previous item again (they were snippet jumps); `<CR>` accepts only a picked item.
- Snippets: `friendly-snippets` is installed (Java `sout`, `psvm`, test and Javadoc templates, and more); they rank below language-server results.
- Java: static members of JUnit and AssertJ assertions, Mockito, `Collectors` and MockMvc are offered without importing the class first, and method arguments are filled with likely local names (`favoriteStaticMembers`, `guessMethodArguments`).
- Each menu row ends with a dim source tag (LSP, Path, Snippets, Buffer).

### Changed (undo history)
- `<leader>u` opens the undo history in the finder with a diff preview of each change (`<CR>` goes back to that state). The built-in side-window undo tree and its key are removed.

### Changed (key hint popup)
- The key hint popup (which-key) is a borderless panel in the same shades as the finder, completion menu and explorer: keys in the accent colour, groups bold, separators dim. Colours come from the theme.

### Fixed (startup focus in a real terminal)
- The cursor stayed in the tree after `nvim .` in a real terminal (the headless test had passed). The check is now "started on one folder, within the first seconds"; verified in a pseudo-terminal.

### Changed (startup focus)
- Starting Neovim on a folder (`nvim .`) opens the file tree but leaves the cursor in the main editor window, so key maps work straight away. `<leader>e` still focuses the tree when you open it yourself.

### Changed (tree cursor)
- In the file tree the cursor is a thin bar in the theme's accent colour at the left edge of the row instead of a block on the name. It is restored when you leave the tree.

### Fixed (tree selection edge)
- The one-cell band beside the file tree is now the editor's colour instead of the tree's. In the tree's colour it sat just right of the selected row's highlight and looked like the last character of the row was not selected.

### Fixed (Java keys in build files)
- `<leader>jp` (refresh project), `<leader>jb` (build workspace) and the other Java keys now exist in `pom.xml`, `build.gradle(.kts)` and `settings.gradle(.kts)`, not only in Java files. The Java server attaches to these files too.

### Removed (duplicate finder keys)
- `<leader>ff` (the same as `<leader><Space>`) and `<leader>fn` (find files in the Neovim config folder) are gone. `<leader><Space>` is the only key for finding files.

### Added (outline and breadcrumb)
- `<leader>co` toggles a symbol outline on the right (`aerial.nvim`: classes, interfaces, enums, constructors, methods, fields; no locals). `]f` and `[f` jump to the next and previous symbol. (`]s` and `[s` stay Neovim's spell jumps.)
- The window bar shows the file path followed by the class and method the cursor is in (`dropbar.nvim`), shortened from the left in narrow windows; hidden in the tree, finders, the outline, help and quickfix. `<leader>cb` picks a part of it to jump to or browse. Colours follow the theme.

### Added (autosave)
- Modified files are saved when you leave insert mode, switch buffer or window, or the editor loses focus (`core/autosave.lua`). Autosave never formats, skips unnamed, read-only, large, outside-project files, commit messages and rebase files, and never overwrites a file that changed on disk since it was read or written. A failed save shows a warning. `<leader>ta` toggles it.

### Fixed (jdtls client command error on Neovim 0.13)
- `LSP[jdtls]: SERVER_REQUEST_HANDLER_ERROR ... either a result or an error must be sent` came from nvim-jdtls' `workspace/executeClientCommand` handler, which answers nothing for commands that return no value; Neovim 0.13 rejects that. `lang/java.lua` installs a handler that answers `null` (or an error) before nvim-jdtls loads, so nvim-jdtls keeps ours.

### Added (quit keys)
- `<leader>qq` quits Neovim completely and asks about each unsaved file, `<leader>qw` saves everything and quits, `<leader>qQ` quits and discards unsaved changes. `:q` alone only closes a window, and with a modified buffer and the tree open it could leave Neovim running.

### Fixed (new file flow starts in insert mode)
- After picking the folder for a new file, the next chooser (Java file type) opened in normal mode, so you had to press `i`. The step after the directory finder now waits for the finder to finish closing.

### Changed (completion look)
- The completion menu, its documentation window and the signature help are borderless panels in the same shades as the finder and the explorer: soft selected row, matched letters in the accent colour, dim details. Colours come from the theme (`util/finder_style.lua`).

### Changed (finder title, quiet Spring start)
- The finder's title (`Files`, `Grep`, ...) is centred in the prompt bar.
- The Spring plugin is set up only when the Spring tools are installed. Without them it warned on every start ("Spring Boot LS is not installed") with a hit-enter prompt. After the install offer succeeds, the plugin is set up so `<leader>jR` loads the tools.
- Removed the `Edit`/`Write(~/.config/nvim/**)` deny rules from `.claude/settings.json`: `~/.config/nvim` is a symlink to this repo's config, so they blocked all config edits.

### Changed (snacks picker replaces Telescope)
- All finders now run on `snacks.picker` (ADR 0007): files, text search, buffers, recent files, symbols, problems, directories, help, keymaps, commands, LSP lists, and `vim.ui.select`. Keys are unchanged; `<a-i>` shows ignored files and build output, `<a-p>` toggles the preview, `<a-h>` shows hidden files.
- Removed telescope.nvim, telescope-ui-select.nvim and telescope-fzf-native.nvim (plenary.nvim stays for neo-tree). Long paths shorten in the middle (`src/…/acme/app`) and paths outside the working directory start at their project's name.
- `plugins/indent.lua` became `plugins/snacks.lua` and `plugins/telescope.lua` became `plugins/finder.lua`.

### Fixed (Neovim 0.15 readiness)
- `core/compat.lua` points `vim.F.if_nil` at `vim.nonnil` on Neovim versions that have it. The old name is deprecated and removed in 0.15, and plenary.nvim and telescope-ui-select.nvim (code actions and every other `vim.ui.select` menu) still call it with no upstream fix.

### Changed (paths start at the project)
- Finder paths outside the working directory, and the project row of the directory finder, now start at the project's name (`gym-app/../controller`) instead of `~`. Outside any git project they still start at `~`.

### Changed (gradual path shortening)
- A path that does not fit now loses its middle folders only as far as needed and keeps as many of the last folders as fit (`~/../java/com/gym/controller`), instead of jumping straight to `~/../controller`.

### Fixed (finder width fallback)
- Rows built before the finder window exists (the directory finder) were measured against a fixed 60 columns; they now use the real dropdown width.

### Changed (current location row)
- The first row of the directory finder no longer starts with a `. ` marker; it shows the real location (`~/dev/projects/app` for the project folder itself, a relative path inside it).

### Changed (finder path width)
- A finder row shows the whole folder path when it fits the results window (window width minus the file name and the row's icon and bar), and shortens it only when it does not: first and last folder (`src/../acme`), then only the first (`src/..`). The directory finder works the same way. Outside paths start from `~`.

### Fixed (finder paths outside the project)
- Files outside the working directory showed as `/home/../`; they now show `~/../last-folder/`.

### Changed (finder paths)
- Finder rows show the folder after the file name, dim, keeping only the first folder: `App.java  src/../` instead of the full path. The directory finder shows the first and last folder (`src/../app`) while still matching on the whole path.

### Changed (finder look)
- Telescope finders are restyled in `util/finder_style.lua`: no drawn border (the box is a shade of the theme, like the explorer), a lighter prompt bar with a search glyph, a thin `▏` accent bar and soft background on the selected row, file name first with the folder dim after it, matched letters in the accent colour. File, buffer and symbol finders are a compact centered dropdown; text search, references and problems show the preview beside the results. All colours come from the active theme. The hairline-border workaround for Telescope in `util/border.lua` is gone.

### Changed (markdown cursor line)
- The cursor line stays rendered in Markdown; only insert mode and `<leader>tm` show raw text.

### Changed (dimmed icons)
- Dotfiles and git-ignored entries in the tree now dim their icon as well as their name.

### Added (working next to a coding agent)
- Files changed on disk reload automatically on focus, buffer switch and idle (`autoread`), with a notice; buffers with unsaved edits are never overwritten.
- `codediff.nvim`: `<leader>gv` live review of all changes with hunk staging and conflict resolution, `<leader>gh` file history, `<leader>gH` project history. Chosen over `diffview.nvim`, which has had no commits since August 2024.
- `nvim-bqf`: previewing quickfix window.
- `<leader>yr` copies `@path#Lstart-end` (for the agent), `<leader>yp` copies `path:start-end`; both work in visual mode.
- `nvim path/File.java:42:7` (and `:e path:42`) opens the file at that line and column.

### Changed (tree colours)
- Folder icons and folder names share one colour (the theme's `Directory` colour): `src`/`main` rows are bold, `test` rows a lighter tone of the same hue. File and folder names no longer take git colours (the dot shows git state); dotfiles and git-ignored names are dim.

### Added (markdown rendering)
- `render-markdown.nvim`: headings, code blocks, bullets, checkboxes, quotes, callouts and tables are drawn in the buffer for Markdown files. Insert mode shows raw text; `<leader>tm` toggles it. Wide tables wrap their cells to fit the window. Backgrounds are a faint tint of the active theme.
- `util/theme.lua`: colours are read from the active colorscheme (`theme.fg`, `theme.bg`, `theme.shade`, `theme.mix`). Hard-coded colours were removed from the tree and border modules, and `tests/static.lua` now fails on six-digit hex colours (CONVENTIONS, "Colours").

### Changed (split lines)
- Window separators are a one-cell band in the tree's darker shade with no line characters (the one-eighth bar sat off-centre and looked attached to the explorer). Junctions where splits meet are blank too.

### Added (version guard)
- `init.lua` stops with a clear message on Neovim older than 0.12 (the system 0.11 failed on `winborder` with `E474`).

### Changed (window keys)
- `<leader>ws` split below, `<leader>wv` split right, `<leader>wq` close (replacing `w-`, `w|`, `wd`).

### Changed (directory finder)
- After `<leader>fd` picks a directory, the tree reveals it and expands it so its contents are visible (the same applies to the directory picked for `<leader>nj`/`<leader>nd`).

### Changed (wrapping)
- Wrapping is off by default (`sidescrolloff = 8`). Markdown, text, and help buffers soft-wrap at word boundaries and move by display line with `j`/`k` (counts keep their meaning); git commit messages hard-wrap at 72. `<leader>tw` toggles wrapping in the current window; gitsigns' word diff moved to `<leader>tW`.

### Changed (tree look)
- Cursor row: soft bar with a yellow accent bar on its left edge and bold text. The file open in the editor carries a `◆` mark; unsaved files carry a hollow `○`.
- Folders share one muted colour (`src`/`main` green, `test` yellow); file icons keep their per-type colours.
- Git status and diagnostics are coloured dots instead of letters.
- The tree's text fades by about 30% while the cursor is in an editor window.
- Indent steps are 2 cells wide.

### Changed (tree filter)
- The tree's filter and prompt popups are a soft bar in the panel's tone with an invisible border and a dim title, so they blend in instead of standing out.

### Changed (command line)
- `cmdheight = 0`: the command line row is gone while unused and appears when you type `:` or a message needs it. Revert with `vim.o.cmdheight = 1` in `core/options.lua`.

### Changed (hairline borders)
- Floating windows (completion and docs, hover, diagnostics, which-key, Mason, tree popups) use one-eighth-block borders in a quiet grey through `winborder` and `util/border.lua`. Without a Nerd Font they fall back to the plain single-line border. Telescope finders keep their own default borders.

### Fixed (indent guides)
- Normal indent guides were still the default thick `│`; only the current-scope guide was a hairline, so lines looked thick and thin by turns. The character is now set where snacks reads it (`indent.indent.char`). Ordinary guides use the dim `Whitespace` colour and the current block the brighter `LineNr`, so the current block never looks like a gap.

### Changed (left gutter)
- The gutter has the editor's background (gruvbox's lighter one is removed), is one cell wide, and carries git change marks only: diagnostics no longer put signs there (underlines and end-of-line text remain).

### Changed (hairlines)
- Git change marks in the sign column are one-eighth-block bars (`▏` for every kind; the colour tells them apart) instead of `+`/`~`/`_`; indent guides and the scope guide use the same hairline character.

### Changed (status bar)
- One global status bar across the bottom (`laststatus = 3`); no window, including the file tree, has a bar row of its own.

### Added (tree polish)
- `lua/util/tree.lua`: a darker panel background and soft cursor bar; the root row shows the project name with the git branch; dotfiles and git-ignored paths are dim (merged package rows keep one colour); folders first with case-insensitive natural sorting; opened files highlighted.
- Tree keys: `y` copy name or path, `O` open with the system app, `s`/`v` split, `Z` collapse all, plus neo-tree's `P` preview and `?` help. `d` moves to the system trash (`trash-put`, `trash` or `gio trash`) after a confirmation, and says so when it has to delete permanently.

### Changed (tree style)
- Folders use a hollow glyph when closed and an open-folder glyph when open, coloured per folder name (`.git`, `docs`, `test`, ...); files get per-type icons and colours from mini.icons. Chevrons are the small octicon chevrons (U+F460, U+F47C) in dim grey. Columns: name, diagnostics, git status, unsaved dot (no size or time).

### Changed (file tree back to neo-tree)
- neo-tree is the file tree again because snacks cannot merge single-child folders: `src/main/java/com/acme/app` shows as one row and opens or closes at once. It is restyled: no guide lines, chevrons for open and closed, mini.icons glyphs, no top bar. snacks.nvim stays only for indent guides.

### Changed (explorer and fold polish)
- No fold column (the digit strip); folding keys still work. The current-scope indent guide is grey, not orange. Explorer folders have a chevron showing open or closed.

### Changed (UI pass, Lombok)
- Colorscheme is gruvbox dark hard (opaque), replacing kanagawa.
- Icons are on by default (mini.icons); a Nerd Font is now a documented requirement. `nerd_font = false` in `lua/local.lua` turns them off.
- The explorer has no filter box at the top and no tree guide lines.
- Lombok works: `lang/java_lombok.lua` downloads a pinned, checksum-verified Lombok jar (1.18.48) on first Java use and jdtls starts with it as a Java agent. `<leader>jh` shows whether it is loaded.

### Changed (explorer and lines)
- The file tree is now the snacks.nvim explorer (ADR 0006); neo-tree and nui.nvim are removed. `<leader>e` toggles it, `N` creates a Java file, hidden and ignored files are shown, and it opens when Neovim starts on a directory. `src/main/java` chains are no longer collapsed.
- Indent guides with scope highlighting through snacks.indent.
- Vertical window separators use a one-eighth block so they are a hairline instead of a double-width line.

### Changed (colorscheme)
- tokyonight replaced by kanagawa (`kanagawa-wave`; `kanagawa-dragon` and `kanagawa-lotus` are one word away in `plugins/colorscheme.lua`).

### Added (Markdown preview)
- markdown-preview.nvim: `<leader>cp` toggles a live browser preview in Markdown buffers. The one-time `npm install` runs from the `PackChanged` hook in `core/pack.lua` and needs node and npm.

### Added (Spring Boot)
- `lang/spring.lua` with spring-boot.nvim: in a Spring Boot project (detected from the pom or Gradle files) the editor asks once to install the VMware Spring tools through Mason, then jdtls loads their bundles and the Spring language server starts (property completion, bean and endpoint search). `<leader>jS` lists beans, endpoints and annotations. Verified against a live project: both servers attach and five bundles load.

### Added (Java tools, HTTP client)
- `lang/java_keys.lua`: `<leader>jp` refresh project, `<leader>jR` restart server, `<leader>jh` server health popup (JDK, runtimes, project target), `<leader>cv`/`cV`/`cK`/`cm` extract variable/constant/method, `<leader>cg` generate (constructor, toString, overrides), `<leader>jt`/`jT` type hierarchy, `<leader>jc`/`jC` call hierarchy, `<leader>jg` jump between a class and its test. Maven goals are not wrapped: they run in tmux.
- `http/` and `plugins/http.lua`: a small IntelliJ-format `.http` client on curl (`<leader>rr` run, `<leader>re` environment, `<leader>rc` close). Supports `###`, `# @name`, `@var = value`, `{{var}}`, `$uuid`, `$timestamp`, `http-client.env.json` with `$shared` and a private env file. No response handlers or scripts. Kulala was rejected: its core is closed-source and needs a license token.

### Added (sessions and undo history)
- persistence.nvim: a session is saved per directory on exit; `<leader>qs` restores it, `<leader>ql` restores the last one. Never restores automatically.
- `<leader>u` opens Neovim's built-in undo tree (no plugin).

### Added (folding)
- `core/folding.lua`: folds start open with a no fold column; treesitter folds by default, LSP folds when the server provides them. Java imports and comments are folded on open (verified against a live jdtls).

### Changed (git hunks)
- Hunk actions moved from `<leader>h*` to `<leader>g*` (stage, reset, preview, blame, diff, quickfix); `]g`/`[g` jump between hunks; `]c`/`[c` keep their built-in diff-mode meaning.

### Added (problems)
- `<leader>xx` project diagnostics to quickfix, `<leader>xb` buffer diagnostics to the location list, `<leader>xq`/`<leader>xl` toggle the lists, `<leader>xt` TODO/FIXME picker, `]t`/`[t` jump between TODO comments. `<leader>q` (kickstart's loclist key) is freed for sessions.

### Added (other languages)
- `lang/tools.lua`: language tools install on demand. Opening a file of a configured type asks once, installs the Mason packages, enables the servers, and attaches to the open buffer. Covers Lua, shell, Docker, YAML, JSON, TOML, Markdown, SQL, XML, Go, Rust, Python, JavaScript/TypeScript, HTML, CSS, Kotlin; CSV gets syntax only. Headless sessions never prompt.
- Format on save is on for every language except Java; `<leader>tf` toggles it; Java formats with `<leader>cf`. Formatters come from the same table.

### Removed
- mason-tool-installer (nothing installs at startup except Java's server).

### Added (Java class search)
- `<leader>fj` (Java buffers) finds classes, interfaces, and enums across the project, dependencies, and the JDK through jdtls workspace symbols; no separate index and no `unzip` dependency.

### Added (New file flow)
- `<leader>nj` new Java file, `<leader>nd` new directory, `<leader>nf` new file, each through the shared directory picker (context directory first). Dot notation creates sub-packages; the `package` line comes from the path under `src/main/java` or `src/test/java`; the cursor lands inside the type body. `N` in the tree does the same for the selected directory.
- Twelve plain template files in `templates/java/`: class, interface, enum, record, abstract class, annotation, controller, service, component, repository, configuration, JUnit test.

### Added (editing helpers)
- mini.pairs, nvim-ts-autotag, flash.nvim (`gs` jump, `gS` treesitter select), grug-far.nvim (`<leader>sr`, `<leader>sw`), nvim-treesitter-textobjects queries; text objects `af/if` function (Java `if` is the body), `ac/ic` class, `aB/iB` block, `as/is` sub-word. Java and XML parsers installed at start.

### Changed (completion)
- Completion behaviour per the roadmap: nothing preselected, `<Tab>`/`<S-Tab>` cycle, `<CR>` accepts, `<C-n>`/`<C-p>` jump snippet placeholders, docs after 150 ms, buffer words as a low-priority source, command-line completion with `<A-Space>`.

### Added (Java language support)
- `lang/java.lua`: nvim-jdtls with per-project JDK selection (Maven `java.version`/`release`, `.sdkmanrc`, `.java-version`, Gradle toolchain) and JDK discovery (`JAVA_HOME`, SDKMAN, `/usr/lib/jvm`, `lua/local.lua` override). Keys: `<leader>jr` resolve import (instant when one candidate), `<leader>jo` organize imports, `<leader>jb` build workspace. Noisy packages hidden, import order `java, javax, com, org`, parameter-name hints off.
- `lang/java_server.lua`: installs jdtls 1.64.0 from Eclipse milestones with checksum at first launch (ADR 0005; Mason's package points at a deleted snapshot).
- `lua/local.lua.example` for machine-local JDK paths (`lua/local.lua` is git-ignored).

### Added (pickers)
- Telescope pickers on the roadmap key scheme: `<leader><Space>` files, `<leader>/` grep, `<leader>,` buffers, `<leader>f*` for recent, symbols, problems, directories, words, help, keymaps, commands, config files. No preview by default (`<M-p>` toggles), `<Esc>` closes in one press, `<M-i>` toggles ignored files.
- `lua/util/picker.lua`: ignore rules (`*.class`, `target`, `build`, `out`, `.gradle`, `node_modules`, `.git`; `.github` and `.env` stay visible) and a reusable directory picker for the New file flow.
- `gd` goes to the LSP definition (decided exception, conventions section 7).

### Changed (pickers)
- Format key moved from `<leader>f` to `<leader>cf`; the `<leader>s*` Telescope keys and kickstart's `<leader><leader>` are gone.

### Added (file tree)
- neo-tree 3.x as the single file tree on `<leader>e`: follows the current file, collapses `src/main/java` chains, shows hidden and ignored files, opens when started on a directory. ADRs 0002 to 0004 record the plugin choices for the roadmap.

### Added (foundation)
- Base options: four-space indent, no swap files, whitespace-insensitive diffs.
- Keys: `<S-h>`/`<S-l>` buffers, `<leader>b*` buffers, `<leader>w*` windows, `<C-arrows>` resize, `<C-s>` save, `<M-j>`/`<M-k>` move lines, visual-mode window keys.
- `docs/SETUP.md` and `lua/core/health.lua` (`:checkhealth core`, one-time startup warning for missing required tools).

### Changed
- Migrated to the modular layout from ADR 0001: thin `init.lua`, `lua/core/`, `lua/plugins/` (explicit load order in `lua/plugins/init.lua`), `lua/lang/`, `lua/util/`. Behavior unchanged: keymaps, plugins, autocommands and options are identical before and after. `lua/custom/` and `lua/kickstart/` removed; optional modules moved to `lua/plugins/`, off by default; `kickstart/health.lua` deleted.
- `tests/static.lua` scans all of `lua/` and ignores plugin modules that are not required; `tests/runtime.lua` checks `core`, `plugins`, `util` are loaded.
- `docs/CONVENTIONS.md`: testing section says four levels (matches its table).
- `nvim-pack-lock.json` is tracked in git (removed from `.gitignore`).
