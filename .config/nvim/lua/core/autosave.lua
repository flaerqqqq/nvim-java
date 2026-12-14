-- Autosave: modified files are written when you leave insert mode, change buffer or window, or lose focus.
-- It never formats (conform checks `b:autosaving`) and never overwrites a file that changed on disk behind the editor's back.
local M = {}

local enabled = true
local max_size = 2 * 1024 * 1024
local skip_filetypes = { gitcommit = true, gitrebase = true, gitconfig = true, hgcommit = true, svn = true }
local group = vim.api.nvim_create_augroup('autosave', { clear = true })

---@param buf integer
---@return integer? seconds*1e9+nanoseconds, nil when the file is not on disk
local function disk_mtime(buf)
  local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(buf))
  return stat and (stat.mtime.sec * 1e9 + stat.mtime.nsec) or nil
end

--- Remember what the file looked like on disk when this buffer last read or wrote it.
---@param buf integer
local function remember(buf) vim.b[buf].autosave_mtime = disk_mtime(buf) end

---@param buf integer
---@return boolean ok, string? reason
function M.can_save(buf)
  if not enabled then return false, 'off' end
  if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf) then return false, 'not loaded' end
  local o = vim.bo[buf]
  if o.buftype ~= '' or not o.modifiable or o.readonly or not o.modified then return false, 'not a modified file' end
  if skip_filetypes[o.filetype] then return false, 'filetype' end
  local name = vim.api.nvim_buf_get_name(buf)
  if name == '' then return false, 'no name' end
  local stat = vim.uv.fs_stat(name)
  if not stat then return false, 'not on disk' end
  if stat.size > max_size then return false, 'large file' end
  local root = vim.fn.getcwd()
  if not vim.startswith(name, root .. '/') then return false, 'outside the project' end
  local seen = vim.b[buf].autosave_mtime
  if seen == nil or seen ~= stat.mtime.sec * 1e9 + stat.mtime.nsec then return false, 'changed on disk' end
  return true
end

---@param buf integer
function M.save(buf)
  if not M.can_save(buf) then return end
  vim.b[buf].autosaving = true
  local ok, err = pcall(vim.api.nvim_buf_call, buf, function() vim.cmd 'silent write' end)
  vim.b[buf].autosaving = nil
  if not ok then vim.notify(('Autosave failed for %s: %s'):format(vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ':~:.'), err), vim.log.levels.WARN) end
end

function M.toggle()
  enabled = not enabled
  vim.notify('Autosave: ' .. (enabled and 'on' or 'off'))
end

---@return boolean
function M.enabled() return enabled end

vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost', 'FileChangedShellPost' }, {
  group = group,
  desc = 'Remember the disk state of a file',
  callback = function(ev) remember(ev.buf) end,
})

vim.api.nvim_create_autocmd({ 'InsertLeave', 'BufLeave', 'WinLeave', 'FocusLost' }, {
  group = group,
  desc = 'Save modified files',
  callback = function(ev)
    if ev.event == 'FocusLost' then
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        M.save(buf)
      end
    else
      M.save(ev.buf)
    end
  end,
})

vim.keymap.set('n', '<leader>ta', M.toggle, { desc = '[T]oggle [A]utosave' })

return M
