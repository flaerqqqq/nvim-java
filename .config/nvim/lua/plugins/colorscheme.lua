local gh = require('util').gh

vim.pack.add { gh 'ellisonleao/gruvbox.nvim' }
require('gruvbox').setup {
  contrast = 'hard',
  italic = { strings = false, comments = false, operators = false, folds = false },
}

vim.o.background = 'dark'
vim.cmd.colorscheme 'gruvbox'
