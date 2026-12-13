-- Indent guides in code: https://github.com/folke/snacks.nvim (only the indent module is enabled)
-- The guide character belongs inside `indent.indent` and `indent.scope`; every guide is a one-eighth-block hairline.
local gh = require('util').gh

vim.pack.add { gh 'folke/snacks.nvim' }

require('snacks').setup {
  indent = {
    enabled = true,
    animate = { enabled = false },
    -- Ordinary guides are the dimmer colour and the current block the brighter one; the other way round makes the
    -- current block look like a gap in the line
    indent = { char = '▏', hl = 'Whitespace' },
    scope = { enabled = true, char = '▏', hl = 'LineNr' },
  },
}
