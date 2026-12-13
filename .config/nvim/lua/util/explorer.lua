-- Thin wrapper over the file tree so other modules do not depend on its internals.
local M = {}

---@return string|nil directory of the tree node under the cursor when the tree has focus
function M.focused_dir()
  if vim.bo.filetype ~= 'neo-tree' then return nil end
  local ok, manager = pcall(require, 'neo-tree.sources.manager')
  local state = ok and manager.get_state_for_window(vim.api.nvim_get_current_win()) or nil
  local node = state and state.tree and state.tree:get_node()
  if not node then return nil end
  return node.type == 'directory' and node.path or vim.fn.fnamemodify(node.path, ':h')
end

--- Open the tree on a path and place the cursor on it.
---@param path string
function M.reveal(path) require('neo-tree.command').execute { action = 'focus', source = 'filesystem', reveal_file = path, reveal_force_cwd = false } end

return M
