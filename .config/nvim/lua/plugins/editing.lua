-- Editing helpers (roadmap feature 6). See ADR 0004.
local gh = require('util').gh

vim.pack.add {
  { src = gh 'nvim-treesitter/nvim-treesitter-textobjects', version = 'main' },
  gh 'windwp/nvim-ts-autotag',
  gh 'folke/flash.nvim',
  gh 'MagicDuck/grug-far.nvim',
}

-- Close and rename HTML/XML tags
require('nvim-ts-autotag').setup()

-- Character jump. `s` belongs to mini.surround, so jumping lives on `gs`.
require('flash').setup {
  modes = {
    search = { enabled = false },
    char = { enabled = false },
  },
}
vim.keymap.set({ 'n', 'x', 'o' }, 'gs', function() require('flash').jump() end, { desc = 'Jump to a character' })
vim.keymap.set({ 'n', 'x', 'o' }, 'gS', function() require('flash').treesitter() end, { desc = 'Select a treesitter node' })

-- Project-wide search and replace
require('grug-far').setup {}
vim.keymap.set('n', '<leader>sr', function() require('grug-far').open() end, { desc = '[S]earch and [R]eplace in project' })
vim.keymap.set('x', '<leader>sr', function() require('grug-far').with_visual_selection() end, { desc = '[S]earch and [R]eplace selection' })
vim.keymap.set(
  'n',
  '<leader>sw',
  function() require('grug-far').open { prefills = { search = vim.fn.expand '<cword>' } } end,
  { desc = '[S]earch and replace current [W]ord' }
)
