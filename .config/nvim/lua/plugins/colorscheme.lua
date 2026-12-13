local gh = require('util').gh

vim.pack.add { gh 'ellisonleao/gruvbox.nvim' }
require('gruvbox').setup {
  contrast = 'hard',
  italic = { strings = false, comments = false, operators = false, folds = false },
}

vim.o.background = 'dark'
vim.cmd.colorscheme 'gruvbox'

-- The left gutter has the same background as the editor; gruvbox gives it a lighter one
local function flat_gutter()
  for _, name in ipairs { 'SignColumn', 'FoldColumn', 'CursorLineNr' } do
    local current = vim.api.nvim_get_hl(0, { name = name, link = false })
    current.bg = nil
    current.ctermbg = nil
    vim.api.nvim_set_hl(0, name, current)
  end
end
flat_gutter()
vim.api.nvim_create_autocmd('ColorScheme', { group = vim.api.nvim_create_augroup('flat-gutter', { clear = true }), callback = flat_gutter })
