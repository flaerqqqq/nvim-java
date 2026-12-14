-- Finder helpers on snacks.picker: ignore rules with a toggle, file and text finders, and a reusable directory picker.
local M = {}

-- Build output and dependency directories hidden from file and text finders.
M.ignored_dirs = { 'target', 'build', 'out', '.gradle', 'node_modules', '.git' }
M.ignored_files = { '*.class' }

---@return string[] glob patterns the finders exclude
function M.excludes() return vim.list_extend(vim.deepcopy(M.ignored_dirs), M.ignored_files) end

--- `<a-i>` in a finder: show or hide everything the project ignores (git-ignored files, build output, dependencies)
---@param picker table snacks picker
function M.show_all(picker)
  picker.opts.ignored = not picker.opts.ignored
  picker.opts.exclude = picker.opts.ignored and { '.git' } or M.excludes()
  picker.list:set_target()
  picker:find()
end

--- Options shared by the file and text finders
---@param opts? table
---@return table
local function scoped(opts) return vim.tbl_extend('force', { hidden = true, ignored = false, exclude = M.excludes() }, opts or {}) end

---@param opts? table snacks files options
function M.files(opts) Snacks.picker.files(scoped(opts)) end

---@param opts? table snacks grep options
function M.grep(opts) Snacks.picker.grep(scoped(opts)) end

---@return string directory of the tree node under the cursor if the tree is focused, otherwise of the current file
function M.context_dir()
  local focused = require('util.explorer').focused_dir()
  if focused then return focused end
  local dir = vim.fn.expand '%:p:h'
  return dir ~= '' and dir or vim.uv.cwd()
end

---@return string|nil
local function fd_exe()
  for _, exe in ipairs { 'fd', 'fdfind' } do
    if vim.fn.executable(exe) == 1 then return exe end
  end
end

---@param show_ignored boolean
---@return string[] absolute directory paths under the current working directory
function M.list_dirs(show_ignored)
  local exe = fd_exe()
  if not exe then
    vim.notify('fd is missing (see docs/SETUP.md)', vim.log.levels.ERROR)
    return {}
  end
  local cmd = { exe, '--type', 'd', '--hidden', '--absolute-path' }
  if show_ignored then
    vim.list_extend(cmd, { '--no-ignore', '--exclude', '.git' })
  else
    for _, name in ipairs(M.ignored_dirs) do
      vim.list_extend(cmd, { '--exclude', name })
    end
  end
  local dirs = vim.fn.systemlist(cmd)
  for i, dir in ipairs(dirs) do
    dirs[i] = dir:gsub('/$', '')
  end
  return dirs
end

--- Pick a directory. The context directory (see `context_dir`) is listed first.
--- Shared by "find directory" and the New file flow.
---@param opts { title: string, on_select: fun(dir: string), show_ignored?: boolean }
function M.pick_directory(opts)
  local context = M.context_dir()
  Snacks.picker.pick {
    source = 'directories',
    title = opts.title,
    ignored = opts.show_ignored or false,
    exclude = (opts.show_ignored and { '.git' }) or M.excludes(),
    format = 'file',
    preview = 'directory',
    finder = function(_, ctx)
      local items = { { text = context, file = context, dir = true } }
      for _, dir in ipairs(M.list_dirs(ctx.picker.opts.ignored)) do
        if dir ~= context then table.insert(items, { text = dir, file = dir, dir = true }) end
      end
      return items
    end,
    confirm = function(picker, item)
      picker:close()
      -- Closing a picker leaves insert mode a moment later; a picker opened by `on_select` right away would be
      -- stopped by it and start in normal mode, so the next step waits for the close to finish
      if item then vim.defer_fn(function() opts.on_select(item.file) end, 40) end
    end,
  }
end

--- Find a directory and reveal it in the file tree.
function M.find_directory()
  M.pick_directory {
    title = 'Directories',
    on_select = function(dir) require('util.explorer').reveal(dir) end,
  }
end

return M
