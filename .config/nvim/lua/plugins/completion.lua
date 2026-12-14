local gh = require('util').gh

-- [[ Snippet Engine ]]

-- NOTE: You can also specify plugin using a version range for its git tag.
--  See `:help vim.version.range()` for more info
vim.pack.add { { src = gh 'L3MON4D3/LuaSnip', version = vim.version.range '2.*' } }
require('luasnip').setup {}

-- Ready-made snippets (Java: sout, psvm, test and Javadoc templates; also Lua, Markdown, JSON ...), loaded per filetype
vim.pack.add { gh 'rafamadriz/friendly-snippets' }
require('luasnip.loaders.from_vscode').lazy_load()

-- [[ Autocomplete Engine ]]
vim.pack.add { { src = gh 'saghen/blink.cmp', version = vim.version.range '1.*' } }
require('blink.cmp').setup {
  keymap = {
    preset = 'default',
    -- Tab moves through the menu while it is open, otherwise through the fields of a snippet, otherwise it is a plain Tab.
    -- <C-n>/<C-p> keep their preset meaning (next and previous item), <C-y> accepts, <C-e> closes, <C-Space> opens.
    ['<Tab>'] = { 'select_next', 'snippet_forward', 'fallback' },
    ['<S-Tab>'] = { 'select_prev', 'snippet_backward', 'fallback' },
    ['<CR>'] = { 'accept', 'fallback' },
  },

  appearance = {
    nerd_font_variant = 'mono',
  },

  completion = {
    -- Nothing is preselected: <CR> only accepts after you picked an item
    list = { selection = { preselect = false, auto_insert = true } },
    accept = { auto_brackets = { enabled = true } },
    -- Borderless panels in the finder's shades (util/finder_style.lua)
    menu = {
      border = 'none',
      -- Icon, label, then a dim tag with where the suggestion comes from (LSP, Path, Snippets, Buffer)
      draw = { padding = { 1, 1 }, columns = { { 'kind_icon' }, { 'label', 'label_description', gap = 1 }, { 'source_name' } } },
    },
    documentation = { auto_show = true, auto_show_delay_ms = 150, window = { border = 'none' } },
    ghost_text = { enabled = false },
  },

  sources = {
    default = { 'lsp', 'path', 'snippets', 'buffer' },
    providers = {
      lsp = { score_offset = 100 },
      path = { score_offset = 50 },
      snippets = { score_offset = 25 },
      buffer = { min_keyword_length = 3, max_items = 4, score_offset = -25 },
    },
  },

  snippets = { preset = 'luasnip' },

  -- Rust matcher when its prebuilt binary is available, silently Lua otherwise
  fuzzy = { implementation = 'prefer_rust', max_typos = function() return 1 end },

  signature = { enabled = true, window = { border = 'none' } },

  cmdline = {
    enabled = true,
    keymap = { preset = 'cmdline', ['<A-Space>'] = { 'show', 'show_documentation', 'hide_documentation' } },
    completion = { menu = { auto_show = true } },
  },
}
