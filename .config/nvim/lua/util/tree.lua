-- File tree extras for neo-tree: root label, dimmed names, natural sort, path copy, safe delete, highlights.
local M = {}

--- Highlights are derived from the active theme's own groups, so they follow a colorscheme change
function M.highlights()
  local theme = require 'util.theme'
  local bg = theme.bg 'Normal'
  local text = theme.fg 'Normal'
  local dim = theme.fg('Comment', 'NonText', 'LineNr') or text
  local set = theme.set

  local panel = bg and theme.shade(bg, 0.85)
  if panel then
    set('NeoTreeNormal', { bg = panel })
    set('NeoTreeNormalNC', { bg = panel })
    set('NeoTreeEndOfBuffer', { fg = panel, bg = panel })
    -- The cell beside the tree belongs to the editor: in the panel's colour it looked like the selected row stopped short
    set('NeoTreeWinSeparator', { fg = bg, bg = bg })
    set('NeoTreeCursorLine', { bg = theme.shade(bg, 1.5), bold = true })
  end
  set('NeoTreeExpander', { fg = dim })
  set('NeoTreeDimText', { fg = dim })
  set('NeoTreeDotfile', { fg = dim })
  set('NeoTreeGitIgnored', { fg = dim })
  -- Explicit colours, so the fade below has something to fade (these groups otherwise just follow Normal)
  set('NeoTreeFileName', { fg = text })
  set('NeoTreeFileNameOpened', { fg = text, bold = true })
  set('NeoTreeRootName', { fg = text, bold = true })
  set('NeoTreeAccent', { fg = theme.fg('CursorLineNr', 'WarningMsg', 'Title') })
  -- The thin cursor in the tree has the accent colour, like the bar beside the row
  set('NeoTreeCursor', { bg = theme.fg('CursorLineNr', 'WarningMsg', 'Title'), fg = bg })
  set('NeoTreeCurrentFile', { fg = theme.fg('GitSignsAdd', 'Added', 'String') })
  -- Folders are one hue (the theme's Directory colour); only the weight and tone change: src bold, tests lighter
  local folder = theme.fg('Directory', 'Title') or text
  set('NeoTreeFolderMuted', { fg = folder })
  set('NeoTreeFolderSrc', { fg = folder, bold = true })
  set('NeoTreeFolderTest', { fg = text and theme.mix(folder, text, 0.45) or folder })
  -- Git status is a coloured dot: quiet, but the kind is readable
  set('NeoTreeGitAdded', { fg = theme.fg('GitSignsAdd', 'Added', 'DiagnosticOk') })
  set('NeoTreeGitModified', { fg = theme.fg('GitSignsChange', 'Changed', 'DiagnosticWarn') })
  set('NeoTreeGitRenamed', { fg = theme.fg('DiagnosticInfo', 'Special') })
  set('NeoTreeGitDeleted', { fg = theme.fg('GitSignsDelete', 'Removed', 'DiagnosticError') })
  set('NeoTreeGitConflict', { fg = theme.fg('DiagnosticError', 'ErrorMsg'), bold = true })
  set('NeoTreeGitUntracked', { fg = dim })
  set('NeoTreeModified', { fg = theme.fg('DiagnosticWarn', 'WarningMsg') })
  -- The filter and prompt popups are a soft bar of the panel's own tone: no visible border, no bright title
  local bar = bg and theme.shade(bg, 1.3)
  if bar then
    set('NeoTreeFloatNormal', { bg = bar })
    set('NeoTreeFloatBorder', { fg = bar, bg = bar })
    set('NeoTreeFloatTitle', { fg = dim, bg = bar })
    set('NeoTreeTitleBar', { fg = dim, bg = bar })
    set('NeoTreeFilterTerm', { fg = text, bg = bar, bold = true })
  end
  M.remember_full_colours(panel)
  M.focus_changed()
end

--- Move the cursor to the first ordinary window (not the tree, not a floating window)
---@return boolean moved
function M.focus_editor()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(win).relative == '' and vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= 'neo-tree' then
      vim.api.nvim_set_current_win(win)
      return true
    end
  end
  return false
end

--- Highlight groups that fade when the cursor is in the editor, with their full-strength colours
local fading = {
  'NeoTreeFileName',
  'NeoTreeFileNameOpened',
  'NeoTreeDirectoryName',
  'NeoTreeRootName',
  'NeoTreeDimText',
  'NeoTreeDotfile',
  'NeoTreeGitAdded',
  'NeoTreeGitModified',
  'NeoTreeGitRenamed',
  'NeoTreeGitDeleted',
  'NeoTreeGitConflict',
  'NeoTreeGitUntracked',
  'NeoTreeGitIgnored',
  'NeoTreeExpander',
  'NeoTreeFolderMuted',
  'NeoTreeFolderSrc',
  'NeoTreeFolderTest',
  'NeoTreeCurrentFile',
}
---@type table<string, table>
local full = {}
local panel_bg

---@param panel integer
function M.remember_full_colours(panel)
  panel_bg = panel
  for _, name in ipairs(fading) do
    local def = vim.api.nvim_get_hl(0, { name = name, link = false })
    -- neo-tree defines some groups later; skip those until they exist so they are never cleared
    if def.fg then full[name] = def end
  end
end

--- The tree's text is a little dimmer while the cursor is in an editor window
function M.focus_changed()
  if not panel_bg then return end
  local focused = vim.bo.filetype == 'neo-tree'
  for name, def in pairs(full) do
    local fg = def.fg
    if fg and not focused then fg = require('util.theme').mix(fg, panel_bg, 0.3) end
    local copy = vim.deepcopy(def)
    copy.fg = fg
    vim.api.nvim_set_hl(0, name, copy)
  end
end

--- Folders share one muted colour; `src`, `test` and the like keep their own
---@param name string
---@return string highlight group
function M.folder_highlight(name)
  -- A merged package row (src/main/java/...) takes the colour of its first segment
  local first = name:match '^[^/]+'
  if first == 'src' or first == 'main' then return 'NeoTreeFolderSrc' end
  if first == 'test' or first == 'tests' then return 'NeoTreeFolderTest' end
  return 'NeoTreeFolderMuted'
end

--- Marks the file that is open in the editor, even when the cursor is elsewhere in the tree
function M.current_file_component(_, node)
  if node.type ~= 'file' then return nil end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == '' and vim.bo[buf].filetype ~= 'neo-tree' and vim.api.nvim_buf_get_name(buf) == node.path then
      return { text = '◆', highlight = 'NeoTreeCurrentFile' }
    end
  end
end

---@type table<string, {at: number, branch: string}>
local branches = {}

---@param root string
---@return string
local function branch_of(root)
  local hit = branches[root]
  if hit and vim.uv.now() - hit.at < 3000 then return hit.branch end
  local result = vim.system({ 'git', '-C', root, 'branch', '--show-current' }, { text = true }):wait(500)
  local branch = result.code == 0 and vim.trim(result.stdout or '') or ''
  branches[root] = { at = vim.uv.now(), branch = branch }
  return branch
end

--- Whether git ignores the node (neo-tree marks these with its ignored highlight)
---@return boolean
function M.is_ignored(node, state)
  local ok, status = pcall(state.components.git_status, {}, node, state)
  return ok and type(status) == 'table' and status.highlight == 'NeoTreeGitIgnored'
end

--- Dotfiles and git-ignored paths are dimmed, both the name and the icon
---@param node table
---@param state table|nil defaults to the filesystem tree
---@return boolean
function M.is_dimmed(node, state)
  local name = vim.fs.basename(node.path or node.name or '')
  if name:sub(1, 1) == '.' then return true end
  if node.filtered_by and node.filtered_by.gitignored then return true end
  state = state or require('neo-tree.sources.manager').get_state 'filesystem'
  return M.is_ignored(node, state)
end

--- Name component: project name and branch on the root, dim dotfiles and ignored paths
function M.name_component(config, node, state)
  local common = require 'neo-tree.sources.common.components'
  local base = common.name(config, node, state)
  if node:get_depth() == 1 and node.type ~= 'message' then
    local root = node.path or node.name
    local parts = { { text = vim.fs.basename(root), highlight = 'NeoTreeRootName' } }
    local branch = branch_of(root)
    if branch ~= '' then table.insert(parts, { text = '  ' .. branch, highlight = 'NeoTreeDimText' }) end
    return parts
  end

  local text = base.text
  local last = text:match '([^/]+)/?$' or text
  local highlight = base.highlight
  -- A folder's name takes the colour of its icon; git state is shown by the dot, never by recolouring names
  if node.type == 'directory' then highlight = M.folder_highlight(text) end
  if M.is_dimmed(node, state) then highlight = 'NeoTreeDimText' end
  return { text = text, highlight = highlight }
end

--- Folders first, then names without case, with numbers compared as numbers (File2 before File10)
---@param a table
---@param b table
---@return boolean
function M.sort(a, b)
  if a.type ~= b.type then return a.type == 'directory' end
  local function key(item)
    return ((item.name or vim.fs.basename(item.path or '')):lower():gsub('%d+', function(n) return ('%012d'):format(tonumber(n)) end))
  end
  return key(a) < key(b)
end

---@param state table neo-tree state
function M.copy_path(state)
  local node = state.tree:get_node()
  local path = node.path
  local options = {
    { 'Name', vim.fs.basename(path) },
    { 'Relative path', vim.fn.fnamemodify(path, ':.') },
    { 'Absolute path', path },
  }
  vim.ui.select(options, { prompt = 'Copy', format_item = function(item) return ('%s: %s'):format(item[1], item[2]) end }, function(choice)
    if not choice then return end
    vim.fn.setreg('+', choice[2])
    vim.fn.setreg('"', choice[2])
    vim.notify('Copied ' .. choice[2])
  end)
end

---@return string[]|nil command prefix of an installed trash tool
function M.trash_command()
  for _, candidate in ipairs { { 'trash-put' }, { 'trash' }, { 'gio', 'trash' } } do
    if vim.fn.executable(candidate[1]) == 1 then return candidate end
  end
end

--- Move the node to the system trash after a confirmation; without a trash tool fall back to neo-tree's own delete
---@param state table neo-tree state
function M.delete(state)
  local node = state.tree:get_node()
  local trash = M.trash_command()
  if not trash then
    vim.notify('No trash tool found (trash-put, trash, or gio): deleting permanently, see docs/SETUP.md', vim.log.levels.WARN)
    return require('neo-tree.sources.filesystem.commands').delete(state)
  end
  if vim.fn.confirm(('Move to trash: %s?'):format(vim.fs.basename(node.path)), '&Yes\n&No', 2) ~= 1 then return end
  local cmd = vim.list_extend(vim.deepcopy(trash), { node.path })
  vim.system(cmd, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then return vim.notify('Trash failed: ' .. (result.stderr or ''), vim.log.levels.ERROR) end
      require('neo-tree.sources.manager').refresh 'filesystem'
    end)
  end)
end

return M
