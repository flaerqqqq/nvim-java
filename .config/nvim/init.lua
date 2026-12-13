-- Thin entry point. Structure and rules: docs/ARCHITECTURE.md, docs/decisions/0001-modular-structure.md.
vim.loader.enable()

-- Must be set before plugins are loaded, otherwise the wrong leader is used.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = false

require 'core'
require 'plugins'

-- vim: ts=2 sts=2 sw=2 et
