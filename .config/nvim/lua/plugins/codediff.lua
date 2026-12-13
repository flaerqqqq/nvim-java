-- Review changes as an agent (or you) makes them, with side-by-side diffs, hunk staging, history and conflict resolution:
-- https://github.com/esmuellert/codediff.nvim  (it downloads its small diff library on first use, see docs/SETUP.md)
local gh = require('util').gh

vim.pack.add { gh 'esmuellert/codediff.nvim' }

require('codediff').setup {
  diff = { compact = false },
  explorer = { auto_refresh = true },
}

vim.keymap.set('n', '<leader>gv', '<cmd>CodeDiff<CR>', { desc = '[G]it re[v]iew all changes (live)' })
vim.keymap.set('n', '<leader>gh', '<cmd>CodeDiff history %<CR>', { desc = '[G]it file [h]istory' })
vim.keymap.set('n', '<leader>gH', '<cmd>CodeDiff history<CR>', { desc = '[G]it project [H]istory' })
