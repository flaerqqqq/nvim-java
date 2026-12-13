-- File tree (roadmap feature 2, ADR 0006): https://github.com/nvim-neo-tree/neo-tree.nvim
local gh = require('util').gh

local function glyph(code, fallback) return vim.g.have_nerd_font and vim.fn.nr2char(code) or fallback end

vim.pack.add {
  { src = gh 'nvim-neo-tree/neo-tree.nvim', version = vim.version.range '3.*' },
  gh 'nvim-lua/plenary.nvim',
  gh 'MunifTanjim/nui.nvim',
}

require('neo-tree').setup {
  close_if_last_window = true,
  sort_function = require('util.tree').sort,
  popup_border_style = 'rounded',
  default_component_configs = {
    -- No guide lines; a chevron (dim grey, see below) shows whether a folder is open
    indent = {
      with_markers = false,
      with_expanders = true,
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
          local _, hl = mini.get('directory', vim.fs.basename(node.name))
          icon.text = node:is_expanded() and glyph(0xf115, '-') or glyph(0xf114, '+')
          icon.highlight = hl
        elseif node.type == 'file' then
          icon.text, icon.highlight = mini.get('file', node.name)
        end
      end,
    },
    modified = { symbol = '●' },
    name = { use_git_status_colors = true, highlight_opened_files = true },
    git_status = {
      symbols = {
        added = '+',
        modified = '~',
        deleted = '-',
        renamed = 'r',
        untracked = '?',
        ignored = '',
        unstaged = '',
        staged = '',
        conflict = '!',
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
    components = { name = require('util.tree').name_component },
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
}

vim.keymap.set('n', '<leader>e', '<cmd>Neotree toggle<CR>', { desc = 'Toggle file tree', silent = true })

-- Panel shade, quiet chevrons and dim names follow the active theme
require('util.tree').highlights()
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('tree-highlights', { clear = true }),
  callback = function() require('util.tree').highlights() end,
})

-- The status bar belongs to the editor windows: the tree gets a blank bar in the panel colour instead
vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter' }, {
  group = vim.api.nvim_create_augroup('tree-blank-statusline', { clear = true }),
  pattern = 'neo-tree',
  callback = function(ev)
    vim.b[ev.buf].ministatusline_disable = true
    for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
      vim.wo[win].statusline = '%#NeoTreeNormal#%='
      -- Whatever fills the row (separators, inactive bar) takes the panel colour too
      local current = vim.wo[win].winhighlight
      if not current:find('StatusLine:NeoTreeNormal', 1, true) then
        vim.wo[win].winhighlight = (current ~= '' and current .. ',' or '') .. 'StatusLine:NeoTreeNormal,StatusLineNC:NeoTreeNormal'
      end
    end
  end,
})
