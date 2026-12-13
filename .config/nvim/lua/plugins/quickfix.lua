-- A previewing quickfix window for search results, problems and compiler output: https://github.com/kevinhwang91/nvim-bqf
-- `]q` and `[q` (built in) step through entries; `p` previews, `zf` filters inside the list.
local gh = require('util').gh

vim.pack.add { gh 'kevinhwang91/nvim-bqf' }

require('bqf').setup {
  auto_resize_height = true,
  preview = { winblend = 0, border = 'none' },
}
