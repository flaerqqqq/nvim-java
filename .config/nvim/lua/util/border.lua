-- Hairline borders for floating windows: one-eighth blocks draw a line about half as thick as box-drawing characters.
-- Falls back to the plain single-line border without a Nerd Font, since the corner glyphs come from the Symbols for Legacy Computing block.
local M = {}

---@type string[] top-left, top, top-right, right, bottom-right, bottom, bottom-left, left (the order of 'winborder')
M.chars = { '🭽', '▔', '🭾', '▕', '🭿', '▁', '🭼', '▏' }

---@return string[]|string border for plugins that take the same order as 'winborder'
function M.nvim() return vim.g.have_nerd_font and M.chars or 'single' end

---@return string value for the 'winborder' option
function M.winborder() return vim.g.have_nerd_font and table.concat(M.chars, ',') or 'single' end

--- Quiet grey lines on the float's own background, and the window separator as a band in the tree's darker shade
function M.highlights()
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  if normal.bg then
    local bit = require 'bit'
    local function darker(shift) return math.floor(bit.band(bit.rshift(normal.bg, shift), 255) * 0.85 + 0.5) end
    local band = bit.lshift(darker(16), 16) + bit.lshift(darker(8), 8) + darker(0)
    vim.api.nvim_set_hl(0, 'WinSeparator', { fg = band, bg = band })
  end
  local float = vim.api.nvim_get_hl(0, { name = 'NormalFloat', link = false })
  -- Telescope keeps the theme's own border colour; every other float gets the quiet grey
  local original = vim.api.nvim_get_hl(0, { name = 'FloatBorder', link = false })
  if original.fg ~= 0x7c6f64 then
    for _, name in ipairs { 'TelescopeBorder', 'TelescopePromptBorder', 'TelescopeResultsBorder', 'TelescopePreviewBorder' } do
      vim.api.nvim_set_hl(0, name, original)
    end
  end
  vim.api.nvim_set_hl(0, 'FloatBorder', { fg = 0x7c6f64, bg = float.bg })
end

return M
