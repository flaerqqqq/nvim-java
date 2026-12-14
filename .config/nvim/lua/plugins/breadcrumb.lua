-- Breadcrumb in the window bar: the file path, then the symbols the cursor is inside. dropbar.nvim shortens it from the
-- left when the window is narrow. Colours follow the theme (nothing hard-coded).
local gh = require('util').gh
local theme = require 'util.theme'

vim.pack.add { gh 'Bekaboo/dropbar.nvim' }

-- Windows that never get a breadcrumb: tools and panels, not files
local hidden = {
  ['neo-tree'] = true,
  aerial = true,
  help = true,
  ['nvim-undotree'] = true,
  qf = true,
  snacks_dashboard = true,
  snacks_picker_input = true,
  snacks_picker_list = true,
  snacks_picker_preview = true,
}

local default_enable = require('dropbar.configs').opts.bar.enable

require('dropbar').setup {
  bar = {
    enable = function(buf, win, info)
      if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_win_is_valid(win) then return false end
      if hidden[vim.bo[buf].filetype] or vim.bo[buf].buftype ~= '' or vim.api.nvim_win_get_config(win).relative ~= '' then return false end
      return default_enable(buf, win, info)
    end,
  },
}

local function highlights()
  local dim = theme.fg 'Comment'
  local base = theme.bg 'Normal'
  theme.set('WinBar', { fg = dim, bg = base })
  theme.set('WinBarNC', { fg = dim, bg = base })
  -- The pick menu uses the finder's panel and selection colours
  local normal_bg = theme.bg 'Normal'
  local fg = theme.fg 'Normal'
  if normal_bg and fg then
    local panel = theme.shade(normal_bg, 0.85)
    local selected = theme.mix(normal_bg, fg, 0.16)
    theme.set('DropBarMenuNormalFloat', { fg = fg, bg = panel })
    theme.set('DropBarMenuFloatBorder', { fg = panel, bg = panel })
    theme.set('DropBarMenuCurrentContext', { bg = selected })
    theme.set('DropBarMenuHoverEntry', { bg = selected, bold = true })
    theme.set('AerialLine', { bg = selected, bold = true })
  end
  theme.set('DropBarIconUISeparator', { fg = dim })
end
highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('breadcrumb-style', { clear = true }),
  callback = highlights,
})

vim.keymap.set('n', '<leader>cb', function() require('dropbar.api').pick() end, { desc = '[C]ode: pick a [B]readcrumb part' })
