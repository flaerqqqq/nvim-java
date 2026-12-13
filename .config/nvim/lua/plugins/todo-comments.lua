local gh = require('util').gh

-- Highlight todo, notes, etc in comments
vim.pack.add { gh 'folke/todo-comments.nvim' }
require('todo-comments').setup { signs = false }

vim.keymap.set('n', '<leader>xt', '<cmd>TodoTelescope<CR>', { desc = 'Problems: TODO and FIXME comments', silent = true })
vim.keymap.set('n', ']t', function() require('todo-comments').jump_next() end, { desc = 'Next TODO comment' })
vim.keymap.set('n', '[t', function() require('todo-comments').jump_prev() end, { desc = 'Previous TODO comment' })
