-- Indent guides in code: https://github.com/folke/snacks.nvim (only the indent module is enabled)
-- The guide character belongs inside `indent.indent` and `indent.scope`; every guide is a one-eighth-block hairline.
local gh = require('util').gh

vim.pack.add { gh 'folke/snacks.nvim' }

require('snacks').setup {
  indent = {
    enabled = true,
    animate = { enabled = false },
    indent = { char = '▏', hl = 'LineNr' },
    scope = { enabled = true, char = '▏', hl = 'Whitespace' },
  },
}
