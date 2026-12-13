-- File explorer and indent guides (roadmap features 2 and UI): https://github.com/folke/snacks.nvim
-- Only the explorer and indent modules are enabled. Other pickers stay on Telescope (ADR 0002 amended in ADR 0006).
local gh = require('util').gh

vim.pack.add { gh 'folke/snacks.nvim' }

require('snacks').setup {
  explorer = { replace_netrw = true },
  picker = {
    enabled = true,
    ui_select = false,
    -- Tree guides are blank so the explorer shows no indent lines; folders keep their icons
    icons = { tree = { vertical = '  ', middle = '  ', last = '  ' } },
    sources = {
      explorer = {
        hidden = true,
        ignored = true,
        layout = { preset = 'sidebar', preview = false, hidden = { 'input' }, layout = { width = 40 } },
        win = {
          list = {
            keys = {
              ['N'] = 'java_new_file',
              ['<c-t>'] = false,
              ['<leader>/'] = false,
            },
          },
        },
        actions = {
          java_new_file = function(picker)
            local item = picker:current { resolve = true }
            if not item then return end
            local dir = item.dir and item.file or vim.fn.fnamemodify(item.file, ':h')
            require('lang.java_new').create_interactive(dir)
          end,
        },
      },
    },
  },
  indent = {
    enabled = true,
    animate = { enabled = false },
    scope = { enabled = true },
  },
}

vim.keymap.set('n', '<leader>e', function() require('snacks').explorer() end, { desc = 'Toggle file [E]xplorer', silent = true })
