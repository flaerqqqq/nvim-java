-- File tree (roadmap feature 2, ADR 0006): https://github.com/nvim-neo-tree/neo-tree.nvim
local gh = require('util').gh

local function glyph(code, fallback) return vim.g.have_nerd_font and vim.fn.nr2char(code) or fallback end

vim.pack.add {
  { src = gh 'nvim-neo-tree/neo-tree.nvim', version = vim.version.range '3.*' },
  gh 'nvim-lua/plenary.nvim',
  gh 'MunifTanjim/nui.nvim',
}

local startup_done = false
local started = vim.uv.hrtime()

require('neo-tree').setup {
  close_if_last_window = true,
  sort_function = require('util.tree').sort,
  -- Drawn in the popup's own background by util/tree.lua, so the border reads as padding
  popup_border_style = 'single',
  default_component_configs = {
    -- No guide lines; a chevron (dim grey, see below) shows whether a folder is open
    indent = {
      with_markers = false,
      with_expanders = true,
      indent_size = 2,
      padding = 1,
      expander_collapsed = glyph(0xf460, '>'),
      expander_expanded = glyph(0xf47c, 'v'),
    },
    icon = {
      -- Hollow and open folder glyphs coloured per folder name, and per-type file icons, both from mini.icons
      provider = function(icon, node)
        local ok, mini = pcall(function() return _G.MiniIcons end)
        if not (ok and mini) then return end
        if node.type == 'directory' then
          -- Hollow folder when closed, open folder when open; the colour still follows the folder name
          icon.text = node:is_expanded() and glyph(0xf115, '-') or glyph(0xf114, '+')
          icon.highlight = require('util.tree').folder_highlight(node.name)
        elseif node.type == 'file' then
          icon.text, icon.highlight = mini.get('file', node.name)
        end
        -- A dimmed name gets a dimmed icon too
        if require('util.tree').is_dimmed(node) then icon.highlight = 'NeoTreeDimText' end
      end,
    },
    modified = { symbol = '○' },
    diagnostics = { symbols = { hint = '●', info = '●', warn = '●', error = '●' } },
    name = { use_git_status_colors = false, highlight_opened_files = true },
    git_status = {
      symbols = {
        added = '●',
        modified = '●',
        deleted = '●',
        renamed = '●',
        untracked = '●',
        ignored = '',
        unstaged = '',
        staged = '',
        conflict = '●',
      },
    },
  },
  -- Columns: name, diagnostics, git status, unsaved dot. No size or modified-time columns.
  renderers = {
    directory = {
      { 'indent' },
      { 'icon' },
      { 'current_filter' },
      {
        'container',
        content = {
          { 'name', zindex = 10 },
          { 'diagnostics', errors_only = true, zindex = 20, align = 'right' },
          { 'git_status', zindex = 10, align = 'right' },
        },
      },
    },
    file = {
      { 'indent' },
      { 'icon' },
      {
        'container',
        content = {
          { 'name', zindex = 10 },
          { 'current_file', zindex = 20, align = 'right' },
          { 'modified', zindex = 20, align = 'right' },
          { 'diagnostics', zindex = 20, align = 'right' },
          { 'git_status', zindex = 10, align = 'right' },
        },
      },
    },
  },
  filesystem = {
    -- Collapses chains like src/main/java into one line
    group_empty_dirs = true,
    scan_mode = 'deep', -- scans nested single-child folders so they open and close at once
    follow_current_file = { enabled = true, leave_dirs_open = false },
    -- Opens the tree when Neovim starts on a directory
    hijack_netrw_behavior = 'open_default',
    use_libuv_file_watcher = true,
    filtered_items = {
      visible = true,
      hide_dotfiles = false,
      hide_gitignored = false,
    },
    components = { name = require('util.tree').name_component, current_file = require('util.tree').current_file_component },
    commands = {
      delete = function(state) require('util.tree').delete(state) end,
      copy_path = function(state) require('util.tree').copy_path(state) end,
      system_open = function(state) vim.ui.open(state.tree:get_node().path) end,
      java_new_file = function(state)
        local node = state.tree:get_node()
        local dir = node.type == 'directory' and node.path or vim.fn.fnamemodify(node.path, ':h')
        require('lang.java_new').create_interactive(dir)
      end,
    },
    window = {
      mappings = {
        ['N'] = 'java_new_file',
        ['y'] = 'copy_path',
        ['O'] = 'system_open',
        ['s'] = 'open_split',
        ['v'] = 'open_vsplit',
        ['Z'] = 'close_all_nodes',
        ['<bs>'] = 'navigate_up',
        ['.'] = 'set_root',
        ['h'] = 'close_node',
        ['l'] = 'open',
      },
    },
  },
  window = { position = 'left', width = 40 },
  event_handlers = {
    {
      -- `nvim .` opens the tree with the cursor in it; the first opening during startup hands the cursor to the editor
      event = 'neo_tree_window_after_open',
      handler = function()
        -- Neovim may already count as started when the tree opens in a real terminal, so the check is the argument and the clock
        local starting = vim.uv.hrtime() - started < 5e9 and vim.fn.argc() == 1 and vim.fn.isdirectory(vim.fn.argv(0)) == 1
        if not startup_done and starting then vim.defer_fn(function() require('util.tree').focus_editor() end, 60) end
        startup_done = true
      end,
    },
  },
}

vim.keymap.set('n', '<leader>e', '<cmd>Neotree toggle<CR>', { desc = 'Toggle file tree', silent = true })

-- Panel shade, quiet chevrons, dim names and the focus dimming follow the active theme
local tree = require 'util.tree'
tree.highlights()
local group = vim.api.nvim_create_augroup('tree-highlights', { clear = true })
vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = function() tree.highlights() end })
vim.api.nvim_create_autocmd({ 'WinEnter', 'BufEnter' }, { group = group, callback = function() tree.focus_changed() end })

-- The tree window: an accent bar on the cursor row, set when the window shows a tree
vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter' }, {
  group = group,
  pattern = 'neo-tree',
  callback = function(ev)
    for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
      vim.wo[win].statuscolumn = "%{%v:relnum==0 ? '%#NeoTreeAccent#▏' : ' '%}"
    end
  end,
})

-- In the tree the cursor is a thin bar at the left edge of the row, next to the accent bar, instead of a block on the name.
-- guicursor is global, so it is swapped when the cursor enters and leaves the tree window.
local cursor = vim.api.nvim_create_augroup('tree-cursor', { clear = true })
local saved_cursor
local function in_tree() return vim.bo.filetype == 'neo-tree' end
vim.api.nvim_create_autocmd({ 'WinEnter', 'BufWinEnter', 'BufEnter' }, {
  group = cursor,
  callback = function()
    if in_tree() then
      saved_cursor = saved_cursor or vim.o.guicursor
      vim.o.guicursor = 'n-v-c-sm:ver12-NeoTreeCursor,i-ci-ve:ver25-NeoTreeCursor,r-cr-o:hor20-NeoTreeCursor'
    elseif saved_cursor then
      vim.o.guicursor = saved_cursor
      saved_cursor = nil
    end
  end,
})
vim.api.nvim_create_autocmd('VimLeavePre', {
  group = cursor,
  callback = function()
    if saved_cursor then vim.o.guicursor = saved_cursor end
  end,
})
vim.api.nvim_create_autocmd('CursorMoved', {
  group = cursor,
  callback = function(ev)
    if vim.bo[ev.buf].filetype ~= 'neo-tree' then return end
    local pos = vim.api.nvim_win_get_cursor(0)
    if pos[2] ~= 0 then vim.api.nvim_win_set_cursor(0, { pos[1], 0 }) end
  end,
})

-- The mark for the file open in the editor follows buffer changes
vim.api.nvim_create_autocmd('BufEnter', {
  group = group,
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= '' or vim.bo[ev.buf].filetype == 'neo-tree' then return end
    vim.schedule(function() pcall(require('neo-tree.sources.manager').redraw, 'filesystem') end)
  end,
})
