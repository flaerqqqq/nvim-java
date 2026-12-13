-- Colour helpers. Nothing in this config hard-codes a colour: everything is read from the active colorscheme's
-- highlight groups (or derived from them), so a theme change restyles everything. See docs/CONVENTIONS.md.
local M = {}

---@param name string
---@return table
local function resolve(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end

--- Foreground colour of the first highlight group that has one
---@param ... string highlight group names, in order of preference
---@return integer|nil
function M.fg(...)
  for _, name in ipairs { ... } do
    local fg = resolve(name).fg
    if fg then return fg end
  end
end

--- Background colour of the first highlight group that has one
---@param ... string
---@return integer|nil
function M.bg(...)
  for _, name in ipairs { ... } do
    local bg = resolve(name).bg
    if bg then return bg end
  end
end

---@param color integer
---@return integer r
---@return integer g
---@return integer b
local function split(color)
  local bit = require 'bit'
  return bit.band(bit.rshift(color, 16), 255), bit.band(bit.rshift(color, 8), 255), bit.band(color, 255)
end

---@param r number
---@param g number
---@param b number
---@return integer
local function join(r, g, b)
  local bit = require 'bit'
  local function clamp(x) return math.max(0, math.min(255, math.floor(x + 0.5))) end
  return bit.lshift(clamp(r), 16) + bit.lshift(clamp(g), 8) + clamp(b)
end

--- A colour scaled towards black (factor below 1) or lighter (above 1)
---@param color integer
---@param factor number
---@return integer
function M.shade(color, factor)
  local r, g, b = split(color)
  return join(r * factor, g * factor, b * factor)
end

--- Mix two colours; `amount` is how much of `b` to use
---@param a integer
---@param b integer
---@param amount number
---@return integer
function M.mix(a, b, amount)
  local ar, ag, ab = split(a)
  local br, bg, bb = split(b)
  return join(ar + (br - ar) * amount, ag + (bg - ag) * amount, ab + (bb - ab) * amount)
end

--- Set a highlight group, skipping it when the theme gave no colour for it (a nil colour leaves the table empty)
---@param name string
---@param def table
function M.set(name, def)
  if next(def) == nil then return end
  vim.api.nvim_set_hl(0, name, def)
end

return M
