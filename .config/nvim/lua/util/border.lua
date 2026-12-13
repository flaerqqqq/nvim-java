-- Hairline borders for floating windows: one-eighth blocks draw a line about half as thick as box-drawing characters.
-- Falls back to the plain single-line border without a Nerd Font, since the corner glyphs come from the Symbols for Legacy Computing block.
local M = {}

---@type string[] top-left, top, top-right, right, bottom-right, bottom, bottom-left, left (the order of 'winborder')
M.chars = { '🭽', '▔', '🭾', '▕', '🭿', '▁', '🭼', '▏' }

---@return string[]|string border for plugins that take the same order as 'winborder'
function M.nvim() return vim.g.have_nerd_font and M.chars or 'single' end

---@return string value for the 'winborder' option
function M.winborder() return vim.g.have_nerd_font and table.concat(M.chars, ',') or 'single' end

--- Quiet lines on the float's own background, and the window separator as a band in the tree's darker shade
function M.highlights()
  local theme = require 'util.theme'
  local bg = theme.bg 'Normal'
  if bg then
    local band = theme.shade(bg, 0.85)
    vim.api.nvim_set_hl(0, 'WinSeparator', { fg = band, bg = band })
  end
  local original = vim.api.nvim_get_hl(0, { name = 'FloatBorder', link = false })
  local applied = theme.fg('Comment', 'NonText', 'LineNr') or original.fg
  vim.api.nvim_set_hl(0, 'FloatBorder', { fg = applied, bg = theme.bg 'NormalFloat' })
end

return M
