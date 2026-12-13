# nvim-java

Personal Neovim configuration, started from [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim) and extended for Java development (with other languages working as well).

## Requirements

- **Neovim 0.12.x** (the config uses `vim.pack`, which is not in 0.11). This machine uses `~/.local/bin/nvim-012`.
- `git`, `make`, a C compiler (Treesitter parsers), `ripgrep`, `fd` (Telescope).
- A JDK for Java work.

## Layout

```
nvim-java/
├── .config/nvim/          # becomes ~/.config/nvim (stow-style)
│   ├── init.lua           # thin entry: leader, loader, require 'core' and 'plugins'
│   ├── lua/core/          # options, keymaps, diagnostics, autocommands, vim.pack build hooks
│   ├── lua/plugins/       # one file per feature; init.lua lists them in load order
│   ├── lua/lang/          # language-specific modules (Java next)
│   ├── lua/util/          # small shared helpers
│   └── nvim-pack-lock.json # pinned plugin revisions (tracked on purpose)
├── scripts/check.sh       # all checks: stylua, static tests, startup, runtime tests
├── scripts/run.sh         # open this config by hand, with separate data dirs
├── scripts/smoke.sh       # headless startup check in an isolated sandbox
├── tests/                 # static.lua (no config loaded), runtime.lua (inside nvim)
├── docs/CONVENTIONS.md    # project rulebook
├── docs/ARCHITECTURE.md   # how the config is organized
├── CLAUDE.md              # instructions for AI coding agents
└── CHANGELOG.md
```

## Usage

Run this config by hand while keeping your stable Neovim setup untouched:

```sh
./scripts/run.sh                 # opens nvim with this config
./scripts/run.sh some/file.lua   # same, with arguments
```

`run.sh` points the config at this repo and puts plugins, Mason tools, parsers, and state in `~/.local/share/nvim-java-dev/` (override with `NVIM_JAVA_HOME`). Nothing is read from or written to `~/.config/nvim` or `~/.local/share/nvim`, so Mason and plugin versions never mix with your stable setup. It needs Neovim 0.12 at `~/.local/bin/nvim-012` (override with `NVIM_BIN`).

First start installs the plugins and downloads Treesitter parsers; wait for the messages to finish before testing.

To remove the dev data and start clean: `rm -rf ~/.local/share/nvim-java-dev`.

To make this your real config later, symlink `.config/nvim` to `~/.config/nvim` after backing up the existing one.

## Checking the config

```sh
./scripts/check.sh      # everything: stylua, static tests, startup, runtime tests
./scripts/smoke.sh      # startup only, in an isolated sandbox
NVIM_BIN=/path/to/nvim ./scripts/check.sh
```

`check.sh` needs `stylua` on `PATH` (`cargo install stylua --locked`).

## Updating plugins

```vim
:lua vim.pack.update()    " update everything, then review the diff
```

Commit `nvim-pack-lock.json` together with the change that updated it.

## Contributing

The rules are in [docs/CONVENTIONS.md](docs/CONVENTIONS.md): branches, commits, Lua style, keymap prefixes, plugin policy, testing, and the definition of done. Agents also start from [CLAUDE.md](CLAUDE.md). Record user-visible changes in [CHANGELOG.md](CHANGELOG.md).

## License

MIT for the kickstart-derived parts (see `.config/nvim/LICENSE.md`).
