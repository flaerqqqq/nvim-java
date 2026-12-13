-- Copy a reference to the current file or selection, to paste into a coding agent: `@src/Foo.java#L42-60`.
-- Paths are relative to the project root (the git root, else the working directory).

---@return string
local function relative_path()
  local file = vim.api.nvim_buf_get_name(0)
  local root = vim.fs.root(file, '.git') or vim.fn.getcwd()
  local rel = vim.fs.relpath(root, file)
  return rel or vim.fn.fnamemodify(file, ':~')
end

---@param plain boolean path:line instead of @path#Lline
local function copy(plain)
  if vim.api.nvim_buf_get_name(0) == '' then return vim.notify('This buffer has no file', vim.log.levels.WARN) end
  local mode = vim.fn.mode()
  local first, last = vim.fn.line '.', vim.fn.line '.'
  if mode:match '[vV\22]' then
    first, last = vim.fn.line 'v', vim.fn.line '.'
    if first > last then
      first, last = last, first
    end
    vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'nx', false)
  end
  local path = relative_path()
  local text
  if plain then
    text = first == last and ('%s:%d'):format(path, first) or ('%s:%d-%d'):format(path, first, last)
  else
    text = first == last and ('@%s#L%d'):format(path, first) or ('@%s#L%d-%d'):format(path, first, last)
  end
  vim.fn.setreg('+', text)
  vim.fn.setreg('"', text)
  vim.notify('Copied ' .. text)
end

vim.keymap.set({ 'n', 'x' }, '<leader>yr', function() copy(false) end, { desc = '[Y]ank [R]eference for an agent (@path#Lstart-end)' })
vim.keymap.set({ 'n', 'x' }, '<leader>yp', function() copy(true) end, { desc = '[Y]ank [P]ath and line (path:start-end)' })
