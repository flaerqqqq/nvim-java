-- Symbol outline: aerial.nvim reads symbols from the language server (treesitter as a fallback) and shows them in a
-- side panel on the right. The breadcrumb is in plugins/breadcrumb.lua.
local gh = require('util').gh

vim.pack.add { gh 'stevearc/aerial.nvim' }

require('aerial').setup {
  backends = { 'lsp', 'treesitter', 'markdown', 'man' },
  layout = { default_direction = 'right', placement = 'edge', min_width = 30, max_width = { 50, 0.3 } },
  -- Declarations only: no local variables or anonymous functions
  filter_kind = { 'Class', 'Constructor', 'Enum', 'EnumMember', 'Field', 'Function', 'Interface', 'Method', 'Module', 'Property', 'Struct' },
  highlight_closest = true,
  highlight_on_hover = true,
  show_guides = false,
  attach_mode = 'global',
  -- `]f` and `[f` are set below, with a description
  keymaps = { ['{'] = false, ['}'] = false, ['[['] = false, [']]'] = false },
}

vim.keymap.set('n', '<leader>co', '<cmd>AerialToggle<CR>', { desc = '[C]ode: [O]utline (symbols)', silent = true })
vim.keymap.set('n', ']f', '<cmd>AerialNext<CR>', { desc = 'Next symbol', silent = true })
vim.keymap.set('n', '[f', '<cmd>AerialPrev<CR>', { desc = 'Previous symbol', silent = true })
