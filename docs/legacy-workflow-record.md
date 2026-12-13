# Legacy configuration: workflow record

Status: discussed on 2026-12-13. Decisions are recorded in `docs/ROADMAP.md`; this file stays as the historical record and its proposal section is superseded.

Source: the previous configuration in `~/.config/nvim` (LazyVim-based). This record covers only what was written personally: plugin specs, options, keymaps, and helper modules. LazyVim's own defaults are excluded on purpose, which means the daily workflow may rely on keys that are not listed here (see "Open questions").

This document records design and workflow only. No code or settings are to be copied from the old configuration. Everything is rebuilt through `/feature`.

## Part 1. State record

### 1.1 Overall character
- Keyboard-first, `<Space>` leader, single global statusline, no tabs or buffer bar.
- Minimal chrome: transparent backgrounds so the terminal theme shows through, thin separators, almost nothing in the statusline.
- Heavy investment in an IntelliJ-like Java workflow: class and dependency search, import handling, file creation from templates, package-aware navigation.
- Several tools are glued together: file tree and file manager, a picker, an AI assistant side panel, and an external theme switcher shared with the terminal and tmux.
- Git UI is deliberately absent. Every LazyVim git mapping was removed, so git work is done outside the editor (terminal or another tool). Branch name is the only git info shown.

### 1.2 Workflows

**Finding things**

| Need | How it worked | Key |
| --- | --- | --- |
| Find a file | Picker, hidden files included, filename shown first | `<leader>ff` (also `<leader>fn`, labelled "Find Class/File", identical behavior) |
| Search text in project | Live grep, hidden files included | `<leader>fg` |
| Recent files, open buffers | Pickers | `<leader>fr`, `<leader>fb` |
| Diagnostics | Picker | `<leader>fp` |
| Outline of current file | LSP symbols picker | `<leader>fs` |
| Find a directory, then reveal it in the tree and expand it | Directory picker (via `fd`) jumps the tree | `<leader>fd` |
| Find a class from a dependency or the JDK, then jump to its source | Class picker over a prebuilt index, results ranked by exact then prefix name match | `<leader>fj` |

Picker feel: no preview pane by default, `Ctrl-j/k` move, `Ctrl-u/d` scroll preview, `Esc` closes (it never drops to a normal mode), `Enter` confirms in both modes. Smart-case, fuzzy, filename and cwd bonus, no frecency.

**Browsing the project**
- Tree on the left (width 45), toggled with `<leader>e`. Follows the current file, collapses single-child directory chains (`src/main/java/...` shows as one line), watches the filesystem, shows hidden and gitignored files, auto-opens when Neovim starts on a directory, quits with the last window.
- Tree keys: `Backspace` up a level, `.` set root, `h` close node, `l` open, `N` new Java file in the selected directory.
- A floating file manager (Yazi) on `<leader>y` for bulk file operations. Directories do not open in it automatically.
- Path breadcrumb in the window bar (path only, no symbols), shortening from the left when the window is narrow.

**Creating things (the "New" family, a core workflow)**
- `<leader>nj` new Java file, `<leader>nd` new directory, `<leader>nf` new empty file.
- All three start with a directory picker that offers the current context first (the tree node if the tree is focused, otherwise the current file's directory), then every other directory.
- New Java file flow: choose directory, choose type (class, interface, enum, record, abstract class, annotation), type a name. Dot notation creates subpackages and folders (`dto.request.UserDto`). The `package` line is derived from the `src/main/java` or `src/test/java` path. The file opens with the cursor inside the body.
- New directory flow: dot notation becomes slashes (package-style), a leading dot keeps hidden folders like `.github`. The tree then reveals it.
- Spring-style templates (component, controller, service) were started but are broken links with no content and are not offered in the type list.

**Writing Java**
- Language server and its extras (build, test, debug) come from one Java plugin. Personal keys for tests and debugging do not exist; only the workspace build has one.
- `<leader>ri` resolve a missing import: applies instantly when only one candidate exists, otherwise asks. `<leader>oi` organize imports for the file.
- `<leader>jb` build the whole workspace.
- Completion tuned to feel like IntelliJ: noisy packages hidden (AWT, `com.sun`, `jdk`, GraalVM, shaded micrometer), import order `java`, `javax`, `com`, `org`. Parameter name inlay hints are turned off because they were buggy.
- When the language server reports ready, a background job indexes the project classpath jars and the JDK `src.zip`, with a notification at start and finish. It needs `unzip` and `JAVA_HOME`.
- Imports and comments are folded automatically in Java files; folds come from LSP first, indentation as fallback; all other folds start open; a one-column fold gutter.
- Java indentation tweaked for continuation lines and lambdas (C-indent options), four spaces everywhere.

**Completion**
- Popup appears while typing and on trigger characters, nothing preselected, `Tab`/`Shift-Tab` select next and previous, `Enter` accepts, `Ctrl-n/p` move through snippet placeholders. Auto-brackets on accept. Documentation pops up after 150 ms. Signature help is on. Ghost text is off.
- Sources in order: LSP, path, snippets, buffer (buffer words need 3 characters, capped at 4 items). One typo allowed in fuzzy matching. Icons per kind, rounded borders. Command-line completion is enabled, with `Alt-Space` to force the menu.

**Editing**
- Comments: `gcc` line, `gbc` block, `gc`/`gb` as operators.
- Text objects: function (`af`/`if`), class (`ac`/`ic`), block/conditional/loop (`B`), subword (`as`/`is`), assignment value (`il`), plus the standard around/inside set with a 500-line search window.
- Undo history persisted across sessions, no swap files, tabs are 4 spaces.
- Diffs ignore all whitespace, use patience and line matching, and show indent-heuristic hunks.
- Visible whitespace: trailing spaces and non-breaking spaces; tabs shown blank.
- Over SSH the clipboard goes through the terminal (OSC 52) for copy; paste reads the unnamed register instead of asking the terminal.
- Format on save is off by default.
- Thin indent guides with a highlighted current scope, hidden in tool windows.

**AI assistant (Claude Code panel)**
- `<leader>ac` toggle, `af` focus, `ar` resume, `aC` continue, `am` pick model.
- `ab` add current buffer, `as` send the visual selection (or add the file under the cursor when in a tree).
- `aa` accept and `ad` deny a proposed diff.
- Window navigation with `Ctrl-h/j/k/l` also works from visual mode so a selection can be made and then focus moved to the assistant without losing the selection.

**Look and theme**
- Ten themes (kanagawa dragon and wave, kanso ink, mist, zen, gruvbox dark and hard, ayu mirage, atom one dark, github dark), all transparent.
- One external `theme` command switches the terminal, tmux, fzf, another tool, and Neovim together. Neovim also picks up a change on focus. `<leader>uC` opens a picker to choose a theme for Neovim only and remembers it.
- Statusline: mode, file name, branch, cursor position. Nothing else (no diagnostics, no LSP name, no encoding). Middle transparent.
- Window bar breadcrumb as above. Thin vertical split lines, dashed horizontal ones.

**Languages beyond Java**
- Enabled language extras: Docker, JSON, Markdown, Terraform, TOML, YAML. Also the dot-file extra and inline color highlighting.
- Parser list: bash, c, html, java, javascript, json, lua, markdown, python, regex, tsx, typescript, vim, yaml, xml.

### 1.3 Dead, duplicated, or broken in the old setup
- A Telescope-based version of the whole "New" family and directory finder is kept but disabled; the picker replaced it.
- `<leader>fn` and `<leader>ff` do the same thing.
- The plugin enabling bottom-line buffer tabs is explicitly disabled.
- A separate comment plugin is installed although Neovim now has line comments built in (`gc`, `gcc`). Only the block-comment keys (`gb`, `gbc`) would be lost.
- Three Java templates and a Java filetype file are links to files that no longer exist.
- The `Template` command plugin is installed but unused by the personal workflow (the custom flow replaced it).
- The class picker index is built once per session and never refreshed, and it ignores source jars of the project itself.
- Autocommand file is empty.

## Part 2. Draft proposal (for discussion)

Judged from a design view only. "Keep" means keep the behavior; the new implementation follows `docs/CONVENTIONS.md`, including its keymap prefixes.

### Keep as designed
1. IntelliJ-style import handling: resolve one-candidate imports instantly, organize file imports on demand, hide noisy packages, a fixed import order.
2. Directory-first "New" flow with dot notation for packages and a package line derived from the path. This is the strongest personal workflow.
3. Java class and dependency search with ranked results.
4. Completion behavior: popup on typing, nothing preselected, `Tab` cycling, `Enter` accepts, signature help, docs after a short delay.
5. Folding imports and comments in Java.
6. Quiet, transparent look with a minimal statusline and path breadcrumb.
7. Tree that follows the current file and collapses single-child directory chains.
8. Whitespace-insensitive diffs, persisted undo, no swap files, 4-space indent, `Esc` always closing pickers.
9. Selection-preserving `Ctrl-hjkl` in visual mode.
10. Thin indent guides with current scope highlight.
11. AI side panel with send-selection and diff accept/deny, if the assistant stays in scope (see questions).

### Keep the idea, design it differently
1. **Key namespace.** Old: `<leader>f` find, `<leader>n` new, `<leader>a` AI, `<leader>r`/`<leader>o` single-letter actions. New conventions already use `<leader>s` for search and `<leader>f` for formatting. Decide one scheme. Suggested: `s` search (kept), `n` new, `j` Java (move `ri`, `oi`, `jb`, class search here), `a` AI, `f` formatting.
2. **Directory picker.** Today the same directory list is rebuilt three times with different actions. Design it as one reusable "pick a directory" step shared by all New actions and "find directory".
3. **Tree plus file manager.** Two tools cover overlapping needs. Pick one primary: a sidebar for orientation, and one floating manager for file operations, or only one of them.
4. **Class search.** Expose it as part of the main search family, show its progress in the statusline instead of two notifications, and refresh it when dependencies change.
5. **Statusline.** Add what the old one lacked and a Java workflow needs: diagnostics count, the LSP or jdtls status (loading, ready), and a build/test indicator.
6. **Theme sync.** Keep one persistent choice, but decide who owns it: the terminal switcher or Neovim. Reduce to a single picker and drop most of the ten themes if only a few are used.
7. **Java templates.** Make the template set data-driven (a list in one folder) and include Spring types (controller, service, component, repository, config, test class) in the type picker.
8. **Format policy.** Old: never on save. Decide per language: off for Java, on for Lua and similar, with a visible toggle.

### Drop
- The disabled Telescope version and its leftovers.
- Duplicate `<leader>fn`.
- Separate comment plugin (line comments are built in; decide whether block comments matter).
- Template command plugin and the broken template links.
- The buffer tab bar.
- Ten themes down to a short list.
- The custom OSC 52 paste workaround unless it is still needed (modern Neovim detects OSC 52 itself).
- All the tree columns (size, type, modified, created) that rarely fit the window.

### Missing for the stated goal (IDE-like Java)
- Run and debug: run main/Spring Boot app, run test under cursor, class or method, debug with breakpoints. No personal workflow exists for any of these, only the plugin's commands.
- Test results view and re-run last.
- Rename and move class with package updates, extract method/variable, generate getters/constructors, override methods. Only imports are covered.
- Navigation: go to test or implementation, type hierarchy, call hierarchy, usages list.
- Maven/Gradle: run goals, refresh project, add dependency.
- Spring Boot: run profile, endpoint list, properties completion.
- Git inside the editor: at minimum hunk navigation and diff view, since all git keys were removed. (The new base already has gitsigns.)
- Quickfix/problems list workflow and a way to jump between errors.
- Session or project switching, terminal split for running commands, markdown/HTTP files for API testing.
- Undo tree or local history (an IDE habit).
- A health/status view for the Java server (which JDK, which project, is it indexing).

### Open questions
1. LazyVim defaults were excluded. Which of its keys do you actually use daily (buffer switching, window splits, code actions, rename, terminal, search/replace, which-key groups)? Those need explicit decisions now.
2. AI panel: out of scope per the repository rules? It is not listed as excluded, but it is an integration. Keep, drop, or later?
3. Docker, Terraform, YAML, JSON, TOML, Markdown: do you still work in these, or Java only for now?
4. Do you want a file tree at all, or only pickers plus a file manager?
5. Is git done in a separate tool, and should it stay that way?
6. The external theme switcher lives outside this repository. Should the editor follow it, or stay independent?
7. How do you run applications and tests today: from the editor or from a terminal?
