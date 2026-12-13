-- Hairline borders for floating windows: one-eighth blocks draw a line about half as thick as box-drawing characters.
-- Falls back to the plain single-line border without a Nerd Font, since the corner glyphs come from the Symbols for Legacy Computing block.
local M = {}

---@type string[] top-left, top, top-right, right, bottom-right, bottom, bottom-left, left (the order of 'winborder')
M.chars = { '🭽', '▔', '🭾', '▕', '🭿', '▁', '🭼', '▏' }

---@return string[]|string border for plugins that take the same order as 'winborder'
function M.nvim() return vim.g.have_nerd_font and M.chars or 'single' end

---@return string[]|boolean border for telescope's `borderchars` (top, right, bottom, left, then the corners)
function M.telescope()
  if not vim.g.have_nerd_font then return { '─', '│', '─', '│', '┌', '┐', '┘', '└' } end
  local c = M.chars
  return { c[2], c[4], c[6], c[8], c[1], c[3], c[5], c[7] }
end

---@return string value for the 'winborder' option
function M.winborder() return vim.g.have_nerd_font and table.concat(M.chars, ',') or 'single' end

--- Quiet grey lines on the float's own background
function M.highlights()
  local float = vim.api.nvim_get_hl(0, { name = 'NormalFloat', link = false })
  vim.api.nvim_set_hl(0, 'FloatBorder', { fg = 0x7c6f64, bg = float.bg })
end

return M
