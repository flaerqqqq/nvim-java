-- Telescope helpers: ignore rules with a toggle, and a reusable directory picker.
local M = {}

-- Build output and dependency directories hidden from file and text pickers.
M.ignored_dirs = { 'target', 'build', 'out', '.gradle', 'node_modules', '.git' }
M.ignored_files = { '*.class' }

---@param show_ignored boolean
---@return string[] rg arguments that limit or expand the search
function M.rg_scope(show_ignored)
  local args = { '--hidden' }
  if show_ignored then
    vim.list_extend(args, { '--no-ignore', '-g', '!.git' })
    return args
  end
  for _, name in ipairs(M.ignored_dirs) do
    vim.list_extend(args, { '-g', '!' .. name })
  end
  for _, glob in ipairs(M.ignored_files) do
    vim.list_extend(args, { '-g', '!' .. glob })
  end
  return args
end

---@param opts { title: string, show_ignored: boolean, default_text?: string, reopen: fun(opts: table), attach_mappings?: fun(map: function) }
local function with_toggle(opts, pick)
  local actions = require 'telescope.actions'
  local action_state = require 'telescope.actions.state'
  pick {
    prompt_title = opts.title .. (opts.show_ignored and ' (all files)' or ''),
    default_text = opts.default_text,
    attach_mappings = function(prompt_bufnr, map)
      map({ 'i', 'n' }, '<M-i>', function()
        local text = action_state.get_current_line()
        actions.close(prompt_bufnr)
        opts.reopen { show_ignored = not opts.show_ignored, default_text = text }
      end, { desc = 'Toggle ignored files' })
      return true
    end,
  }
end

---@param opts? { show_ignored?: boolean, default_text?: string }
function M.files(opts)
  opts = vim.tbl_extend('force', { show_ignored = false }, opts or {})
  opts.title = 'Files'
  opts.reopen = M.files
  with_toggle(opts, function(extra)
    local cmd = vim.list_extend({ 'rg', '--files', '--color=never' }, M.rg_scope(opts.show_ignored))
    require('telescope.builtin').find_files(vim.tbl_extend('force', extra, { find_command = cmd }))
  end)
end

---@param opts? { show_ignored?: boolean, default_text?: string }
function M.grep(opts)
  opts = vim.tbl_extend('force', { show_ignored = false }, opts or {})
  opts.title = 'Grep'
  opts.reopen = M.grep
  with_toggle(opts, function(extra)
    require('telescope.builtin').live_grep(vim.tbl_extend('force', extra, {
      additional_args = function() return M.rg_scope(opts.show_ignored) end,
    }))
  end)
end

---@return string directory of the tree node under the cursor if the tree is focused, otherwise of the current file
function M.context_dir()
  if vim.bo.filetype == 'neo-tree' then
    local ok, manager = pcall(require, 'neo-tree.sources.manager')
    local state = ok and manager.get_state_for_window(vim.api.nvim_get_current_win()) or nil
    local node = state and state.tree and state.tree:get_node()
    if node then return node.type == 'directory' and node.path or vim.fn.fnamemodify(node.path, ':h') end
  end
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
---@param opts { title: string, on_select: fun(dir: string), show_ignored?: boolean, default_text?: string }
function M.pick_directory(opts)
  local pickers = require 'telescope.pickers'
  local finders = require 'telescope.finders'
  local conf = require('telescope.config').values
  local actions = require 'telescope.actions'
  local action_state = require 'telescope.actions.state'

  local show_ignored = opts.show_ignored or false
  local context = M.context_dir()
  local results = { context }
  for _, dir in ipairs(M.list_dirs(show_ignored)) do
    if dir ~= context then table.insert(results, dir) end
  end
  local cwd = vim.uv.cwd() .. '/'

  pickers
    .new({}, {
      prompt_title = opts.title .. (show_ignored and ' (all)' or ''),
      default_text = opts.default_text,
      finder = finders.new_table {
        results = results,
        entry_maker = function(dir)
          local display = dir == context and ('. ' .. vim.fn.fnamemodify(dir, ':~:.')) or (dir:sub(1, #cwd) == cwd and dir:sub(#cwd + 1) or dir)
          return { value = dir, display = display, ordinal = display }
        end,
      },
      sorter = conf.generic_sorter {},
      previewer = false,
      attach_mappings = function(prompt_bufnr, map)
        actions.select_default:replace(function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if entry then opts.on_select(entry.value) end
        end)
        map({ 'i', 'n' }, '<M-i>', function()
          local text = action_state.get_current_line()
          actions.close(prompt_bufnr)
          M.pick_directory(vim.tbl_extend('force', opts, { show_ignored = not show_ignored, default_text = text }))
        end, { desc = 'Toggle ignored directories' })
        return true
      end,
    })
    :find()
end

--- Find a directory and reveal it in the file tree.
function M.find_directory()
  M.pick_directory {
    title = 'Directories',
    on_select = function(dir) require('neo-tree.command').execute { action = 'focus', source = 'filesystem', reveal_file = dir, reveal_force_cwd = false } end,
  }
end

return M
