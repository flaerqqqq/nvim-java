-- File explorer and indent guides (roadmap features 2 and UI): https://github.com/folke/snacks.nvim
-- Only the explorer and indent modules are enabled. Other pickers stay on Telescope (ADR 0002 amended in ADR 0006).
local gh = require('util').gh

local chevron_closed = vim.g.have_nerd_font and vim.fn.nr2char(0xf105) or '>'
local chevron_open = vim.g.have_nerd_font and vim.fn.nr2char(0xf107) or 'v'

--- The default file format with a chevron in front of each folder icon showing whether it is open
---@param item snacks.picker.Item
---@param picker snacks.Picker
local function format_with_chevron(item, picker)
  local ret = require('snacks').picker.format.file(item, picker)
  if item.dir then
    for _, part in ipairs(ret) do
      if part.virtual and type(part[1]) == 'string' then
        part[1] = (item.open and chevron_open or chevron_closed) .. ' ' .. part[1]
        break
      end
    end
  end
  return ret
end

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
        format = format_with_chevron,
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

-- The current-scope guide in code is a quiet grey instead of the theme's accent colour
local function quiet_scope() vim.api.nvim_set_hl(0, 'SnacksIndentScope', { fg = '#7c6f64' }) end
quiet_scope()
vim.api.nvim_create_autocmd('ColorScheme', { group = vim.api.nvim_create_augroup('quiet-indent-scope', { clear = true }), callback = quiet_scope })
