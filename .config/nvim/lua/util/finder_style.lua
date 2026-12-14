-- Look of the snacks finder: borderless panels in shades of the theme, a prompt bar, a compact dropdown for file
-- finders and a wide layout with a preview for text search. No colour is fixed here; everything is derived from the
-- active colorscheme (util/theme.lua).
local M = {}

local nerd = vim.g.have_nerd_font

--- Compact dropdown: prompt bar on top, results below, preview underneath on demand (`<a-p>`)
local function dropdown()
  return {
    hidden = { 'preview' },
    layout = {
      backdrop = false,
      row = 2,
      width = 0.45,
      min_width = 60,
      max_width = 80,
      height = 18,
      border = 'none',
      box = 'vertical',
      { win = 'input', height = 1, border = 'top', title = '{title} {live} {flags}', title_pos = 'center' },
      { win = 'list', border = 'none' },
      { win = 'preview', title = '{preview}', height = 0.4, border = 'none' },
    },
  }
end

--- Wide layout for text search and reference lists: results on the left, preview on the right
local function wide()
  return {
    layout = {
      backdrop = false,
      width = 0.85,
      height = 0.75,
      box = 'horizontal',
      border = 'none',
      {
        box = 'vertical',
        width = 0.5,
        { win = 'input', height = 1, border = 'top', title = '{title} {live} {flags}', title_pos = 'center' },
        { win = 'list', border = 'none' },
      },
      { win = 'preview', title = '{preview}', border = 'none' },
    },
  }
end

--- Menu for `vim.ui.select`: no preview, as tall as the choices need
local function select()
  local layout = dropdown()
  layout.layout.height = 0.4
  layout.layout.min_height = 4
  layout.layout.max_width = 70
  return layout
end

--- Finder options: layouts, row formats and the sources that use the wide layout
---@return table
function M.options()
  local sources = {}
  for _, name in ipairs {
    'grep',
    'grep_word',
    'lsp_references',
    'lsp_definitions',
    'lsp_implementations',
    'lsp_type_definitions',
    'diagnostics',
    'qflist',
    'undo',
  } do
    sources[name] = { layout = 'wide' }
  end
  return {
    prompt = nerd and '  ' or '> ',
    layout = 'dropdown',
    layouts = { dropdown = dropdown(), wide = wide(), select = select() },
    sources = sources,
    formatters = {
      -- File name first, then the folder, dim. A folder that does not fit is cut in the middle (`src/…/acme/app`),
      -- and paths outside the working directory start at their project's name
      file = { filename_first = true, truncate = 'center', min_width = 30 },
    },
    matcher = { frecency = false },
    icons = { files = { enabled = nerd and true or false } },
  }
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

  set('SnacksPickerBox', { fg = fg, bg = panel })
  set('SnacksPickerBoxBorder', { fg = panel, bg = panel })
  set('SnacksPickerBoxTitle', { fg = dim, bg = panel })
  set('SnacksPickerInput', { fg = fg, bg = bar })
  -- Borders are blank cells in the box's own colour, so they read as padding
  set('SnacksPickerInputBorder', { fg = bar, bg = bar })
  set('SnacksPickerInputTitle', { fg = dim, bg = bar })
  set('SnacksPickerList', { fg = fg, bg = panel })
  set('SnacksPickerListBorder', { fg = panel, bg = panel })
  set('SnacksPickerListTitle', { fg = dim, bg = panel })
  set('SnacksPickerListCursorLine', { bg = selected, bold = true })
  set('SnacksPickerPreview', { fg = fg, bg = panel })
  set('SnacksPickerPreviewBorder', { fg = panel, bg = panel })
  set('SnacksPickerPreviewTitle', { fg = dim, bg = panel })
  set('SnacksPickerPrompt', { fg = accent, bg = bar })
  set('SnacksPickerTotals', { fg = dim, bg = bar })
  set('SnacksPickerMatch', { fg = accent, bold = true })
  -- The completion menu, its documentation and the signature help use the same panel, selection and accent
  set('BlinkCmpMenu', { fg = fg, bg = panel })
  set('BlinkCmpMenuBorder', { fg = panel, bg = panel })
  set('BlinkCmpMenuSelection', { bg = selected, bold = true })
  set('BlinkCmpDoc', { fg = fg, bg = panel })
  set('BlinkCmpDocBorder', { fg = panel, bg = panel })
  set('BlinkCmpDocSeparator', { fg = dim, bg = panel })
  set('BlinkCmpDocCursorLine', { bg = selected })
  set('BlinkCmpSignatureHelp', { fg = fg, bg = panel })
  set('BlinkCmpSignatureHelpBorder', { fg = panel, bg = panel })
  set('BlinkCmpSignatureHelpActiveParameter', { fg = accent, bg = panel, bold = true })
  set('BlinkCmpScrollBarGutter', { bg = panel })
  set('BlinkCmpScrollBarThumb', { bg = bar })
  set('BlinkCmpLabelMatch', { fg = accent, bold = true })
  set('BlinkCmpLabelDetail', { fg = dim })
  set('BlinkCmpLabelDescription', { fg = dim })
  set('BlinkCmpSource', { fg = dim })
  -- The key hint popup (which-key) is the same borderless panel
  set('WhichKeyNormal', { fg = fg, bg = panel })
  set('WhichKeyBorder', { fg = panel, bg = panel })
  set('WhichKeyTitle', { fg = dim, bg = panel })
  set('WhichKey', { fg = accent, bold = true })
  set('WhichKeyGroup', { fg = fg, bold = true })
  set('WhichKeyDesc', { fg = fg })
  set('WhichKeySeparator', { fg = dim })
  set('WhichKeyValue', { fg = dim })
  set('SnacksPickerDir', { fg = dim })
  set('SnacksPickerPathHidden', { fg = dim })
  set('SnacksPickerPathIgnored', { fg = dim })
end

return M
