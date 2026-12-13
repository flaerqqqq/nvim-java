-- Thin entry point. Structure and rules: docs/ARCHITECTURE.md, docs/decisions/0001-modular-structure.md.
-- This config uses Neovim 0.12 features (vim.pack, custom 'winborder'); older versions fail halfway with confusing errors
if vim.fn.has 'nvim-0.12' ~= 1 then
  local v = vim.version()
  vim.api.nvim_echo({
    {
      ('This config needs Neovim 0.12 or newer, but this is %d.%d.%d. Start it with nvim-012 (see docs/SETUP.md).'):format(v.major, v.minor, v.patch),
      'ErrorMsg',
    },
  }, true, {})
  return
end

vim.loader.enable()

-- Must be set before plugins are loaded, otherwise the wrong leader is used.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
-- Icons need a Nerd Font in the terminal (docs/SETUP.md); set `nerd_font = false` in lua/local.lua to turn them off
local has_local, machine = pcall(require, 'local')
vim.g.have_nerd_font = not (has_local and type(machine) == 'table' and machine.nerd_font == false)

require 'core'
require 'plugins'

-- vim: ts=2 sts=2 sw=2 et
