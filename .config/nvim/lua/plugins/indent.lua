-- Indent guides in code: https://github.com/folke/snacks.nvim (only the indent module is enabled)
local gh = require('util').gh

vim.pack.add { gh 'folke/snacks.nvim' }

require('snacks').setup {
  indent = {
    enabled = true,
    char = '▏',
    animate = { enabled = false },
    scope = { enabled = true, char = '▏' },
  },
}

-- The current-scope guide is a quiet grey instead of the theme's accent colour
local function quiet_scope() vim.api.nvim_set_hl(0, 'SnacksIndentScope', { fg = '#7c6f64' }) end
quiet_scope()
vim.api.nvim_create_autocmd('ColorScheme', { group = vim.api.nvim_create_augroup('quiet-indent-scope', { clear = true }), callback = quiet_scope })
