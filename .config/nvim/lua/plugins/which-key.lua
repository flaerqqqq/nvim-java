local gh = require('util').gh

-- Useful plugin to show you pending keybinds.
vim.pack.add { gh 'folke/which-key.nvim' }
require('which-key').setup {
  -- Delay between pressing a key and opening which-key (milliseconds)
  delay = 0,
  -- Borderless panel in the finder's shades (util/finder_style.lua)
  win = { border = 'none', padding = { 1, 2 } },
  icons = { mappings = vim.g.have_nerd_font },
  -- Document existing key chains
  spec = {
    { '<leader>f', group = '[F]ind', mode = { 'n', 'v' } },
    { '<leader>c', group = '[C]ode', mode = { 'n', 'v' } },
    { '<leader>t', group = '[T]oggle' },
    { '<leader>y', group = '[Y]ank reference', mode = { 'n', 'x' } },
    { '<leader>j', group = '[J]ava' },
    { '<leader>n', group = '[N]ew' },
    { '<leader>x', group = 'Problems' },
    { '<leader>q', group = '[Q]uit and sessions' },
    { '<leader>r', group = '[R]est client' },
    { '<leader>s', group = '[S]earch and replace', mode = { 'n', 'x' } },
    { '<leader>b', group = '[B]uffer' },
    { '<leader>w', group = '[W]indow' },
    { '<leader>g', group = '[G]it hunks', mode = { 'n', 'v' } },
    { 'gr', group = 'LSP Actions', mode = { 'n' } },
  },
}
