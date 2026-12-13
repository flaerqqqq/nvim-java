-- Sessions (roadmap feature 13): saved automatically per directory on exit, restored only on a key.
local gh = require('util').gh

vim.pack.add { gh 'folke/persistence.nvim' }
require('persistence').setup {}

vim.keymap.set('n', '<leader>qs', function() require('persistence').load() end, { desc = '[Q] Session: restore for this directory' })
vim.keymap.set('n', '<leader>ql', function() require('persistence').load { last = true } end, { desc = '[Q] Session: restore the last one' })
