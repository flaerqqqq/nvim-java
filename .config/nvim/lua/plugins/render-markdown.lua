-- Markdown rendered inside the buffer (headings, code blocks, lists, checkboxes, tables, quotes, callouts):
-- https://github.com/MeanderingProgrammer/render-markdown.nvim
-- Rendered in normal mode, including the cursor line; insert mode shows the raw text. `<leader>tm` turns it off.
local gh = require('util').gh

vim.pack.add { gh 'MeanderingProgrammer/render-markdown.nvim' }

require('render-markdown').setup {
  file_types = { 'markdown' },
  render_modes = { 'n', 'c', 't' },
  heading = { sign = false, width = 'block', left_pad = 1, right_pad = 1 },
  code = { sign = false, width = 'block', left_pad = 1, right_pad = 1, border = 'thin' },
  checkbox = { checked = { scope_highlight = '@markup.strikethrough' } },
  -- A wide table is folded into the window by wrapping its cells instead of running off the edge
  pipe_table = { preset = 'round', wrap = true },
  sign = { enabled = false },
  -- The cursor line stays rendered; only insert mode (and the toggle) shows raw text
  anti_conceal = { enabled = false },
  win_options = { concealcursor = { rendered = 'nc' } },
}

--- Quiet backgrounds: a faint tint of the text colour over the editor background, so they follow any colorscheme
local function tint_highlights()
  local theme = require 'util.theme'
  local bg, fg = theme.bg 'Normal', theme.fg 'Normal'
  if not (bg and fg) then return end
  local tint = theme.mix(bg, fg, 0.08)
  for level = 1, 6 do
    vim.api.nvim_set_hl(0, ('RenderMarkdownH%dBg'):format(level), { bg = tint })
  end
  vim.api.nvim_set_hl(0, 'RenderMarkdownCode', { bg = tint })
end
tint_highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('render-markdown-tint', { clear = true }),
  callback = tint_highlights,
})

vim.keymap.set('n', '<leader>tm', '<cmd>RenderMarkdown buf_toggle<CR>', { desc = '[T]oggle [M]arkdown rendering' })
