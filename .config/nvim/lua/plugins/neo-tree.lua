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
  popup_border_style = 'rounded',
  default_component_configs = {
    -- No guide lines; a chevron shows whether a folder is open
    indent = {
      with_markers = false,
      with_expanders = true,
      expander_collapsed = glyph(0xf105, '>'),
      expander_expanded = glyph(0xf107, 'v'),
    },
    icon = {
      folder_closed = glyph(0xf024b, '+'),
      folder_open = glyph(0xf0770, '-'),
      folder_empty = glyph(0xf0256, '+'),
      folder_empty_open = glyph(0xf0256, '-'),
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
    commands = {
      java_new_file = function(state)
        local node = state.tree:get_node()
        local dir = node.type == 'directory' and node.path or vim.fn.fnamemodify(node.path, ':h')
        require('lang.java_new').create_interactive(dir)
      end,
    },
    window = {
      mappings = {
        ['N'] = 'java_new_file',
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
