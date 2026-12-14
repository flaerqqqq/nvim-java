-- snacks.nvim: indent guides and the finder (picker). https://github.com/folke/snacks.nvim
-- Indent guides: the character belongs inside `indent.indent` and `indent.scope`; every guide is a one-eighth-block hairline.
-- Finder: look and layouts live in util/finder_style.lua, the file and text finders in util/picker.lua, keys in plugins/finder.lua.
local gh = require('util').gh

vim.pack.add { gh 'folke/snacks.nvim' }

local style = require 'util.finder_style'
local picker = require 'util.picker'

require('snacks').setup {
  indent = {
    enabled = true,
    animate = { enabled = false },
    -- Ordinary guides are the dimmer colour and the current block the brighter one; the other way round makes the
    -- current block look like a gap in the line
    indent = { char = '▏', hl = 'Whitespace' },
    scope = { enabled = true, char = '▏', hl = 'LineNr' },
  },
  picker = vim.tbl_deep_extend('force', style.options(), {
    enabled = true, -- needed for `ui_select`
    -- `vim.ui.select` (code actions, choice lists) uses the same finder, so telescope-ui-select is not needed
    ui_select = true,
    actions = { show_all = picker.show_all },
    win = {
      input = { keys = { ['<Esc>'] = { 'close', mode = { 'n', 'i' } }, ['<a-i>'] = { 'show_all', mode = { 'n', 'i' } } } },
      list = { keys = { ['<a-i>'] = 'show_all' } },
    },
  }),
}

style.highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('finder-style', { clear = true }),
  callback = style.highlights,
})
