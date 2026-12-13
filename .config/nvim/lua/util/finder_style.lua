-- Look of the Telescope finders: borderless panels in shades of the theme, a prompt bar, a thin accent bar on the
-- selected row. No colour is fixed here; everything is derived from the active colorscheme (util/theme.lua).
local M = {}

local nerd = vim.g.have_nerd_font

--- File name first, then the folder, dim and shortened: everything after the first folder becomes `/../`
--- (`src/main/java/com/acme/App.java` shows as `App.java  src/../`)
---@param path string
---@return string text
---@return table highlights
function M.path_display(_, path)
  path = vim.fn.fnamemodify(path, ':.')
  local tail = vim.fs.basename(path)
  local dir = vim.fs.dirname(path)
  if dir == '.' or dir == '' then return tail, {} end
  local segments = vim.split(dir, '/', { plain = true, trimempty = true })
  local lead = dir:sub(1, 1) == '/' and '/' or ''
  local shown = lead .. segments[1] .. (#segments > 1 and '/../' or '/')
  local text = tail .. '  ' .. shown
  return text, { { { #tail, #text }, 'TelescopeResultsComment' } }
end

--- A directory path shortened to its first and last folder: `src/main/java/com/acme/app` shows as `src/../app`
---@param dir string path relative to the project (or `~/...` / absolute)
---@return string
function M.short_dir(dir)
  local lead = dir:sub(1, 1) == '/' and '/' or ''
  local segments = vim.split(dir, '/', { plain = true, trimempty = true })
  if #segments <= 2 then return dir end
  return lead .. segments[1] .. '/../' .. segments[#segments]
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
