local gh = require('util').gh

vim.pack.add { gh 'rebelot/kanagawa.nvim' }
require('kanagawa').setup {
  commentStyle = { italic = false },
  keywordStyle = { italic = false },
}

-- 'kanagawa-wave' is the default; 'kanagawa-dragon' is darker and more neutral, 'kanagawa-lotus' is light
vim.cmd.colorscheme 'kanagawa-wave'
