-- File tree extras for neo-tree: root label, dimmed names, natural sort, path copy, safe delete, highlights.
local M = {}

--- Full-colour integer scaled by a factor, for deriving panel shades from the theme
---@param color integer
---@param factor number
---@return integer
local function shade(color, factor)
  local bit = require 'bit'
  local function channel(shift) return math.min(255, math.floor(bit.band(bit.rshift(color, shift), 255) * factor + 0.5)) end
  return bit.lshift(channel(16), 16) + bit.lshift(channel(8), 8) + channel(0)
end

--- Highlights are derived from the active theme, so they follow a colorscheme change
function M.highlights()
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  local bg = normal.bg or 0x1d2021
  local panel = shade(bg, 0.85)
  local set = function(name, def) vim.api.nvim_set_hl(0, name, def) end
  set('NeoTreeNormal', { bg = panel })
  set('NeoTreeNormalNC', { bg = panel })
  set('NeoTreeEndOfBuffer', { fg = panel, bg = panel })
  set('NeoTreeCursorLine', { bg = shade(bg, 1.5) })
  set('NeoTreeWinSeparator', { fg = panel, bg = panel })
  set('NeoTreeExpander', { fg = 0x7c6f64 })
  set('NeoTreeDimText', { fg = 0x7c6f64 })
  set('NeoTreeDotfile', { fg = 0x7c6f64 })
  set('NeoTreeGitIgnored', { fg = 0x7c6f64 })
  -- Explicit colours, so the fade below has something to fade (these groups otherwise just follow Normal)
  local text = normal.fg or 0xebdbb2
  set('NeoTreeFileName', { fg = text })
  set('NeoTreeFileNameOpened', { fg = text, bold = true })
  set('NeoTreeRootName', { fg = text, bold = true })
  set('NeoTreeAccent', { fg = 0xfabd2f })
  set('NeoTreeCurrentFile', { fg = 0x8ec07c })
  set('NeoTreeFolderMuted', { fg = 0x7a8f94 })
  set('NeoTreeFolderSrc', { fg = 0x98971a })
  set('NeoTreeFolderTest', { fg = 0xd79921 })
  set('NeoTreeCursorLine', { bg = shade(bg, 1.5), bold = true })
  -- Git status is a coloured dot: quiet, but the kind is readable
  set('NeoTreeGitAdded', { fg = 0xb8bb26 })
  set('NeoTreeGitModified', { fg = 0xfabd2f })
  set('NeoTreeGitRenamed', { fg = 0x83a598 })
  set('NeoTreeGitDeleted', { fg = 0xfb4934 })
  set('NeoTreeGitConflict', { fg = 0xfb4934, bold = true })
  set('NeoTreeGitUntracked', { fg = 0x928374 })
  set('NeoTreeModified', { fg = 0xfabd2f })
  -- The filter and prompt popups are a soft bar of the panel's own tone: no visible border, no bright title
  local bar = shade(bg, 1.3)
  set('NeoTreeFloatNormal', { bg = bar })
  set('NeoTreeFloatBorder', { fg = bar, bg = bar })
  set('NeoTreeFloatTitle', { fg = 0x7c6f64, bg = bar })
  set('NeoTreeTitleBar', { fg = 0x7c6f64, bg = bar })
  set('NeoTreeFilterTerm', { fg = 0xebdbb2, bg = bar, bold = true })
  M.remember_full_colours(panel)
  M.focus_changed()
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

--- Mix two colours; `amount` is how much of `b` to use
---@param a integer
---@param b integer
---@param amount number
---@return integer
local function mix(a, b, amount)
  local bit = require 'bit'
  local function channel(shift)
    local x, y = bit.band(bit.rshift(a, shift), 255), bit.band(bit.rshift(b, shift), 255)
    return math.floor(x + (y - x) * amount + 0.5)
  end
  return bit.lshift(channel(16), 16) + bit.lshift(channel(8), 8) + channel(0)
end

--- The tree's text is a little dimmer while the cursor is in an editor window
function M.focus_changed()
  if not panel_bg then return end
  local focused = vim.bo.filetype == 'neo-tree'
  for name, def in pairs(full) do
    local fg = def.fg
    if fg and not focused then fg = mix(fg, panel_bg, 0.3) end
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
  if highlight == 'NeoTreeFileName' or highlight == 'NeoTreeDirectoryName' then
    if last:sub(1, 1) == '.' then highlight = 'NeoTreeDimText' end
  end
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
