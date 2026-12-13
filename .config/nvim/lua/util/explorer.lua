-- Thin wrapper over the snacks explorer so other modules do not depend on its internals.
local M = {}

---@return snacks.Picker|nil
local function explorer()
  local ok, snacks = pcall(require, 'snacks')
  if not ok then return nil end
  return snacks.picker.get({ source = 'explorer' })[1]
end

---@return boolean
function M.is_open() return explorer() ~= nil end

---@return string|nil directory of the explorer item under the cursor when the explorer has focus
function M.focused_dir()
  local picker = explorer()
  if not picker or vim.bo.filetype ~= 'snacks_picker_list' then return nil end
  local item = picker:current { resolve = true }
  if not item or not item.file then return nil end
  return item.dir and item.file or vim.fn.fnamemodify(item.file, ':h')
end

--- Open the explorer on a path and place the cursor on it.
---@param path string
function M.reveal(path) require('snacks').explorer.reveal { file = path } end

return M
