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
| curl, tar | downloads the Java language server at first launch | for Java |
| make, a C compiler | builds `telescope-fzf-native` and LuaSnip regex support | recommended |
| JDK 21 or newer | Java language server (projects may target other versions) | for Java |
| Maven (`mvn`) | Maven projects | for Java |
| Node.js | JavaScript, TypeScript, and several language servers | for those languages |
| Python 3, Go, Rust (`cargo`), Kotlin (`kotlinc`), Docker | the matching languages | per language |

The editor never installs system packages or toolchains. If one is missing it warns (`:checkhealth core`); install it with your system package manager.

## 2. Install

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
