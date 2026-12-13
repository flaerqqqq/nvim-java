# Setup

How to get this configuration running on a new machine. Keep this file in sync with `lua/core/health.lua` (the tool list) and `docs/CONVENTIONS.md` section 3.

Nothing outside this repository is required: no external scripts, no terminal or tmux configuration.

## 1. Requirements

| Tool | Needed for | Required |
| --- | --- | --- |
| Neovim 0.12.x | the config itself | yes |
| git | `vim.pack` plugin management, git signs | yes |
| ripgrep (`rg`) | project grep | yes |
| fd (`fd`, or `fdfind` on Debian/Ubuntu) | file and directory pickers | yes |
| A Nerd Font in the terminal (for example JetBrainsMono Nerd Font) | file and symbol icons; without one set `nerd_font = false` in `lua/local.lua` | recommended |
| curl, tar | downloads the Java language server and the Lombok agent at first launch | for Java |
| `trash-put` (trash-cli), `trash`, or `gio` | the file tree's delete moves files to the trash; without one it deletes permanently after a warning | optional |
| make, a C compiler | builds `telescope-fzf-native` and LuaSnip regex support | recommended |
| JDK 21 or newer | Java language server (projects may target other versions) | for Java |
| Maven (`mvn`) | Maven projects | for Java |
| Node.js | JavaScript, TypeScript, and several language servers | for those languages |
| Python 3, Go, Rust (`cargo`), Kotlin (`kotlinc`), Docker | the matching languages | per language |

The editor never installs system packages or toolchains. If one is missing it warns (`:checkhealth core`); install it with your system package manager.

## 2. Install

The config needs Neovim 0.12 or newer. If your system `nvim` is older (0.11 fails with `E474` on `winborder`), install 0.12 next to it, for example as `~/.local/bin/nvim-012`, and start the editor with that binary or alias `nvim` to it. On an older version the config prints a clear message and stops instead of failing halfway.

```sh
git clone <this repo> ~/dev/nvim-java
ln -s ~/dev/nvim-java/.config/nvim ~/.config/nvim   # or stow, or copy
nvim                                                 # plugins install on first start
```

Neovim 0.12 may be installed side by side with an older `nvim`; point `NVIM_BIN` at it for the scripts in `scripts/`.

First start downloads plugins (`vim.pack`) and the Java tooling (Mason), so give it a minute and do not interrupt it. Language tools for other languages install the first time you open a file of that type, after a prompt.

## 3. Check

Inside Neovim: `:checkhealth core`. From the repo: `./scripts/check.sh` (formatting, static checks, startup in a sandbox).

## 4. Terminal and tmux notes

- Neovim uses `Alt` key combinations (`<M-j>`, `<M-k>`, `<M-p>`). If tmux binds `Alt` keys without a prefix, remove those bindings or Neovim will never see them.
- Use a terminal that supports true color and the system clipboard. Over SSH, Neovim 0.12 uses OSC 52 for copy automatically when supported.

## 5. Adding a language

Languages are listed in `lua/lang/tools.lua`. To add one, add an entry with its filetypes, the nvim-lspconfig server names (`lsp`), the Mason package names (`packages`), and optional conform formatters. The first time you open a file of that type the editor asks once, installs the packages, and enables the servers. Tools that need a system toolchain (Rust, Go, Node, Kotlin) are not installed by the editor; `:checkhealth core` says what is missing.

## 6. HTTP client files

`.http` files use the IntelliJ format. Put environments in `http-client.env.json` next to the file (`{"$shared": {...}, "dev": {"host": "..."}}`) and tokens in `http-client.private.env.json`. Add `http-client.private.env.json` to the `.gitignore` of every project that uses it. Select an environment with `<leader>re`.

## 7. Spring Boot and Markdown preview

In a Spring Boot project the editor asks once to install the Spring tools (needs only the Java server's JDK). Markdown preview needs `node` and `npm`; the first install runs `npm install` once.

## 8. Reviewing changes (codediff)

`<leader>gv` opens a live review of the working tree. On first use `codediff.nvim` downloads its small diff library (a prebuilt binary from the plugin's GitHub releases) with `curl` or `wget`; run `:CodeDiff install` to do it ahead of time, and `:CodeDiff install!` to reinstall. Files that change on disk (for example edited by a coding agent) reload by themselves in open buffers unless you have unsaved edits there.
