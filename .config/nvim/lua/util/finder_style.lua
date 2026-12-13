-- Look of the Telescope finders: borderless panels in shades of the theme, a prompt bar, a thin accent bar on the
-- selected row. No colour is fixed here; everything is derived from the active colorscheme (util/theme.lua).
local M = {}

local nerd = vim.g.have_nerd_font

--- Width of the results list of the picker being filled, or a fallback while no picker is open
---@return integer
function M.results_width()
  local ok, width = pcall(function()
    local bufs = require('telescope.state').get_existing_prompt_bufnrs()
    local picker = require('telescope.actions.state').get_current_picker(bufs[1])
    return vim.api.nvim_win_get_width(picker.results_win)
  end)
  -- Before the picker's windows exist (the directory finder builds its rows first), use the default dropdown width
  return ok and width or math.min(vim.o.columns - 4, 76) - 2
end

--- A directory path cut down only as far as the space needs. The first folder stays, the folders in the middle
--- become `..`, and as many of the last folders as fit are kept: `src/../com/acme/app`, then `src/../app`, then `src/..`.
---@param dir string path relative to the project (or `~/...` / absolute)
---@param room integer columns available for the path
---@return string
function M.fit(dir, room)
  if vim.fn.strdisplaywidth(dir) <= room then return dir end
  local lead = dir:sub(1, 1) == '/' and '/' or ''
  local segments = vim.split(dir, '/', { plain = true, trimempty = true })
  local last = #segments
  for keep = last - 2, 1, -1 do
    local candidate = lead .. segments[1] .. '/../' .. table.concat(segments, '/', last - keep + 1, last)
    if vim.fn.strdisplaywidth(candidate) <= room then return candidate end
  end
  if last > 2 then return lead .. segments[1] .. '/..' end
  return dir
end

--- An absolute path written from its project: `/home/me/dev/gym/src/Foo.java` becomes `gym/src/Foo.java`.
--- Paths outside any git project are written from the home folder (`~/notes/a.md`).
---@param path string
---@return string
function M.project_path(path)
  path = vim.fn.fnamemodify(path, ':p'):gsub('/$', '')
  local root = vim.fs.root(path, '.git')
  if not root then return (vim.fn.fnamemodify(path, ':~')) end
  local name = vim.fs.basename(root)
  local rel = path:sub(#root + 2)
  return rel == '' and name or (name .. '/' .. rel)
end

--- Columns every result row spends before the text: selection bar, icon and a space
local ROW_PREFIX = 4

--- File name first, then the folder, dim: whole when it fits the window, shortened only when it does not
---@param opts table `results_width` overrides the measured width (used by tests)
---@param path string
---@return string text
---@return table highlights
function M.path_display(opts, path)
  -- Inside the working directory the path is relative; anywhere else it starts at its project's name
  local relative = vim.fn.fnamemodify(path, ':.')
  path = (relative:sub(1, 1) == '/' or relative:sub(1, 1) == '~') and M.project_path(path) or relative
  local tail = vim.fs.basename(path)
  local dir = vim.fs.dirname(path)
  if dir == '.' or dir == '' then return tail, {} end
  local width = (opts and opts.results_width) or M.results_width()
  local room = width - ROW_PREFIX - vim.fn.strdisplaywidth(tail) - 3
  local text = tail .. '  ' .. M.fit(dir, room) .. '/'
  return text, { { { #tail, #text }, 'TelescopeResultsComment' } }
end

--- Telescope defaults for the look: a compact dropdown without a preview
---@return table
function M.defaults()
  local blank = { ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ' }
  return {
    border = true,
    borderchars = blank,
    prompt_prefix = nerd and '  ' or '> ',
    selection_caret = '▏',
    entry_prefix = ' ',
    multi_icon = '+',
    results_title = false,
    sorting_strategy = 'ascending',
    layout_strategy = 'center',
    layout_config = {
      prompt_position = 'top',
      preview_cutoff = 1,
      width = function(_, columns) return math.min(columns - 4, 76) end,
      height = 16,
    },
    path_display = M.path_display,
    dynamic_preview_title = true,
  }
end

--- Per-picker overrides: text search and reference lists show a preview next to the results
---@return table
function M.pickers()
  local wide = {
    layout_strategy = 'horizontal',
    layout_config = { prompt_position = 'top', width = 0.8, height = 0.75, preview_width = 0.5 },
    preview = { hide_on_startup = false },
  }
  local pickers = {}
  for _, name in ipairs {
    'live_grep',
    'grep_string',
    'lsp_references',
    'lsp_definitions',
    'lsp_implementations',
    'lsp_type_definitions',
    'diagnostics',
    'quickfix',
  } do
    pickers[name] = wide
  end
  return pickers
end

--- Highlight groups from the theme: results and preview are the panel shade, the prompt a lighter bar
function M.highlights()
  local theme = require 'util.theme'
  local bg, fg = theme.bg 'Normal', theme.fg 'Normal'
  if not (bg and fg) then return end
  local panel = theme.shade(bg, 0.85)
  local bar = theme.mix(bg, fg, 0.1)
  local selected = theme.mix(bg, fg, 0.16)
  local dim = theme.fg('Comment', 'NonText', 'LineNr') or fg
  local accent = theme.fg('CursorLineNr', 'WarningMsg', 'Title') or fg
  local set = function(name, def) vim.api.nvim_set_hl(0, name, def) end

  set('TelescopeNormal', { fg = fg, bg = panel })
  set('TelescopeResultsNormal', { fg = fg, bg = panel })
  set('TelescopePreviewNormal', { fg = fg, bg = panel })
  set('TelescopePromptNormal', { fg = fg, bg = bar })
  -- Borders are blank cells in the box's own colour, so they read as padding
  set('TelescopeBorder', { fg = panel, bg = panel })
  set('TelescopeResultsBorder', { fg = panel, bg = panel })
  set('TelescopePreviewBorder', { fg = panel, bg = panel })
  set('TelescopePromptBorder', { fg = bar, bg = bar })
  set('TelescopeTitle', { fg = dim, bg = panel })
  set('TelescopePromptTitle', { fg = dim, bg = bar })
  set('TelescopeResultsTitle', { fg = dim, bg = panel })
  set('TelescopePreviewTitle', { fg = dim, bg = panel })
  set('TelescopePromptPrefix', { fg = accent, bg = bar })
  set('TelescopePromptCounter', { fg = dim, bg = bar })
  set('TelescopeSelection', { fg = fg, bg = selected, bold = true })
  set('TelescopeSelectionCaret', { fg = accent, bg = selected })
  set('TelescopeMultiSelection', { fg = accent, bg = panel })
  set('TelescopeMatching', { fg = accent, bold = true })
  set('TelescopeResultsComment', { fg = dim })
end

return M
